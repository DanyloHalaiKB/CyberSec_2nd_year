<?php
declare(strict_types=1);
/**
 * Розклад (адміністратор): дні виконання рейсів (таблиця flight_day).
 * Сітка «рейс × день тижня» з прапорцями; збереження - однією транзакцією.
 * Самі рейси (номер, час, напрям) редагуються в розділі «Довідники → Рейси».
 */
require __DIR__ . '/inc/bootstrap.php';
Auth::requireRole('admin');

$db = Database::app();
$h  = [App::class, 'h'];

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $flightId = (int)$_POST['flight_id'];
    $days = array_values(array_unique(array_filter(
        array_map('intval', (array)($_POST['days'] ?? [])), fn($d) => $d >= 1 && $d <= 7)));
    try {
        $db->beginTransaction();
        $db->prepare('DELETE FROM flight_day WHERE flight_id = ?')->execute([$flightId]);
        $ins = $db->prepare('INSERT INTO flight_day (flight_id, day_of_week) VALUES (?, ?)');
        foreach ($days as $d) {
            $ins->execute([$flightId, $d]);
        }
        $db->commit();
        Auth::audit('SCHEDULE', 'flight_day', $flightId, 'дні=' . implode(',', $days));
        App::flash('success', 'Дні виконання збережено.');
    } catch (PDOException $e) {
        $db->rollBack();
        App::flash('error', Database::humanError($e));
    }
    App::redirect('schedule.php#fl' . $flightId);
}

$rows = $db->query(
    "SELECT f.flight_id, f.flight_number, f.direction, f.sched_time, f.valid_from, f.valid_to,
            al.name AS airline, ap.city, GROUP_CONCAT(fd.day_of_week ORDER BY fd.day_of_week) AS days
       FROM flight f
       JOIN airline al ON al.airline_id = f.airline_id
       JOIN airport ap ON ap.airport_id = f.airport_id
       LEFT JOIN flight_day fd ON fd.flight_id = f.flight_id
      GROUP BY f.flight_id, f.flight_number, f.direction, f.sched_time, f.valid_from, f.valid_to, al.name, ap.city
      ORDER BY f.direction, f.sched_time")->fetchAll();

App::header('Розклад: дні виконання рейсів');
echo '<p class="muted">Позначте дні тижня, у які виконується рейс. Процедура формування добового плану '
   . 'бере рейси саме звідси. <a href="admin.php?t=flight">Редагувати рейси →</a></p>';
echo '<div class="table-wrap"><table class="data schedule"><thead><tr><th>Рейс</th><th>Напрям</th><th>Час</th><th>Місто</th>'
   . '<th>Авіакомпанія</th><th>Діє</th>';
foreach (App::DAYS as $d) {
    echo '<th>' . $d . '</th>';
}
echo '<th></th></tr></thead><tbody>';
foreach ($rows as $r) {
    $set = array_map('intval', explode(',', (string)$r['days']));
    $fid = 'sch' . $r['flight_id'];
    echo '<tr id="fl' . $r['flight_id'] . '"><td><b>' . $h($r['flight_number']) . '</b></td>'
       . '<td>' . ($r['direction'] === 'DEP' ? 'виліт' : 'приліт') . '</td><td>' . substr($r['sched_time'], 0, 5) . '</td>'
       . '<td>' . $h($r['city']) . '</td><td>' . $h($r['airline']) . '</td>'
       . '<td class="small">' . date('d.m.y', strtotime($r['valid_from'])) . '-' . date('d.m.y', strtotime($r['valid_to'])) . '</td>';
    foreach (App::DAYS as $n => $d) {
        echo '<td class="center"><input type="checkbox" form="' . $fid . '" name="days[]" value="' . $n . '"'
           . (in_array($n, $set, true) ? ' checked' : '') . '></td>';
    }
    echo '<td><form method="post" id="' . $fid . '">' . Auth::csrfField()
       . '<input type="hidden" name="flight_id" value="' . $r['flight_id'] . '"><button class="btn small">Зберегти</button></form></td></tr>';
}
echo '</tbody></table></div>';
App::footer();
