<?php
// index.php — головна сторінка: лічильник відвідувань, меню, дані з подання v_document_public.
include_once 'db.php';
include_once 'lib.php';

// Лічильник відвідувань: число у файлі counter.txt; flock не дає двом запитам зіпсувати файл
$file = __DIR__ . '/counter.txt';
$fp = fopen($file, 'c+');
flock($fp, LOCK_EX);
$count = (int)stream_get_contents($fp) + 1;
ftruncate($fp, 0);
rewind($fp);
fwrite($fp, (string)$count);
flock($fp, LOCK_UN);
fclose($fp);

page_start('Управління патрульної поліції');
echo '<p>Кількість відвідувань сторінки: <b>' . $count . '</b></p>';

// Без параметрів від користувача, тому звичайний запит 
$res = mysqli_query($dbc,
    'SELECT form_number, doc_kind, drawn_dt, person, article, officer, review_status
     FROM v_document_public ORDER BY drawn_dt DESC');

echo '<h3>Актуальні документи (подання)</h3>';
echo '<table><tr><th>Бланк</th><th>Вид</th><th>Дата</th><th>Особа</th><th>Стаття</th><th>Склав</th><th>Статус</th></tr>';
while ($row = mysqli_fetch_assoc($res)) {
    echo '<tr><td>' . h($row['form_number']) . '</td><td>' . h($row['doc_kind']) . '</td><td>' . h($row['drawn_dt'])
       . '</td><td>' . h($row['person']) . '</td><td>' . h($row['article']) . '</td><td>' . h($row['officer'])
       . '</td><td>' . h($row['review_status']) . '</td></tr>';
}
echo '</table>';
page_end();
