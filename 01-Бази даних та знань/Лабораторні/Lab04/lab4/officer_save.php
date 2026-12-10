<?php
// officer_save.php — серверна перевірка і збереження (INSERT або UPDATE) патрульного з фото.
include_once 'db.php';
include_once 'lib.php';
include_once 'ranks.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') { header('Location: officers.php'); exit; }

$errors = [];
$pid = isset($_POST['pid']) ? field_id($_POST, 'pid', $errors) : null; 
$badge = field_text($_POST, 'badge_number', 'Номер жетона', 7, '/^[A-Z]{2}-\d{4}$/', $errors);
$name  = field_text($_POST, 'full_name', 'ПІБ', 100, "/^[А-ЩЬЮЯҐЄІЇа-щьюяґєії'’\- ]{5,100}$/u", $errors);
$rank  = field_text($_POST, 'rank_name', 'Звання', 40, null, $errors);
if ($rank !== null && !in_array($rank, $RANKS, true)) { $errors[] = 'Невідоме звання.'; }
$birth = field_date($_POST, 'birth_date', 'Дата народження', '1960-01-01', date('Y-m-d', strtotime('-18 years')), $errors);
$phone = field_text($_POST, 'phone', 'Телефон', 13, '/^\+380\d{9}$/', $errors, false);  // може бути NULL
$unit  = field_id($_POST, 'unit_id', $errors);

// підрозділ має існувати (значення зі списку могли підмінити)
if ($unit !== null) {
    $st = mysqli_prepare($dbc, 'SELECT COUNT(*) FROM unit WHERE unit_id = ?');
    mysqli_stmt_bind_param($st, 'i', $unit);
    mysqli_stmt_execute($st);
    mysqli_stmt_bind_result($st, $cnt);
    mysqli_stmt_fetch($st);
    mysqli_stmt_close($st);
    if ($cnt == 0) { $errors[] = 'Такого підрозділу немає.'; }
}

// фото: необов'язкове; перевіряємо помилку завантаження, розмір і справжній тип зображення
$photo = null;
if (isset($_FILES['photo']) && $_FILES['photo']['error'] !== UPLOAD_ERR_NO_FILE) {
    $f = $_FILES['photo'];
    if ($f['error'] !== UPLOAD_ERR_OK || !is_uploaded_file($f['tmp_name'])) {
        $errors[] = 'Файл фото не завантажився.';
    } elseif ($f['size'] > 2 * 1024 * 1024) {
        $errors[] = 'Фото більше 2 МБ.';
    } else {
        $info = @getimagesize($f['tmp_name']);           // читає вміст файлу, а не розширення
        $ext = [IMAGETYPE_JPEG => 'jpg', IMAGETYPE_PNG => 'png'];
        if (!$info || !isset($ext[$info[2]])) {
            $errors[] = 'Фото має бути JPG або PNG.';
        } else {
            $photo = bin2hex(random_bytes(8)) . '.' . $ext[$info[2]];   // власне випадкове ім'я файлу
        }
    }
}

page_start('Збереження патрульного');
if ($errors) {
    show_errors($errors);
    echo '<p><a href="officers.php">До переліку</a></p>';
    page_end();
    exit;
}

if ($photo !== null) { move_uploaded_file($_FILES['photo']['tmp_name'], __DIR__ . '/images/' . $photo); }

try {
    if ($pid === null) {
        $st = mysqli_prepare($dbc, 'INSERT INTO patrol_officer (badge_number, full_name, rank_name, birth_date, phone, photo_file, unit_id)
                                    VALUES (?, ?, ?, ?, ?, ?, ?)');
        mysqli_stmt_bind_param($st, 'ssssssi', $badge, $name, $rank, $birth, $phone, $photo, $unit);
    } else {
        // старе фото, щоб видалити файл після заміни
        $old = null;
        if ($photo !== null) {
            $s2 = mysqli_prepare($dbc, 'SELECT photo_file FROM patrol_officer WHERE officer_id = ?');
            mysqli_stmt_bind_param($s2, 'i', $pid);
            mysqli_stmt_execute($s2);
            mysqli_stmt_bind_result($s2, $old);
            mysqli_stmt_fetch($s2);
            mysqli_stmt_close($s2);
        }
        // первинний ключ не змінюємо; COALESCE залишає старе фото, якщо нове не надіслали
        $st = mysqli_prepare($dbc, 'UPDATE patrol_officer
                                    SET badge_number = ?, full_name = ?, rank_name = ?, birth_date = ?, phone = ?,
                                        photo_file = COALESCE(?, photo_file), unit_id = ?
                                    WHERE officer_id = ? LIMIT 1');
        mysqli_stmt_bind_param($st, 'ssssssii', $badge, $name, $rank, $birth, $phone, $photo, $unit, $pid);
    }
    mysqli_stmt_execute($st);
    $n = mysqli_stmt_affected_rows($st);
    mysqli_stmt_close($st);
    if ($pid !== null && $photo !== null && $old && is_file(__DIR__ . '/images/' . basename($old))) {
        unlink(__DIR__ . '/images/' . basename($old));
    }
    echo '<p class="ok">Збережено. Змінено рядків: ' . $n . '.</p>';
} catch (mysqli_sql_exception $e) {
    if ($photo !== null) { @unlink(__DIR__ . '/images/' . $photo); }
    echo '<p class="err">' . ($e->getCode() == 1062 ? 'Патрульний з таким номером жетона вже є.' : 'Помилка збереження.') . '</p>';
}
echo '<p><a href="officers.php">До переліку</a></p>';
page_end();
