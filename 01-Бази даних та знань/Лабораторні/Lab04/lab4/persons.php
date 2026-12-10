<?php
// persons.php — перелік осіб (учасників подій) без ідентифікаторів на екрані.
include_once 'db.php';
include_once 'lib.php';

page_start('Особи');
$res = mysqli_query($dbc,
    'SELECT person_id, full_name, birth_date, address, doc_type, doc_series, doc_number, driver_license
     FROM person ORDER BY full_name');

echo '<table><tr><th>ПІБ</th><th>Дата народження</th><th>Адреса</th><th>Документ</th><th>Посвідчення водія</th><th>Дії</th></tr>';
while ($r = mysqli_fetch_assoc($res)) {
    $doc = $r['doc_type'] . ' ' . ($r['doc_series'] ?? '') . ' ' . $r['doc_number'];
    echo '<tr><td>' . h($r['full_name']) . '</td><td>' . h($r['birth_date']) . '</td><td>' . h($r['address'] ?? '')
       . '</td><td>' . h($doc) . '</td><td>' . h($r['driver_license'] ?? '') . '</td><td>';
    echo '<form class="inline" method="post" action="person_form.php"><input type="hidden" name="pid" value="' . (int)$r['person_id'] . '"><input type="submit" value="Редагувати"></form> ';
    echo '<form class="inline" method="post" action="person_delete.php"><input type="hidden" name="pid" value="' . (int)$r['person_id'] . '"><input type="submit" value="Видалити"></form>';
    echo '</td></tr>';
}
echo '</table>';
page_end();
