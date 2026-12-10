<?php
declare(strict_types=1);

/**
 * Підключається на початку кожної сторінки:
 * завантажує класи, налаштовує часовий пояс, обробку помилок,
 * заголовки безпеки, запускає сесію та перевіряє CSRF-токен POST-запитів.
 */

spl_autoload_register(static function (string $class): void {
    $file = __DIR__ . '/../classes/' . basename($class) . '.php';
    if (is_file($file)) {
        require $file;
    }
});

date_default_timezone_set(App::config()['app']['timezone']);

// Користувач не бачить технічних подробиць помилок (шляхів, SQL) - лише загальне повідомлення
ini_set('display_errors', '0');
set_exception_handler(static function (Throwable $e): void {
    error_log((string)$e);
    http_response_code(500);
    echo '<!DOCTYPE html><meta charset="utf-8"><title>Помилка</title>'
       . '<p style="font-family:sans-serif">Внутрішня помилка сервера. Подробиці записано в журнал помилок PHP.</p>';
});

// Заголовки безпеки
header('X-Content-Type-Options: nosniff');                 // браузер не «вгадує» тип файлу
header('X-Frame-Options: DENY');                           // сторінку не можна вбудувати у фрейм (clickjacking)
header('Referrer-Policy: same-origin');
header("Content-Security-Policy: default-src 'self'; style-src 'self'; script-src 'self'; img-src 'self' data:");

Auth::startSession();
Auth::checkCsrf();
