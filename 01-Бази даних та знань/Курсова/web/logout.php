<?php
declare(strict_types=1);
/** Вихід (лише POST із CSRF-токеном, щоб чужа сторінка не могла «розлогінити» користувача). */
require __DIR__ . '/inc/bootstrap.php';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    if (Auth::user()) {
        Auth::audit('LOGOUT', 'app_user', Auth::userId(), 'вихід із системи');
    }
    Auth::logout();
    App::flash('success', 'Ви вийшли із системи.');
}
App::redirect('index.php');
