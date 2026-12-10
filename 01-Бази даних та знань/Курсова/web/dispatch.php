<?php
declare(strict_types=1);
/**
 * Робоче місце диспетчера: добовий план рейсів.
 *  - сформувати план на дату з розкладу (процедура sp_generate_day);
 *  - змінювати статус, очікуваний і фактичний час, гейт, борт, примітку;
 *  - бачити конфлікти гейтів (представлення v_gate_conflicts).
 * Кожну зміну перевіряють тригери БД і записують у журнал аудиту.
 */
require __DIR__ . '/inc/bootstrap.php';
Auth::requireRole('dispatcher', 'admin');

$db   = Database::app();
$h    = [App::class, 'h'];
$date = App::dateParam($_GET['date'] ?? $_POST['date'] ?? null, App::defaultDate($db));
$dir  = (($_GET['dir'] ?? $_POST['dir'] ?? 'DEP') === 'ARR') ? 'ARR' : 'DEP';
$back = 'dispatch.php?date=' . $date . '&dir=' . $dir;

/** 'YYYY-MM-DDTHH:MM' з поля datetime-local -> 'YYYY-MM-DD HH:MM:00' або null */
$dt = static function (?string $v): ?string {
    $v = trim((string)$v);
    if ($v === '') {
        return null;
    }
    $d = DateTime::createFromFormat('Y-m-d\TH:i', $v);
    if (!$d) {
        throw new InvalidArgumentException('Некоректний формат дати й часу.');
    }
    return $d->format('Y-m-d H:i:00');
};

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    try {
        if (($_POST['action'] ?? '') === 'generate') {
            $st = $db->prepare('CALL sp_generate_day(?)');
            $st->execute([$date]);
            $n = (int)$st->fetch()['rows_created'];
            $st->closeCursor();
            Auth::audit('GENERATE_DAY', 'flight_instance', null, 'дата=' . $date . '; створено=' . $n);
            App::flash('success', "План на $date сформовано: додано рядків - $n.");
        }
        if (($_POST['action'] ?? '') === 'update') {
            $id     = (int)$_POST['instance_id'];
            $status = (string)$_POST['status'];
            if (!in_array($status, App::STATUS_BY_DIR[$dir], true)) {
                throw new InvalidArgumentException('Недопустимий статус для цього напряму.');
            }
            $est    = $dt($_POST['est_time'] ?? null);
            $actual = $dt($_POST['actual_time'] ?? null);
            $gate   = ($_POST['gate_id'] ?? '') === '' ? null : (int)$_POST['gate_id'];
            $ac     = ($_POST['aircraft_id'] ?? '') === '' ? null : (int)$_POST['aircraft_id'];
            $remark = trim((string)($_POST['remark'] ?? '')) ?: null;
            if ($remark !== null && mb_strlen($remark) > 200) {
                throw new InvalidArgumentException('Примітка задовга (до 200 символів).');
            }
            // Автоматизація: при статусі «вилетів/прибув» без фактичного часу
            // підставляємо очікуваний або плановий час.
            if (in_array($status, ['DEPARTED', 'LANDED'], true) && $actual === null) {
                $q = $db->prepare('SELECT base_dt FROM v_instance_window WHERE instance_id = ?');
                $q->execute([$id]);
                $actual = $q->fetchColumn() ?: null;
            }
            $db->prepare('UPDATE flight_instance
                             SET status = ?, est_time = ?, actual_time = ?, gate_id = ?, aircraft_id = ?, remark = ?
                           WHERE instance_id = ?')
               ->execute([$status, $est, $actual, $gate, $ac, $remark, $id]);
            App::flash('success', 'Рейс оновлено.');
        }
    } catch (PDOException $e) {
        App::flash('error', Database::humanError($e));
    } catch (InvalidArgumentException $e) {
        App::flash('error', $e->getMessage());
    }
    App::redirect($back);
}

// ---------------------------------------------------------------- дані сторінки
$st = $db->prepare(
    "SELECT fi.*, f.flight_number, f.direction, f.airline_id, ap.city, ap.iata_code,
            TIMESTAMP(fi.flight_date, f.sched_time) AS sched_dt
       FROM flight_instance fi
       JOIN flight f   ON f.flight_id   = fi.flight_id
       JOIN airport ap ON ap.airport_id = f.airport_id
      WHERE fi.flight_date = ? AND f.direction = ?
      ORDER BY f.sched_time");
$st->execute([$date, $dir]);
$rows = $st->fetchAll();

$gates = $db->query('SELECT gate_id, gate_code, max_size, is_active FROM gate ORDER BY gate_code')->fetchAll();
$aircraft = $db->query(
    "SELECT a.aircraft_id, a.airline_id, CONCAT(a.reg_number, ' · ', am.model_name, ' (', am.size_category, ')') AS label
       FROM aircraft a JOIN aircraft_model am ON am.model_id = a.model_id ORDER BY a.reg_number")->fetchAll();
$conf = $db->prepare('SELECT * FROM v_gate_conflicts WHERE flight_date = ?');
$conf->execute([$date]);
$conflicts = $conf->fetchAll();

App::header('Диспетчер: добовий план');

echo '<div class="tabs">';
foreach (['DEP' => '🛫 Вильоти', 'ARR' => '🛬 Прильоти'] as $k => $label) {
    echo '<a class="' . ($k === $dir ? 'active' : '') . '" href="dispatch.php?date=' . $date . '&dir=' . $k . '">' . $label . '</a>';
}
echo '</div><div class="toolbar"><form method="get" class="inline"><input type="hidden" name="dir" value="' . $dir . '">'
   . '<input type="date" name="date" value="' . $h($date) . '"><button class="btn">Показати</button></form>'
   . '<form method="post" class="inline">' . Auth::csrfField()
   . '<input type="hidden" name="action" value="generate"><input type="hidden" name="date" value="' . $h($date) . '">'
   . '<input type="hidden" name="dir" value="' . $dir . '">'
   . '<button class="btn secondary">Сформувати план з розкладу на ' . $h(date('d.m.Y', strtotime($date))) . '</button></form>'
   . '<a class="btn secondary" href="gates.php?date=' . $h($date) . '">Автопризначення гейтів →</a></div>';

if ($conflicts) {
    echo '<div class="alert alert-error"><b>Конфлікти гейтів:</b><ul>';
    foreach ($conflicts as $c) {
        echo '<li>Гейт ' . $h($c['gate_code']) . ': ' . $h($c['flight_1']) . ' (' . App::fmtTime($c['start_1']) . '-'
           . App::fmtTime($c['end_1']) . ') перетинається з ' . $h($c['flight_2']) . ' (' . App::fmtTime($c['start_2'])
           . '-' . App::fmtTime($c['end_2']) . ')</li>';
    }
    echo '</ul>Скористайтеся автопризначенням гейтів.</div>';
}

if (!$rows) {
    echo '<p class="empty">На цю дату рядків плану немає. Натисніть «Сформувати план з розкладу».</p>';
}
echo '<div class="table-wrap"><table class="data dispatch"><thead><tr><th>Час</th><th>Рейс</th><th>Напрямок</th>'
   . '<th>Статус</th><th>Очікується</th><th>Фактично</th><th>Гейт</th><th>Борт</th><th>Примітка</th><th></th></tr></thead><tbody>';
$local = fn(?string $v) => $v ? date('Y-m-d\TH:i', strtotime($v)) : '';
foreach ($rows as $r) {
    $fid = 'f' . $r['instance_id'];
    echo '<tr><td class="time">' . App::fmtTime($r['sched_dt']) . '</td><td><b>' . $h($r['flight_number']) . '</b></td>'
       . '<td>' . $h($r['city']) . ' <span class="code">' . $h($r['iata_code']) . '</span></td>';
    echo '<td><select name="status" form="' . $fid . '">';
    foreach (App::STATUS_BY_DIR[$dir] as $s) {
        echo '<option value="' . $s . '"' . ($s === $r['status'] ? ' selected' : '') . '>' . App::STATUS[$s][0] . '</option>';
    }
    echo '</select></td>';
    echo '<td><input type="datetime-local" name="est_time" form="' . $fid . '" value="' . $local($r['est_time']) . '"></td>';
    echo '<td><input type="datetime-local" name="actual_time" form="' . $fid . '" value="' . $local($r['actual_time']) . '"></td>';
    echo '<td><select name="gate_id" form="' . $fid . '"><option value="">-</option>';
    foreach ($gates as $g) {
        if ($g['is_active'] || (int)$g['gate_id'] === (int)$r['gate_id']) {
            $sel = (int)$g['gate_id'] === (int)$r['gate_id'] ? ' selected' : '';
            echo '<option value="' . $g['gate_id'] . '"' . $sel . '>' . $h($g['gate_code'] . ' (≤' . $g['max_size'] . ')') . '</option>';
        }
    }
    echo '</select></td><td><select name="aircraft_id" form="' . $fid . '"><option value="">-</option>';
    foreach ($aircraft as $a) {
        if ((int)$a['airline_id'] === (int)$r['airline_id'] || (int)$a['aircraft_id'] === (int)$r['aircraft_id']) {
            $sel = (int)$a['aircraft_id'] === (int)$r['aircraft_id'] ? ' selected' : '';
            echo '<option value="' . $a['aircraft_id'] . '"' . $sel . '>' . $h($a['label']) . '</option>';
        }
    }
    echo '</select></td><td><input name="remark" maxlength="200" form="' . $fid . '" value="' . $h($r['remark']) . '"></td>';
    echo '<td><form method="post" id="' . $fid . '">' . Auth::csrfField()
       . '<input type="hidden" name="action" value="update"><input type="hidden" name="instance_id" value="' . (int)$r['instance_id'] . '">'
       . '<input type="hidden" name="date" value="' . $h($date) . '"><input type="hidden" name="dir" value="' . $dir . '">'
       . '<button class="btn small">Зберегти</button></form></td></tr>';
}
echo '</tbody></table></div>';
App::footer();
