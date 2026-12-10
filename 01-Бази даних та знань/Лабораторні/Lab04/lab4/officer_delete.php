<?php
// officer_delete.php — крок 1: показати запис і спитати підтвердження; крок 2: перевірити посилання і видалити LIMIT 1.
include_once 'db.php';
include_once 'lib.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') { header('Location: officers.php'); exit; }

$errors = [];
$pid = field_id($_POST, 'pid', $errors);
page_start('Видалення патрульного');
if ($errors) { show_errors($errors); page_end(); exit; }

$st = mysqli_prepare($dbc, 'SELECT badge_number, full_name, rank_name, photo_file FROM patrol_officer WHERE officer_id = ?');
mysqli_stmt_bind_param($st, 'i', $pid);
mysqli_stmt_execute($st);
$o = mysqli_fetch_assoc(mysqli_stmt_get_result($st));
mysqli_stmt_close($st);
if (!$o) { show_errors(['Запис не знайдено.']); page_end(); exit; }

if (!isset($_POST['confirm'])) {
    // крок 1: показуємо, що саме буде видалено (захист від неуважності)
    echo '<p>Буде видалено патрульного: <b>' . h($o['full_name']) . '</b>, ' . h($o['rank_name']) . ', жетон ' . h($o['badge_number']) . '.</p>';
    echo '<form method="post" action="officer_delete.php"><input type="hidden" name="pid" value="' . (int)$pid . '">'
       . '<input type="hidden" name="confirm" value="1"><input type="submit" value="Так, видалити"></form>';
    echo '<p><a href="officers.php">Ні, повернутися</a></p>';
    page_end();
    exit;
}

// крок 2: аналіз посилань (каскадного видалення немає — не видаляємо, якщо запис використовується)
$refs = [
    'складені документи' => 'SELECT COUNT(*) FROM legal_document WHERE officer_id = ?',
    'участь у нарядах'   => 'SELECT COUNT(*) FROM shift_crew WHERE officer_id = ?',
    'командир підрозділу'=> 'SELECT COUNT(*) FROM unit WHERE commander_id = ?',
];
$used = [];
foreach ($refs as $label => $sql) {
    $s = mysqli_prepare($dbc, $sql);
    mysqli_stmt_bind_param($s, 'i', $pid);
    mysqli_stmt_execute($s);
    mysqli_stmt_bind_result($s, $c);
    mysqli_stmt_fetch($s);
    mysqli_stmt_close($s);
    if ($c > 0) { $used[] = "{$label}: {$c}"; }
}
if ($used) {
    show_errors(['Патрульного не можна видалити, на нього посилаються інші дані (' . implode('; ', $used) . ').']);
} else {
    $s = mysqli_prepare($dbc, 'DELETE FROM patrol_officer WHERE officer_id = ? LIMIT 1');
    mysqli_stmt_bind_param($s, 'i', $pid);
    mysqli_stmt_execute($s);
    $n = mysqli_stmt_affected_rows($s);
    mysqli_stmt_close($s);
    if ($n === 1 && $o['photo_file'] && is_file(__DIR__ . '/images/' . basename($o['photo_file']))) {
        unlink(__DIR__ . '/images/' . basename($o['photo_file']));
    }
    echo '<p class="ok">Видалено рядків: ' . $n . '.</p>';
}
echo '<p><a href="officers.php">До переліку</a></p>';
page_end();
