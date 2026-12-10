<?php
declare(strict_types=1);
/** Довідкова інформація для пасажирів: термінали, авіакомпанії, напрямки (публічна сторінка). */
require __DIR__ . '/inc/bootstrap.php';

$db = Database::guest();
$h  = [App::class, 'h'];
App::header('Довідка для пасажирів');

echo '<div class="cols">';
echo '<section class="card"><h2>Термінали</h2>';
foreach ($db->query('SELECT * FROM terminal ORDER BY terminal_code') as $t) {
    echo '<h3>' . $h($t['terminal_name']) . '</h3><p>' . $h($t['description']) . '</p>';
}
echo '</section>';

echo '<section class="card"><h2>Напрямки</h2><table class="data"><thead><tr><th>Код</th><th>Місто</th><th>Країна</th></tr></thead><tbody>';
foreach ($db->query('SELECT iata_code, city, country FROM airport ORDER BY country, city') as $a) {
    echo '<tr><td><b>' . $h($a['iata_code']) . '</b></td><td>' . $h($a['city']) . '</td><td>' . $h($a['country']) . '</td></tr>';
}
echo '</tbody></table></section></div>';

echo '<section class="card"><h2>Авіакомпанії</h2><table class="data"><thead><tr><th>Код</th><th>Назва</th><th>Країна</th>'
   . '<th>Представництво</th><th>Сайт</th></tr></thead><tbody>';
foreach ($db->query('SELECT * FROM airline ORDER BY name') as $a) {
    $site = $a['website'] ? '<a href="' . $h($a['website']) . '" rel="noopener noreferrer" target="_blank">'
          . $h(parse_url($a['website'], PHP_URL_HOST)) . '</a>' : '-';
    echo '<tr><td><b>' . $h($a['iata_code']) . '</b></td><td>' . $h($a['name']) . '</td><td>' . $h($a['country'])
       . '</td><td>' . $h($a['phone'] ?? '-') . '</td><td>' . $site . '</td></tr>';
}
echo '</tbody></table></section>';
App::footer();
