<?php
// person_form.php — форма додавання (без pid) або редагування особи (pid прихованим полем POST).
include_once 'db.php';
include_once 'lib.php';
include_once 'doc_types.php';

$errors = [];
$p = ['full_name' => '', 'birth_date' => '', 'address' => '', 'doc_type' => '', 'doc_series' => '', 'doc_number' => '', 'driver_license' => ''];
$pid = null;
if ($_SERVER['REQUEST_METHOD'] === 'POST' && isset($_POST['pid'])) {
    $pid = field_id($_POST, 'pid', $errors);
    if ($pid !== null) {
        $found = db_one($dbc, 'SELECT full_name, birth_date, address, doc_type, doc_series, doc_number, driver_license
                               FROM person WHERE person_id = ?', 'i', $pid);
        if ($found) { $p = $found; } else { $errors[] = 'Запис не знайдено.'; }
    }
}

page_start(isset($_POST['pid']) ? 'Редагування особи' : 'Додавання особи');
if ($errors) { show_errors($errors); page_end(); exit; }
?>
<form method="post" action="person_save.php">
  <?php if ($pid): ?><input type="hidden" name="pid" value="<?= (int)$pid ?>"><?php endif; ?>
  <p>ПІБ:<br>
     <input name="full_name" value="<?= h($p['full_name']) ?>" required minlength="5" maxlength="100" size="40"
            pattern="[А-ЩЬЮЯҐЄІЇа-щьюяґєії'’\- ]*[А-ЩЬЮЯҐЄІЇа-щьюяґєії][А-ЩЬЮЯҐЄІЇа-щьюяґєії'’\- ]*" title="Лише українські літери, пробіл, дефіс, апостроф"></p>
  <p>Дата народження:<br>
     <input type="date" name="birth_date" value="<?= h($p['birth_date']) ?>" required min="1920-01-01" max="<?= date('Y-m-d') ?>"></p>
  <p>Адреса (необов'язково):<br>
     <input name="address" value="<?= h($p['address'] ?? '') ?>" maxlength="150" size="50" pattern=".*[^\s].*"></p>
  <p>Тип документа:<br><select name="doc_type" required>
     <option value="">— оберіть —</option>
     <?php foreach ($DOC_TYPES as $t): ?>
       <option value="<?= h($t) ?>" <?= $t === $p['doc_type'] ? 'selected' : '' ?>><?= h($t) ?></option>
     <?php endforeach; ?>
  </select></p>
  <p>Серія (2 великі українські літери; для ID-картки — порожньо):<br>
     <input name="doc_series" value="<?= h($p['doc_series'] ?? '') ?>" maxlength="2" size="4" pattern="[А-ЩЬЮЯҐЄІЇ]{2}"></p>
  <p>Номер (паспорт — 6 цифр, ID-картка — 9 цифр, закордонний — 6 цифр):<br>
     <input name="doc_number" value="<?= h($p['doc_number']) ?>" required maxlength="9" size="12" pattern="[0-9]{6}|[0-9]{9}"></p>
  <p>Посвідчення водія (необов'язково, 3 великі літери і 6 цифр, наприклад ВХА123456):<br>
     <input name="driver_license" value="<?= h($p['driver_license'] ?? '') ?>" maxlength="9" size="12" pattern="[А-ЩЬЮЯҐЄІЇ]{3}[0-9]{6}"></p>
  <input type="submit" value="Зберегти">
</form>
<?php
page_end();
