<?php
declare(strict_types=1);
/** Вхід для персоналу аеропорту. */
require __DIR__ . '/inc/bootstrap.php';

$h     = [App::class, 'h'];
$error = null;
$login = '';
// куди повернутися після входу: лише відносна адреса нашого сайту (захист від open redirect)
$next    = (string)($_GET['next'] ?? $_POST['next'] ?? '');
$allowed = ['dispatch.php', 'gates.php', 'checkin.php', 'reports.php', 'schedule.php', 'admin.php', 'audit.php'];
$path    = basename((string)parse_url($next, PHP_URL_PATH));
$query   = (string)parse_url($next, PHP_URL_QUERY);
$next    = in_array($path, $allowed, true) ? $path . ($query !== '' ? '?' . $query : '') : 'dispatch.php';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $login = strtolower(trim((string)($_POST['login'] ?? '')));
    $error = Auth::login($login, (string)($_POST['password'] ?? ''));
    if ($error === null) {
        $user = Auth::user();
        App::flash('success', 'Вітаємо, ' . $user['full_name'] . '!');
        App::redirect($next);
    }
}

App::header('Вхід для персоналу');
echo '<section class="card narrow">';
if ($error) {
    echo '<div class="alert alert-error">' . $h($error) . '</div>';
}
echo '<form method="post" class="grid-form one">' . Auth::csrfField()
   . '<input type="hidden" name="next" value="' . $h($next) . '">'
   . '<label><span>Логін</span><input name="login" value="' . $h($login) . '" autocomplete="username" required></label>'
   . '<label><span>Пароль</span><input type="password" name="password" autocomplete="current-password" required></label>'
   . '<div class="form-actions"><button class="btn">Увійти</button></div></form>'
   . '<p class="muted">Пасажирам вхід не потрібен: табло та довідка доступні всім.</p></section>';
App::footer();
