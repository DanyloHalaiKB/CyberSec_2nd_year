<?php
// doc_save.php — серверна перевірка і збереження документа (INSERT або UPDATE за номером бланка).
include_once 'db.php';
include_once 'lib.php';
include_once 'doc_types.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') { header('Location: documents.php'); exit; }

$errors = [];
$fn     = isset($_POST['fn']) ? field_text($_POST, 'fn', 'Номер бланка', 16, '/^(ААД|ПН)-\d{6}$/u', $errors) : null;
$number = $fn ?? field_text($_POST, 'form_number', 'Номер бланка', 10, '/^(ААД|ПН)-\d{6}$/u', $errors);
$kind   = field_choice($_POST, 'doc_kind', 'Вид документа', $DOC_KINDS, $errors);
$status = field_choice($_POST, 'review_status', 'Статус розгляду', $STATUSES, $errors);
$part   = field_id($_POST, 'participant_id', $errors);
$off    = field_id($_POST, 'officer_id', $errors);
$art    = field_id($_POST, 'article_id', $errors);

// дата з поля datetime-local: формат 2026-09-20T10:05
$raw = isset($_POST['drawn_dt']) ? trim((string)$_POST['drawn_dt']) : '';
$dtObj = DateTime::createFromFormat('Y-m-d\TH:i', $raw);
if (!$dtObj || $dtObj->format('Y-m-d\TH:i') !== $raw || $raw < '2020-01-01T00:00' || $dtObj > new DateTime()) {
    $errors[] = 'Поле «Дата і час складання»: некоректне значення.';
    $drawn = null;
} else {
    $drawn = $dtObj->format('Y-m-d H:i:00');
}

// ідентифікатори зі списків могли підмінити: перевіряємо, що такі записи існують
if ($part !== null && !db_one($dbc, 'SELECT 1 AS x FROM participant WHERE participant_id = ?', 'i', $part)) { $errors[] = 'Такого учасника немає.'; }
if ($off  !== null && !db_one($dbc, 'SELECT 1 AS x FROM patrol_officer WHERE officer_id = ?', 'i', $off))   { $errors[] = 'Такого патрульного немає.'; }
if ($art  !== null && !db_one($dbc, 'SELECT 1 AS x FROM article WHERE article_id = ?', 'i', $art))          { $errors[] = 'Такої статті немає.'; }

page_start('Збереження документа');
if ($errors) {
    show_errors($errors);
} else {
    try {
        if ($fn === null) {
            $n = db_exec($dbc, 'INSERT INTO legal_document (doc_kind, form_number, participant_id, officer_id, article_id, drawn_dt, review_status)
                                VALUES (?, ?, ?, ?, ?, ?, ?)', 'ssiiiss', $kind, $number, $part, $off, $art, $drawn, $status);
            echo '<p class="ok">Документ додано. Змінено рядків: ' . $n . '.</p>';
        } else {
            $n = db_exec($dbc, 'UPDATE legal_document SET doc_kind = ?, participant_id = ?, officer_id = ?, article_id = ?, drawn_dt = ?, review_status = ?
                                WHERE form_number = ? AND is_actual > 0 LIMIT 1', 'siiisss', $kind, $part, $off, $art, $drawn, $status, $fn);
            echo '<p class="ok">Збережено. Змінено рядків: ' . $n . '.</p>';
            // тригер trg_document_status_step мовчки залишає старий статус при стрибку більше ніж на 1 крок
            $now = db_one($dbc, 'SELECT review_status FROM legal_document WHERE form_number = ?', 's', $fn);
            if ($now && $now['review_status'] !== $status) {
                echo '<p class="err">Статус не змінено: його можна переводити лише на один крок (зараз «' . h($now['review_status']) . '»).</p>';
            }
        }
    } catch (mysqli_sql_exception $e) {
        echo '<p class="err">' . ($e->getCode() == 1062 ? 'Документ з таким номером бланка вже є.' : 'Помилка збереження.') . '</p>';
    }
}
echo '<p><a href="documents.php">До документів</a></p>';
page_end();
