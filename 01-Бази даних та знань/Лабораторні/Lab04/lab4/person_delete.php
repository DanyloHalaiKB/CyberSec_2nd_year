<?php
// person_delete.php — підтвердження, перевірка посилань (участь у подіях), DELETE ... LIMIT 1.
include_once 'db.php';
include_once 'lib.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') { header('Location: persons.php'); exit; }

$errors = [];
$pid = field_id($_POST, 'pid', $errors);
page_start('Видалення особи');
if ($errors) { show_errors($errors); page_end(); exit; }

$p = db_one($dbc, 'SELECT full_name, birth_date, doc_type, doc_series, doc_number FROM person WHERE person_id = ?', 'i', $pid);
if (!$p) { show_errors(['Запис не знайдено.']); page_end(); exit; }

if (!isset($_POST['confirm'])) {
    echo '<p>Буде видалено особу: <b>' . h($p['full_name']) . '</b>, ' . h($p['birth_date']) . ', '
       . h($p['doc_type'] . ' ' . ($p['doc_series'] ?? '') . ' ' . $p['doc_number']) . '.</p>';
    echo '<form method="post" action="person_delete.php"><input type="hidden" name="pid" value="' . (int)$pid . '">'
       . '<input type="hidden" name="confirm" value="1"><input type="submit" value="Так, видалити"></form>';
    echo '<p><a href="persons.php">Ні, повернутися</a></p>';
    page_end();
    exit;
}

// особа — батьківський запис для participant; каскаду немає, тому спершу рахуємо посилання
$ref = db_one($dbc, 'SELECT COUNT(*) AS c FROM participant WHERE person_id = ?', 'i', $pid);
if ($ref['c'] > 0) {
    show_errors(['Особу не можна видалити: вона є учасником подій (' . $ref['c'] . ').']);
} else {
    $n = db_exec($dbc, 'DELETE FROM person WHERE person_id = ? LIMIT 1', 'i', $pid);
    echo '<p class="ok">Видалено рядків: ' . $n . '.</p>';
}
echo '<p><a href="persons.php">До переліку</a></p>';
page_end();
