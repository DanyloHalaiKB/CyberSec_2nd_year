<?php
declare(strict_types=1);
/**
 * Публічне табло вильотів і прильотів (доступне всім, без входу).
 * Працює через обліковий запис MySQL airport_guest, який бачить лише представлення v_board.
 * Можливості: вибір дати й напряму, пошук за номером рейсу або містом, фільтр за статусом.
 */
require __DIR__ . '/inc/bootstrap.php';

$db   = Database::guest();
$h    = [App::class, 'h'];
$date = App::dateParam($_GET['date'] ?? null, App::defaultDate($db));
$dir  = ($_GET['dir'] ?? 'DEP') === 'ARR' ? 'ARR' : 'DEP';
$q    = trim((string)($_GET['q'] ?? ''));
$stat = (string)($_GET['status'] ?? '');

$sql  = 'SELECT * FROM v_board WHERE flight_date = ? AND direction = ?';
$args = [$date, $dir];
if ($q !== '') {
    $sql   .= ' AND (flight_number LIKE ? OR city LIKE ? OR airport_code LIKE ? OR airline_name LIKE ?)';
    $like   = '%' . $q . '%';
    array_push($args, $like, $like, $like, $like);
}
if (isset(App::STATUS[$stat])) {
    $sql   .= ' AND status = ?';
    $args[] = $stat;
}
$st = $db->prepare($sql . ' ORDER BY sched_dt');
$st->execute($args);
$rows = $st->fetchAll();

App::header($dir === 'DEP' ? 'Табло вильотів' : 'Табло прильотів');

$prev = date('Y-m-d', strtotime($date . ' -1 day'));
$next = date('Y-m-d', strtotime($date . ' +1 day'));
$link = fn(array $p) => 'index.php?' . http_build_query(array_merge(['date' => $date, 'dir' => $dir], $p));

echo '<div class="tabs">';
echo '<a class="' . ($dir === 'DEP' ? 'active' : '') . '" href="' . $h($link(['dir' => 'DEP'])) . '">🛫 Виліт</a>';
echo '<a class="' . ($dir === 'ARR' ? 'active' : '') . '" href="' . $h($link(['dir' => 'ARR'])) . '">🛬 Приліт</a>';
echo '</div>';

echo '<form method="get" class="toolbar"><input type="hidden" name="dir" value="' . $dir . '">';
echo '<a class="btn secondary" href="' . $h($link(['date' => $prev])) . '">◀</a>';
echo '<input type="date" name="date" value="' . $h($date) . '">';
echo '<a class="btn secondary" href="' . $h($link(['date' => $next])) . '">▶</a>';
echo '<input type="search" name="q" value="' . $h($q) . '" placeholder="Рейс, місто, авіакомпанія">';
echo '<select name="status"><option value="">Усі статуси</option>';
foreach (App::STATUS_BY_DIR[$dir] as $s) {
    echo '<option value="' . $s . '"' . ($s === $stat ? ' selected' : '') . '>' . App::STATUS[$s][0] . '</option>';
}
echo '</select><button class="btn">Показати</button></form>';

echo '<div class="board"><table><thead><tr><th>Час</th><th>Рейс</th><th>'
   . ($dir === 'DEP' ? 'Пункт призначення' : 'Звідки') . '</th><th>Авіакомпанія</th><th>Очікується</th>'
   . '<th>Термінал / гейт</th><th>Статус</th></tr></thead><tbody>';
if (!$rows) {
    echo '<tr><td colspan="7" class="empty">На цю дату рейсів не знайдено.</td></tr>';
}
foreach ($rows as $r) {
    $est  = $r['actual_time'] ?: $r['est_time'];
    $gate = $r['gate_code'] ? $r['terminal_code'] . ' · ' . $r['gate_code'] : '-';
    echo '<tr><td class="time">' . App::fmtTime($r['sched_dt']) . '</td>'
       . '<td class="flt"><a href="flight.php?id=' . (int)$r['instance_id'] . '">' . $h($r['flight_number']) . '</a></td>'
       . '<td>' . $h($r['city']) . ' <span class="code">' . $h($r['airport_code']) . '</span></td>'
       . '<td>' . $h($r['airline_name']) . '</td>'
       . '<td class="time">' . App::fmtTime($est) . '</td>'
       . '<td>' . $h($gate) . '</td>'
       . '<td>' . App::statusBadge($r['status']) . '</td></tr>';
}
echo '</tbody></table></div>';
echo '<p class="muted">Рейсів: ' . count($rows) . '. Дані оновлюються диспетчерами в реальному часі; '
   . 'гейт може змінитися - стежте за табло в терміналі.</p>';
App::footer();
