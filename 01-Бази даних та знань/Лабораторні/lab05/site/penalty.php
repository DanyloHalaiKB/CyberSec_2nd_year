<?php
// penalty.php — завдання 3: призначення стягнення процедурою pr_register_penalty.
// Усю бізнес-логіку (перевірки, вставка, оновлення total_fines, журнал) виконує процедура в одній транзакції;
// сторінка лише передає параметри й показує рядок p_result.
include_once 'db.php';
include_once 'lib.php';
include_once 'lab5_lib.php';

$errors = [];
$msg = null;
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $doc  = field_id($_POST, 'doc_id', $errors);
    $type = field_id($_POST, 'penalty_type_id', $errors);
    $size = field_money($_POST, 'size', 'Розмір', $errors);
    $by   = field_choice($_POST, 'imposed_by', 'Хто призначив', ['поліція', 'суд'], $errors);
    if (!$errors) {
        try {
            // розмір передаємо рядком ('s'): MySQL сам приведе його до DECIMAL(10,2)
            [, $msg] = call_proc($dbc, 'CALL pr_register_penalty(?, ?, ?, ?, @out)', 'iiss', $doc, $type, $size, $by);
        } catch (mysqli_sql_exception $e) {
            $errors[] = 'Помилка виконання процедури.';
        }
    }
}
page_start('Призначення стягнення');
if ($errors) { show_errors($errors); }
if ($msg !== null) {
    echo '<p class="' . (strncmp($msg, 'OK', 2) === 0 ? 'ok' : 'err') . '"><b>' . h($msg) . '</b></p>';
}
$docs  = mysqli_query($dbc, "SELECT d.doc_id, d.form_number, d.is_actual, p.full_name
                             FROM legal_document d JOIN participant pa ON pa.participant_id = d.participant_id
                             JOIN person p ON p.person_id = pa.person_id ORDER BY d.doc_id");
$types = mysqli_query($dbc, 'SELECT penalty_type_id, penalty_name, size_unit FROM penalty_type ORDER BY penalty_type_id');
?>
<form method="post" action="penalty.php">
  <p>Документ:<br><select name="doc_id" required><option value="">— оберіть —</option>
    <?php while ($r = mysqli_fetch_assoc($docs)) {
        echo '<option value="' . (int)$r['doc_id'] . '">' . h($r['form_number'] . ' — ' . $r['full_name'] . ($r['is_actual'] == 0 ? ' (неактуальний)' : '')) . '</option>';
    } ?>
  </select></p>
  <p>Вид стягнення:<br><select name="penalty_type_id" required><option value="">— оберіть —</option>
    <?php while ($r = mysqli_fetch_assoc($types)) {
        echo '<option value="' . (int)$r['penalty_type_id'] . '">' . h($r['penalty_name'] . ' (' . $r['size_unit'] . ')') . '</option>';
    } ?>
  </select></p>
  <p>Розмір (залиште порожнім, якщо вид стягнення без розміру):<br><input name="size" maxlength="11"></p>
  <p>Хто призначив:<br><select name="imposed_by" required><option value="поліція">поліція</option><option value="суд">суд</option></select></p>
  <p><input type="submit" value="Призначити стягнення"></p>
</form>
<?php
$res = mysqli_query($dbc, "SELECT d.form_number, pt.penalty_name, ip.penalty_size, ip.imposed_by, ip.execution_status
                           FROM imposed_penalty ip JOIN legal_document d ON d.doc_id = ip.doc_id
                           JOIN penalty_type pt ON pt.penalty_type_id = ip.penalty_type_id ORDER BY ip.imposed_id DESC LIMIT 10");
echo '<h3>Останні призначені стягнення</h3><table><tr><th>Бланк</th><th>Вид</th><th>Розмір</th><th>Призначив</th><th>Виконання</th></tr>';
while ($r = mysqli_fetch_assoc($res)) {
    echo '<tr><td>' . h($r['form_number']) . '</td><td>' . h($r['penalty_name']) . '</td><td>' . h($r['penalty_size']) . '</td><td>'
       . h($r['imposed_by']) . '</td><td>' . h($r['execution_status']) . '</td></tr>';
}
echo '</table>';
page_end();
