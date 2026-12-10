<?php
// person_save.php — серверна перевірка і збереження особи (INSERT або UPDATE).
include_once 'db.php';
include_once 'lib.php';
include_once 'doc_types.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') { header('Location: persons.php'); exit; }

$errors = [];
$pid     = isset($_POST['pid']) ? field_id($_POST, 'pid', $errors) : null;
$name    = field_text($_POST, 'full_name', 'ПІБ', 100, "/^[А-ЩЬЮЯҐЄІЇа-щьюяґєії'’\- ]{5,100}$/u", $errors);
$birth   = field_date($_POST, 'birth_date', 'Дата народження', '1920-01-01', date('Y-m-d'), $errors);
$address = field_text($_POST, 'address', 'Адреса', 150, null, $errors, false);
$type    = field_choice($_POST, 'doc_type', 'Тип документа', $DOC_TYPES, $errors);
$series  = field_text($_POST, 'doc_series', 'Серія', 2, '/^[А-ЩЬЮЯҐЄІЇ]{2}$/u', $errors, false);
$number  = field_text($_POST, 'doc_number', 'Номер документа', 9, '/^\d{6}$|^\d{9}$/', $errors);
$license = field_text($_POST, 'driver_license', 'Посвідчення водія', 9, '/^[А-ЩЬЮЯҐЄІЇ]{3}\d{6}$/u', $errors, false);

// правила, що залежать від типу документа (у HTML їх не виразити, тому лише на сервері)
if ($type === 'ID-картка') {
    if ($series !== null) { $errors[] = 'Для ID-картки серія не заповнюється.'; }
    if ($number !== null && strlen($number) !== 9) { $errors[] = 'Номер ID-картки — 9 цифр.'; }
} elseif ($type !== null) {
    if ($series === null) { $errors[] = 'Для паспорта потрібна серія з 2 літер.'; }
    if ($number !== null && strlen($number) !== 6) { $errors[] = 'Номер паспорта — 6 цифр.'; }
}

// UNIQUE (тип, серія, номер) не спрацьовує, коли серія NULL (NULL не дорівнює NULL),
// тому дубль документа перевіряємо самі; <=> — порівняння, де NULL <=> NULL істинне
if (!$errors) {
    $dup = db_one($dbc, 'SELECT COUNT(*) AS c FROM person
                         WHERE doc_type = ? AND doc_number = ? AND doc_series <=> ? AND person_id <> ?',
                  'sssi', $type, $number, $series, $pid ?? 0);
    if ($dup['c'] > 0) { $errors[] = 'Особа з таким документом уже є.'; }
}

page_start('Збереження особи');
if ($errors) {
    show_errors($errors);
} else {
    try {
        if ($pid === null) {
            $n = db_exec($dbc, 'INSERT INTO person (full_name, birth_date, address, doc_type, doc_series, doc_number, driver_license)
                                VALUES (?, ?, ?, ?, ?, ?, ?)', 'sssssss', $name, $birth, $address, $type, $series, $number, $license);
        } else {
            $n = db_exec($dbc, 'UPDATE person SET full_name = ?, birth_date = ?, address = ?, doc_type = ?, doc_series = ?,
                                       doc_number = ?, driver_license = ?
                                WHERE person_id = ? LIMIT 1', 'sssssssi', $name, $birth, $address, $type, $series, $number, $license, $pid);
        }
        echo '<p class="ok">Збережено. Змінено рядків: ' . $n . '.</p>';
    } catch (mysqli_sql_exception $e) {
        echo '<p class="err">' . ($e->getCode() == 1062 ? 'Особа з таким документом уже є.' : 'Помилка збереження.') . '</p>';
    }
}
echo '<p><a href="persons.php">До переліку</a></p>';
page_end();
