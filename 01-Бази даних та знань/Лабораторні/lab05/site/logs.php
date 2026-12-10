<?php
// logs.php — завдання 5: журнал операцій і журнал збоїв (відкатів), що ведуть процедури.
include_once 'db.php';
include_once 'lib.php';

page_start('Журнали');
$res = mysqli_query($dbc, 'SELECT journal_id, op_code, description, db_user, created_at FROM operation_journal ORDER BY journal_id DESC LIMIT 30');
echo '<h3>Журнал успішних операцій (operation_journal)</h3>';
echo '<table><tr><th>№</th><th>Операція</th><th>Опис</th><th>Користувач БД</th><th>Час</th></tr>';
while ($r = mysqli_fetch_assoc($res)) {
    echo '<tr><td>' . h($r['journal_id']) . '</td><td>' . h($r['op_code']) . '</td><td>' . h($r['description']) . '</td><td>'
       . h($r['db_user']) . '</td><td>' . h($r['created_at']) . '</td></tr>';
}
echo '</table>';
$res = mysqli_query($dbc, 'SELECT log_id, op_code, sqlstate_code, message, db_user, created_at FROM error_log ORDER BY log_id DESC LIMIT 30');
echo '<h3>Журнал збоїв — відкочені операції (error_log)</h3>';
echo '<table><tr><th>№</th><th>Операція</th><th>SQLSTATE</th><th>Повідомлення</th><th>Користувач БД</th><th>Час</th></tr>';
while ($r = mysqli_fetch_assoc($res)) {
    echo '<tr><td>' . h($r['log_id']) . '</td><td>' . h($r['op_code']) . '</td><td>' . h($r['sqlstate_code']) . '</td><td>' . h($r['message'])
       . '</td><td>' . h($r['db_user']) . '</td><td>' . h($r['created_at']) . '</td></tr>';
}
echo '</table>';
page_end();
