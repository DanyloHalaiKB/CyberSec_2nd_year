<?php
declare(strict_types=1);
/** Звіти: пунктуальність, завантаженість рейсів, завантаженість гейтів, пасажиропотік. Експорт у CSV. */
require __DIR__ . '/inc/bootstrap.php';
Auth::requireRole('dispatcher', 'admin');

$db     = Database::app();
$h      = [App::class, 'h'];
$report = new Report($db);
$type   = (string)($_GET['type'] ?? 'punctuality');
$def    = App::defaultDate($db);
$from   = App::dateParam($_GET['from'] ?? null, date('Y-m-d', strtotime($def . ' -6 days')));
$to     = App::dateParam($_GET['to'] ?? null, $def);
$date   = App::dateParam($_GET['date'] ?? null, $def);

$types = [
    'punctuality' => ['Пунктуальність авіакомпаній', 'period'],
    'load'        => ['Завантаженість рейсів',       'day'],
    'gates'       => ['Завантаженість гейтів',       'day'],
    'pax'         => ['Пасажиропотік за напрямками', 'period'],
];
if (!isset($types[$type])) {
    $type = 'punctuality';
}
$rows = match ($type) {
    'punctuality' => $report->punctuality($from, $to),
    'load'        => $report->load($date),
    'gates'       => $report->gateUsage($date),
    'pax'         => $report->paxFlow($from, $to),
};
$columns = [
    'punctuality' => ['airline' => 'Авіакомпанія', 'flights' => 'Рейсів', 'cancelled' => 'Скасовано', 'on_time' => 'Вчасно',
                      'otp15_pct' => 'OTP-15, %', 'avg_delay_min' => 'Сер. затримка, хв', 'max_delay_min' => 'Макс., хв', 'place' => 'Місце'],
    'load'        => ['flight_number' => 'Рейс', 'direction' => 'Напрям', 'city' => 'Місто', 'seat_capacity' => 'Місць',
                      'sold' => 'Продано', 'checked_in' => 'Зареєстровано', 'load_pct' => 'Завантаження, %'],
    'gates'       => ['gate_code' => 'Гейт', 'max_size' => 'Категорія', 'is_active' => 'Працює', 'flights' => 'Рейсів',
                      'busy_min' => 'Зайнятий, хв', 'busy_pct' => '% від 18 год'],
    'pax'         => ['country' => 'Країна', 'city' => 'Місто', 'dep_tickets' => 'Виліт', 'arr_tickets' => 'Приліт',
                      'tickets' => 'Усього квитків', 'revenue_eur' => 'Виручка, EUR'],
][$type];

if (isset($_GET['csv'])) {
    Auth::audit('REPORT_CSV', null, null, "звіт=$type");
    Report::sendCsv("report_{$type}.csv", $rows);
}

App::header('Звіти');
echo '<div class="tabs">';
foreach ($types as $k => [$label]) {
    echo '<a class="' . ($k === $type ? 'active' : '') . '" href="reports.php?type=' . $k . '">' . $label . '</a>';
}
echo '</div><form method="get" class="toolbar"><input type="hidden" name="type" value="' . $type . '">';
if ($types[$type][1] === 'period') {
    echo 'з <input type="date" name="from" value="' . $h($from) . '"> по <input type="date" name="to" value="' . $h($to) . '">';
} else {
    echo '<input type="date" name="date" value="' . $h($date) . '">';
}
echo '<button class="btn">Сформувати</button>'
   . '<button class="btn secondary" name="csv" value="1">Експорт CSV</button>'
   . '<button type="button" class="btn secondary js-print">Друк</button></form>';

// Для пунктуальності й завантаженості - проста горизонтальна діаграма
$barCol = ['punctuality' => 'otp15_pct', 'load' => 'load_pct', 'gates' => 'busy_pct'][$type] ?? null;

echo '<div class="table-wrap"><table class="data report"><thead><tr>';
foreach ($columns as $label) {
    echo '<th>' . $h($label) . '</th>';
}
if ($barCol) {
    echo '<th class="bar-col"></th>';
}
echo '</tr></thead><tbody>';
foreach ($rows as $r) {
    $total = ($r['country'] ?? '') === 'УСЬОГО' || ($r['city'] ?? '') === '- разом -';
    echo '<tr' . ($total ? ' class="row-total"' : '') . '>';
    foreach ($columns as $col => $label) {
        $v = $r[$col];
        if ($col === 'direction') {
            $v = $v === 'DEP' ? 'виліт' : 'приліт';
        } elseif ($col === 'is_active') {
            $v = $v ? 'так' : 'ні';
        }
        echo '<td>' . $h($v ?? '-') . '</td>';
    }
    if ($barCol) {
        $pct = max(0, min(100, (float)($r[$barCol] ?? 0)));
        echo '<td class="bar-col"><span class="bar bar-' . (int)round($pct / 5) * 5 . '"></span></td>';
    }
    echo '</tr>';
}
if (!$rows) {
    echo '<tr><td colspan="' . (count($columns) + 1) . '" class="empty">Немає даних за обраний період.</td></tr>';
}
echo '</tbody></table></div>';
if ($type === 'punctuality') {
    echo '<p class="muted">OTP-15 - частка виконаних рейсів, що вилетіли або прибули із затримкою не більше 15 хв '
       . '(загальноприйнятий показник пунктуальності). Скасовані рейси в OTP не враховуються.</p>';
}
App::footer();
