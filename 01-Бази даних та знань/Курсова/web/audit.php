<?php
declare(strict_types=1);
/** Журнал аудиту (лише адміністратор, лише читання): входи, невдалі спроби, зміни даних. */
require __DIR__ . '/inc/bootstrap.php';
Auth::requireRole('admin');

$db     = Database::app();
$h      = [App::class, 'h'];
$action = (string)($_GET['action'] ?? '');
$user   = (string)($_GET['user'] ?? '');

$sql  = 'SELECT l.*, u.login FROM audit_log l LEFT JOIN app_user u ON u.user_id = l.user_id WHERE 1 = 1';
$args = [];
if ($action !== '') {
    $sql   .= ' AND l.action = ?';
    $args[] = $action;
}
if ($user !== '') {
    $sql   .= ' AND u.login = ?';
    $args[] = $user;
}
$st = $db->prepare($sql . ' ORDER BY l.log_id DESC LIMIT 200');
$st->execute($args);
$rows = $st->fetchAll();

$actions = $db->query('SELECT DISTINCT action FROM audit_log ORDER BY action')->fetchAll(PDO::FETCH_COLUMN);
$logins  = $db->query('SELECT login FROM app_user ORDER BY login')->fetchAll(PDO::FETCH_COLUMN);
$fails   = (int)$db->query("SELECT COUNT(*) FROM audit_log WHERE action = 'LOGIN_FAIL' AND created_at > NOW() - INTERVAL 1 DAY")->fetchColumn();

App::header('Журнал аудиту');
if ($fails > 0) {
    echo '<div class="alert alert-warning">Невдалих спроб входу за останню добу: ' . $fails . '.</div>';
}
echo '<form method="get" class="toolbar"><select name="action"><option value="">Усі дії</option>';
foreach ($actions as $a) {
    echo '<option' . ($a === $action ? ' selected' : '') . '>' . $h($a) . '</option>';
}
echo '</select><select name="user"><option value="">Усі користувачі</option>';
foreach ($logins as $l) {
    echo '<option' . ($l === $user ? ' selected' : '') . '>' . $h($l) . '</option>';
}
echo '</select><button class="btn">Фільтрувати</button></form>';
echo '<p class="muted">Показано останні 200 записів. Застосунок має право лише додавати записи в журнал, '
   . 'змінити чи видалити їх через сайт неможливо (див. привілеї облікового запису airport_app).</p>';
echo '<div class="table-wrap"><table class="data"><thead><tr><th>#</th><th>Час</th><th>Користувач</th><th>Дія</th>'
   . '<th>Таблиця</th><th>Запис</th><th>Подробиці</th></tr></thead><tbody>';
foreach ($rows as $r) {
    $cls = $r['action'] === 'LOGIN_FAIL' ? ' class="row-bad"' : '';
    echo '<tr' . $cls . '><td>' . (int)$r['log_id'] . '</td><td>' . $h(date('d.m.Y H:i:s', strtotime($r['created_at']))) . '</td>'
       . '<td>' . $h($r['login'] ?? '-') . '</td><td>' . $h($r['action']) . '</td><td>' . $h($r['table_name'] ?? '') . '</td>'
       . '<td>' . $h($r['record_id'] ?? '') . '</td><td class="details">' . $h($r['details'] ?? '') . '</td></tr>';
}
echo '</tbody></table></div>';
App::footer();
