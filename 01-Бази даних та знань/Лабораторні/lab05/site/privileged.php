<?php
// privileged.php — завдання 4: привілейовані документи (не більше 3 на патрульного).
// Статус призначає процедура pr_set_privileged (REPEATABLE READ + SELECT ... FOR UPDATE).
include_once 'db.php';
include_once 'lib.php';
include_once 'lab5_lib.php';

$errors = [];
$msg = null;
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $doc = field_id($_POST, 'doc_id', $errors);
    $demote = null;
    if (isset($_POST['demote_id']) && trim($_POST['demote_id']) !== '') { $demote = field_id($_POST, 'demote_id', $errors); }
    if (!$errors) {
        try {
            [, $msg] = call_proc($dbc, 'CALL pr_set_privileged(?, ?, @out)', 'ii', $doc, $demote);
        } catch (mysqli_sql_exception $e) {
            $errors[] = 'Помилка виконання процедури.';
        }
    }
}
page_start('Привілейовані документи');
if ($errors) { show_errors($errors); }
if ($msg !== null) {
    echo '<p class="' . (strncmp($msg, 'OK', 2) === 0 ? 'ok' : 'err') . '"><b>' . h($msg) . '</b></p>';
}
$cand = mysqli_query($dbc, "SELECT d.doc_id, d.form_number, d.is_actual, o.full_name FROM legal_document d
                            JOIN patrol_officer o ON o.officer_id = d.officer_id WHERE d.is_actual > 0 ORDER BY o.full_name, d.doc_id");
$opts = '';
while ($r = mysqli_fetch_assoc($cand)) {
    $opts .= '<option value="' . (int)$r['doc_id'] . '">' . h($r['full_name'] . ' — ' . $r['form_number'] . ($r['is_actual'] == 2 ? ' ★' : '')) . '</option>';
}
?>
<form method="post" action="privileged.php">
  <p>Зробити привілейованим (★ — уже привілейований):<br><select name="doc_id" required><option value="">— оберіть —</option><?= $opts ?></select></p>
  <p>Якщо квота (3) заповнена — забрати статус у документа (необов'язково; інакше буде знято з документа з найменшою сумою штрафів):<br>
     <select name="demote_id"><option value="">— автоматично —</option><?= $opts ?></select></p>
  <p><input type="submit" value="Призначити"></p>
</form>
<?php
$res = mysqli_query($dbc, 'SELECT form_number, officer, person, drawn_dt, fines_sum FROM v_document_privileged ORDER BY officer, doc_id');
echo '<h3>Привілейовані документи (подання v_document_privileged)</h3>';
echo '<table><tr><th>Бланк</th><th>Патрульний</th><th>Особа</th><th>Дата</th><th>Сума штрафів, грн</th></tr>';
while ($r = mysqli_fetch_assoc($res)) {
    echo '<tr><td>' . h($r['form_number']) . '</td><td>' . h($r['officer']) . '</td><td>' . h($r['person']) . '</td><td>'
       . h($r['drawn_dt']) . '</td><td>' . h($r['fines_sum']) . '</td></tr>';
}
echo '</table>';
page_end();
