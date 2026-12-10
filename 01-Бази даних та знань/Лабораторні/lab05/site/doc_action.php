<?php
// doc_action.php — логічне видалення (зняти з актуальних), відновлення і остаточне видалення документа.
// Крок 1 — показати документ і попросити підтвердження; крок 2 — виконати дію з LIMIT 1.
include_once 'db.php';
include_once 'lib.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') { header('Location: documents.php'); exit; }

$errors = [];
$fn     = field_text($_POST, 'fn', 'Номер бланка', 16, '/^(ААД|ПН)-\d{6}$/u', $errors);
$action = field_choice($_POST, 'action', 'Дія', ['deactivate', 'restore', 'purge'], $errors);
page_start('Дія з документом');
if ($errors) { show_errors($errors); page_end(); exit; }

$need_actual = ($action === 'deactivate') ? 1 : 0;   // знімаємо лише актуальні (1 або 2), відновлюємо/видаляємо лише архівні (0)
$d = db_one($dbc, 'SELECT doc_kind, form_number, drawn_dt, review_status FROM legal_document WHERE form_number = ? AND (is_actual > 0) = ?',
            'si', $fn, $need_actual);
if (!$d) { show_errors(['Документ не знайдено.']); page_end(); exit; }

$titles = ['deactivate' => 'Зняти з актуальних (логічне видалення)', 'restore' => 'Відновити як актуальний', 'purge' => 'Видалити остаточно'];

if (!isset($_POST['confirm'])) {
    echo '<p>' . h($titles[$action]) . ': <b>' . h($d['doc_kind'] . ' ' . $d['form_number']) . '</b> від ' . h($d['drawn_dt'])
       . ', статус «' . h($d['review_status']) . '».</p>';
    echo '<form method="post" action="doc_action.php"><input type="hidden" name="fn" value="' . h($fn) . '">'
       . '<input type="hidden" name="action" value="' . h($action) . '"><input type="hidden" name="confirm" value="1">'
       . '<input type="submit" value="Так, виконати"></form>';
    echo '<p><a href="documents.php">Ні, повернутися</a></p>';
    page_end();
    exit;
}

try {
    if ($action === 'deactivate') {
        $n = db_exec($dbc, 'UPDATE legal_document SET is_actual = 0 WHERE form_number = ? AND is_actual > 0 LIMIT 1', 's', $fn);
        echo '<p class="ok">Документ знято з актуальних (рядків: ' . $n . '). Він у архіві і зник з подання.</p>';
    } elseif ($action === 'restore') {
        $n = db_exec($dbc, 'UPDATE legal_document SET is_actual = 1 WHERE form_number = ? AND is_actual = 0 LIMIT 1', 's', $fn);
        echo '<p class="ok">Документ відновлено (рядків: ' . $n . ').</p>';
    } else {
        // до документа прив'язані призначені стягнення; каскаду немає — такий документ не видаляємо
        $ref = db_one($dbc, 'SELECT COUNT(*) AS c FROM imposed_penalty ip JOIN legal_document d ON d.doc_id = ip.doc_id
                             WHERE d.form_number = ?', 's', $fn);
        if ($ref['c'] > 0) {
            show_errors(['Документ не можна видалити: за ним призначено стягнення (' . $ref['c'] . '). Він залишається в архіві.']);
        } else {
            $n = db_exec($dbc, 'DELETE FROM legal_document WHERE form_number = ? AND is_actual = 0 LIMIT 1', 's', $fn);
            echo '<p class="ok">Документ видалено остаточно (рядків: ' . $n . ').</p>';
        }
    }
} catch (mysqli_sql_exception $e) {
    // 1644 — помилка з тригера trg_document_no_delete_actual (актуальний документ видаляти не можна)
    echo '<p class="err">' . ($e->getCode() == 1644 ? 'Актуальний документ видаляти не можна: спершу зніміть його з актуальних.' : 'Помилка виконання.') . '</p>';
}
echo '<p><a href="documents.php">До документів</a></p>';
page_end();
