<?php
// documents.php — актуальні документи з подання v_document_public (без ідентифікаторів)
// і архів неактуальних. Ключем для дій є номер бланка (унікальний), переданий прихованим полем.
include_once 'db.php';
include_once 'lib.php';

function action_btn($action, $fn, $label, $target = 'doc_action.php') {
    $t = '<form class="inline" method="post" action="' . $target . '"><input type="hidden" name="fn" value="' . h($fn) . '">';
    if ($action !== '') { $t .= '<input type="hidden" name="action" value="' . h($action) . '">'; }
    return $t . '<input type="submit" value="' . h($label) . '"></form> ';
}

page_start('Документи');
$res = mysqli_query($dbc,
    'SELECT form_number, doc_kind, drawn_dt, person, article, officer, review_status
     FROM v_document_public ORDER BY drawn_dt DESC');
echo '<h3>Актуальні (подання)</h3>';
echo '<table><tr><th>Бланк</th><th>Вид</th><th>Дата</th><th>Особа</th><th>Стаття</th><th>Склав</th><th>Статус</th><th>Дії</th></tr>';
while ($r = mysqli_fetch_assoc($res)) {
    echo '<tr><td>' . h($r['form_number']) . '</td><td>' . h($r['doc_kind']) . '</td><td>' . h($r['drawn_dt']) . '</td><td>' . h($r['person'])
       . '</td><td>' . h($r['article']) . '</td><td>' . h($r['officer']) . '</td><td>' . h($r['review_status']) . '</td><td>'
       . action_btn('', $r['form_number'], 'Редагувати', 'doc_form.php')
       . action_btn('deactivate', $r['form_number'], 'Зняти з актуальних') . '</td></tr>';
}
echo '</table>';

$res = mysqli_query($dbc, 'SELECT form_number, doc_kind, drawn_dt, review_status FROM legal_document
                           WHERE is_actual = 0 ORDER BY drawn_dt DESC');
echo '<h3>Архів (неактуальні документи)</h3>';
echo '<table><tr><th>Бланк</th><th>Вид</th><th>Дата</th><th>Статус</th><th>Дії</th></tr>';
while ($r = mysqli_fetch_assoc($res)) {
    echo '<tr><td>' . h($r['form_number']) . '</td><td>' . h($r['doc_kind']) . '</td><td>' . h($r['drawn_dt']) . '</td><td>' . h($r['review_status'])
       . '</td><td>' . action_btn('restore', $r['form_number'], 'Відновити') . action_btn('purge', $r['form_number'], 'Видалити остаточно') . '</td></tr>';
}
echo '</table>';
page_end();
