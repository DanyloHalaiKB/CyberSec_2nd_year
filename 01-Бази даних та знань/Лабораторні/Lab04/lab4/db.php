<?php
// db.php — з'єднання з БД (окремий файл, підключається через include_once).
// Працюємо під обмеженим користувачем lab4_app, а НЕ під root.
$db_host = 'localhost';
$db_user = 'lab4_app';
$db_pass = 'qwerty';
$db_name = 'patrol_police_lab3';

mysqli_report(MYSQLI_REPORT_ERROR | MYSQLI_REPORT_STRICT); // помилки БД -> винятки
try {
    $dbc = mysqli_connect($db_host, $db_user, $db_pass, $db_name);
    mysqli_set_charset($dbc, 'utf8mb4');                    // кодування з'єднання = кодування БД
} catch (mysqli_sql_exception $e) {
    http_response_code(500);
    exit('Немає з\'єднання з базою даних.');                 // деталі помилки користувачу не показуємо
}
