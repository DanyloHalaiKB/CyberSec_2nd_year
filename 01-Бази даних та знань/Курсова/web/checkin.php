<?php
declare(strict_types=1);
/**
 * Реєстрація пасажирів на виліт: пошук квитка за номером або прізвищем,
 * призначення місця і реєстрація багажу.
 * Диспетчер бачить номер паспорта в маскованому вигляді (FA****56),
 * адміністратор - повністю (принцип мінімізації доступу до персональних даних).
 */
require __DIR__ . '/inc/bootstrap.php';
Auth::requireRole('dispatcher', 'admin');

$db   = Database::app();
$h    = [App::class, 'h'];
$date = App::dateParam($_GET['date'] ?? $_POST['date'] ?? null, App::defaultDate($db));
$q    = strtoupper(trim((string)($_GET['q'] ?? $_POST['q'] ?? '')));
$isAdmin = Auth::hasRole('admin');

if ($_SERVER['REQUEST_METHOD'] === 'POST' && ($_POST['action'] ?? '') === 'checkin') {
    $tid  = (int)$_POST['ticket_id'];
    $seat = strtoupper(trim((string)$_POST['seat']));
    $bag  = (int)($_POST['baggage_kg'] ?? 0);
    try {
        if (!preg_match('/^[0-9]{1,2}[A-K]$/', $seat)) {
            throw new InvalidArgumentException('Місце вказується як ряд і літера, напр. 14C.');
        }
        if ($bag < 0 || $bag > 64) {
            throw new InvalidArgumentException('Вага багажу: 0-64 кг.');
        }
        // реєстрація можлива лише на виліт, який ще не відбувся і не скасований
        $st = $db->prepare("SELECT fi.status, f.direction FROM ticket tk
                              JOIN flight_instance fi ON fi.instance_id = tk.instance_id
                              JOIN flight f ON f.flight_id = fi.flight_id WHERE tk.ticket_id = ?");
        $st->execute([$tid]);
        $info = $st->fetch();
        if (!$info || $info['direction'] !== 'DEP' || !in_array($info['status'], ['SCHEDULED', 'CHECKIN', 'DELAYED'], true)) {
            throw new InvalidArgumentException('Реєстрація на цей рейс закрита або недоступна.');
        }
        $db->prepare('UPDATE ticket SET seat = ?, baggage_kg = ?, checked_in = TRUE WHERE ticket_id = ?')
           ->execute([$seat, $bag, $tid]);
        Auth::audit('CHECKIN', 'ticket', $tid, "seat=$seat; baggage=$bag");
        App::flash('success', "Пасажира зареєстровано, місце $seat.");
    } catch (PDOException $e) {
        // 1062 на uq_ticket_seat означає, що місце вже зайняте
        App::flash('error', (int)($e->errorInfo[1] ?? 0) === 1062 ? "Місце $seat уже зайняте." : Database::humanError($e));
    } catch (InvalidArgumentException $e) {
        App::flash('error', $e->getMessage());
    }
    App::redirect('checkin.php?date=' . $date . '&q=' . urlencode($q));
}

$rows = [];
if ($q !== '') {
    $passportExpr = $isAdmin ? 'p.passport_no' : 'm.passport_masked';
    $st = $db->prepare(
        "SELECT tk.ticket_id, tk.ticket_number, tk.travel_class, tk.seat, tk.baggage_kg, tk.checked_in,
                p.last_name, p.first_name, $passportExpr AS passport,
                f.flight_number, f.direction, fi.status, ap.city, TIMESTAMP(fi.flight_date, f.sched_time) AS sched_dt
           FROM ticket tk
           JOIN passenger p          ON p.passenger_id = tk.passenger_id
           JOIN v_passenger_masked m ON m.passenger_id = p.passenger_id
           JOIN flight_instance fi   ON fi.instance_id = tk.instance_id
           JOIN flight f             ON f.flight_id    = fi.flight_id
           JOIN airport ap           ON ap.airport_id  = f.airport_id
          WHERE fi.flight_date = ? AND (tk.ticket_number = ? OR p.last_name LIKE ?)
          ORDER BY f.sched_time, p.last_name
          LIMIT 50");
    $st->execute([$date, $q, $q . '%']);
    $rows = $st->fetchAll();
}

App::header('Реєстрація пасажирів');
echo '<form method="get" class="toolbar"><input type="date" name="date" value="' . $h($date) . '">'
   . '<input type="search" name="q" value="' . $h($q) . '" placeholder="№ квитка або прізвище латиницею" required>'
   . '<button class="btn">Знайти</button></form>';

if ($q !== '' && !$rows) {
    echo '<p class="empty">Квитків на ' . $h(date('d.m.Y', strtotime($date))) . ' за запитом «' . $h($q) . '» не знайдено.</p>';
}
if ($rows) {
    echo '<div class="table-wrap"><table class="data"><thead><tr><th>Квиток</th><th>Пасажир</th><th>Паспорт</th><th>Рейс</th>'
       . '<th>Час</th><th>Статус</th><th>Клас</th><th>Місце / багаж</th></tr></thead><tbody>';
    foreach ($rows as $r) {
        echo '<tr><td>' . $h($r['ticket_number']) . '</td><td><b>' . $h($r['last_name'] . ' ' . $r['first_name']) . '</b></td>'
           . '<td>' . $h($r['passport']) . '</td><td>' . $h($r['flight_number'] . ' · ' . $r['city']) . '</td>'
           . '<td>' . App::fmtTime($r['sched_dt']) . '</td><td>' . App::statusBadge($r['status']) . '</td>'
           . '<td>' . ($r['travel_class'] === 'BUSINESS' ? 'Бізнес' : 'Економ') . '</td><td>';
        if ($r['checked_in']) {
            echo '<span class="badge st-done">Зареєстрований</span> ' . $h($r['seat']) . ', ' . (int)$r['baggage_kg'] . ' кг';
        } elseif ($r['direction'] === 'DEP' && in_array($r['status'], ['SCHEDULED', 'CHECKIN', 'DELAYED'], true)) {
            echo '<form method="post" class="inline">' . Auth::csrfField()
               . '<input type="hidden" name="action" value="checkin"><input type="hidden" name="ticket_id" value="' . (int)$r['ticket_id'] . '">'
               . '<input type="hidden" name="date" value="' . $h($date) . '"><input type="hidden" name="q" value="' . $h($q) . '">'
               . '<input name="seat" size="4" placeholder="12C" required> <input type="number" name="baggage_kg" min="0" max="64" value="0" class="w-num"> кг '
               . '<button class="btn small">Зареєструвати</button></form>';
        } else {
            echo '<span class="muted">недоступно</span>';
        }
        echo '</td></tr>';
    }
    echo '</tbody></table></div>';
}
App::footer();
