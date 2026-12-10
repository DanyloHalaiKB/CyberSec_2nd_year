<?php
// officer_form.php — форма додавання (без pid) або редагування (pid прийшов прихованим полем POST).
include_once 'db.php';
include_once 'lib.php';
include_once 'ranks.php';

$errors = [];
$o = ['badge_number' => '', 'full_name' => '', 'rank_name' => '', 'birth_date' => '', 'phone' => '', 'unit_id' => 0];
$pid = null;

if ($_SERVER['REQUEST_METHOD'] === 'POST' && isset($_POST['pid'])) {
    $pid = field_id($_POST, 'pid', $errors);
    if ($pid !== null) {
        $stmt = mysqli_prepare($dbc, 'SELECT badge_number, full_name, rank_name, birth_date, phone, unit_id
                                      FROM patrol_officer WHERE officer_id = ?');
        mysqli_stmt_bind_param($stmt, 'i', $pid);
        mysqli_stmt_execute($stmt);
        $found = mysqli_fetch_assoc(mysqli_stmt_get_result($stmt));
        mysqli_stmt_close($stmt);
        if ($found) { $o = $found; } else { $errors[] = 'Запис не знайдено.'; $pid = null; }
    }
}

page_start(isset($_POST['pid']) ? 'Редагування патрульного' : 'Додавання патрульного');
if ($errors) { show_errors($errors); page_end(); exit; }

$units = mysqli_query($dbc, 'SELECT unit_id, unit_name FROM unit ORDER BY unit_name');
$maxBirth = date('Y-m-d', strtotime('-18 years'));
?>
<form method="post" action="officer_save.php" enctype="multipart/form-data">
  <?php if ($pid): ?><input type="hidden" name="pid" value="<?= (int)$pid ?>"><?php endif; ?>
  <p>Номер жетона (2 латинські великі літери, дефіс, 4 цифри):<br>
     <input name="badge_number" value="<?= h($o['badge_number']) ?>" required maxlength="7" pattern="[A-Z]{2}-[0-9]{4}" title="Наприклад LV-1004"></p>
  <p>ПІБ:<br>
     <input name="full_name" value="<?= h($o['full_name']) ?>" required minlength="5" maxlength="100" size="40"
            pattern="[А-ЩЬЮЯҐЄІЇа-щьюяґєії'’\- ]*[А-ЩЬЮЯҐЄІЇа-щьюяґєії][А-ЩЬЮЯҐЄІЇа-щьюяґєії'’\- ]*" title="Лише українські літери, пробіл, дефіс, апостроф"></p>
  <p>Звання:<br><select name="rank_name" required>
     <option value="">— оберіть —</option>
     <?php foreach ($RANKS as $rk): ?>
       <option value="<?= h($rk) ?>" <?= $rk === $o['rank_name'] ? 'selected' : '' ?>><?= h($rk) ?></option>
     <?php endforeach; ?>
  </select></p>
  <p>Дата народження:<br>
     <input type="date" name="birth_date" value="<?= h($o['birth_date']) ?>" required min="1960-01-01" max="<?= $maxBirth ?>"></p>
  <p>Телефон (необов'язково, формат +380XXXXXXXXX):<br>
     <input name="phone" value="<?= h($o['phone'] ?? '') ?>" maxlength="13" pattern="\+380[0-9]{9}"></p>
  <p>Підрозділ:<br><select name="unit_id" required>
     <option value="">— оберіть —</option>
     <?php while ($u = mysqli_fetch_assoc($units)): ?>
       <option value="<?= (int)$u['unit_id'] ?>" <?= (int)$u['unit_id'] === (int)$o['unit_id'] ? 'selected' : '' ?>><?= h($u['unit_name']) ?></option>
     <?php endwhile; ?>
  </select></p>
  <p>Фото (JPG або PNG, до 2 МБ<?= $pid ? '; залиште порожнім, щоб не змінювати' : '' ?>):<br>
     <input type="file" name="photo" accept="image/jpeg,image/png"></p>
  <input type="submit" value="Зберегти">
</form>
<?php
page_end();
