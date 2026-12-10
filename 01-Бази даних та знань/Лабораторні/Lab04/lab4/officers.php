<?php
// officers.php — перелік патрульних (без ідентифікаторів на екрані) з фото і кнопками дій.
include_once 'db.php';
include_once 'lib.php';

page_start('Патрульні');
$res = mysqli_query($dbc,
    'SELECT o.officer_id, o.badge_number, o.full_name, o.rank_name, o.birth_date, o.phone, o.photo_file, u.unit_name
     FROM patrol_officer o JOIN unit u ON u.unit_id = o.unit_id
     ORDER BY o.full_name');

echo '<table><tr><th>Фото</th><th>Жетон</th><th>ПІБ</th><th>Звання</th><th>Дата народження</th><th>Телефон</th><th>Підрозділ</th><th>Дії</th></tr>';
while ($r = mysqli_fetch_assoc($res)) {
    $img = $r['photo_file'] ? '<img class="ph" src="images/' . h($r['photo_file']) . '" alt="фото">' : '—';
    echo '<tr><td>' . $img . '</td><td>' . h($r['badge_number']) . '</td><td>' . h($r['full_name']) . '</td><td>' . h($r['rank_name'])
       . '</td><td>' . h($r['birth_date']) . '</td><td>' . h($r['phone'] ?? '') . '</td><td>' . h($r['unit_name']) . '</td><td>';
    // ключ передаємо лише прихованим полем методом POST (не в адресі і не на екрані)
    echo '<form class="inline" method="post" action="officer_form.php"><input type="hidden" name="pid" value="' . (int)$r['officer_id'] . '"><input type="submit" value="Редагувати"></form> ';
    echo '<form class="inline" method="post" action="officer_delete.php"><input type="hidden" name="pid" value="' . (int)$r['officer_id'] . '"><input type="submit" value="Видалити"></form>';
    echo '</td></tr>';
}
echo '</table>';
page_end();
