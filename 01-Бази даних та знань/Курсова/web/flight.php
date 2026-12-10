<?php
declare(strict_types=1);
/** Довідка про виконання рейсу (публічна сторінка, дані з v_board). */
require __DIR__ . '/inc/bootstrap.php';

$db = Database::guest();
$h  = [App::class, 'h'];
$st = $db->prepare('SELECT * FROM v_board WHERE instance_id = ?');
$st->execute([(int)($_GET['id'] ?? 0)]);
$r = $st->fetch();

if (!$r) {
    http_response_code(404);
    App::header('Рейс не знайдено');
    echo '<p><a href="index.php">До табло</a></p>';
    App::footer();
    exit;
}

$st = $db->prepare('SELECT website, phone FROM airline WHERE iata_code = ?');
$st->execute([$r['airline_code']]);
$al = $st->fetch() ?: [];

App::header('Рейс ' . $r['flight_number'] . ' · ' . date('d.m.Y', strtotime($r['flight_date'])));
$dirText = $r['direction'] === 'DEP' ? 'Виліт до' : 'Приліт з';
echo '<section class="card flight-card">';
echo '<div class="big">' . $h($dirText . ' ' . $r['city']) . ' <span class="code">' . $h($r['airport_code']) . '</span></div>';
echo '<div>' . App::statusBadge($r['status']) . '</div><dl>';
$items = [
    'Авіакомпанія'       => $r['airline_name'] . ' (' . $r['airline_code'] . ')',
    'Країна'             => $r['country'],
    'За розкладом'       => date('d.m.Y H:i', strtotime($r['sched_dt'])),
    'Очікується'         => $r['est_time'] ? date('d.m.Y H:i', strtotime($r['est_time'])) : '-',
    'Фактично'           => $r['actual_time'] ? date('d.m.Y H:i', strtotime($r['actual_time'])) : '-',
    'Термінал'           => $r['terminal_code'] ?? '-',
    'Гейт'               => $r['gate_code'] ?? 'ще не призначено',
    'Примітка'           => $r['remark'] ?? '-',
    'Довідкова авіакомпанії' => $al['phone'] ?? '-',
];
foreach ($items as $k => $v) {
    echo '<dt>' . $h($k) . '</dt><dd>' . $h($v) . '</dd>';
}
echo '</dl>';
if (!empty($al['website'])) {
    echo '<p><a href="' . $h($al['website']) . '" rel="noopener noreferrer" target="_blank">Сайт авіакомпанії ↗</a></p>';
}
echo '</section><p><a href="index.php?date=' . $h($r['flight_date']) . '&dir=' . $h($r['direction']) . '">← До табло</a></p>';
App::footer();
