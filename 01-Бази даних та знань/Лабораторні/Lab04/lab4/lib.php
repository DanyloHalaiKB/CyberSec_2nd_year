<?php
// lib.php — спільні функції перевірки та виводу.

function h($s) {
    return htmlspecialchars((string)$s, ENT_QUOTES, 'UTF-8');
}

// Текстове поле: обрізаємо пробіли, перевіряємо, що не порожнє, довжину і шаблон.
// Повертає рядок або null; текст помилки додає в масив $errors.
function field_text($src, $key, $label, $max, $pattern, &$errors, $required = true) {
    $v = isset($src[$key]) ? trim((string)$src[$key]) : '';
    if ($v === '') {
        if ($required) { $errors[] = "Поле «{$label}» не заповнене."; }
        return null;
    }
    if (mb_strlen($v) > $max) { $errors[] = "Поле «{$label}»: більше {$max} символів."; return null; }
    if ($pattern !== null && !preg_match($pattern, $v)) { $errors[] = "Поле «{$label}» має неправильний формат."; return null; }
    return $v;
}

// Дата у форматі РРРР-ММ-ДД, що реально існує, в межах [min; max]
function field_date($src, $key, $label, $min, $max, &$errors) {
    $v = isset($src[$key]) ? trim((string)$src[$key]) : '';
    $d = DateTime::createFromFormat('Y-m-d', $v);
    if ($v === '' || !$d || $d->format('Y-m-d') !== $v || $v < $min || $v > $max) {
        $errors[] = "Поле «{$label}»: некоректна дата.";
        return null;
    }
    return $v;
}

// Ціле додатне число (ідентифікатор із прихованого поля або випадного списку)
function field_id($src, $key, &$errors) {
    $v = isset($src[$key]) ? trim((string)$src[$key]) : '';
    if (!ctype_digit($v) || (int)$v < 1) { $errors[] = 'Некоректний ідентифікатор запису.'; return null; }
    return (int)$v;
}

function show_errors($errors) {
    echo '<div class="err"><b>Запит не виконано:</b><ul>';
    foreach ($errors as $e) { echo '<li>' . h($e) . '</li>'; }
    echo '</ul></div>';
}

function page_start($title) {
    echo "<!DOCTYPE html>\n<html lang=\"uk\">\n<head>\n<meta charset=\"utf-8\">\n<title>" . h($title) . "</title>\n";
    echo "<link rel=\"stylesheet\" href=\"style.css\">\n</head>\n<body>\n";
    include 'menu.php';
    echo "<main>\n<h2>" . h($title) . "</h2>\n";
}

function page_end() {
    echo "\n</main>\n</body>\n</html>\n";
}

// Виконати параметризований запит і повернути перший рядок (асоціативний масив) або null.
// $types — типи параметрів для bind_param: s = рядок, i = ціле число.
function db_one($dbc, $sql, $types = '', ...$params) {
    $st = mysqli_prepare($dbc, $sql);
    if ($types !== '') { mysqli_stmt_bind_param($st, $types, ...$params); }
    mysqli_stmt_execute($st);
    $row = mysqli_fetch_assoc(mysqli_stmt_get_result($st));
    mysqli_stmt_close($st);
    return $row ?: null;
}

// Виконати параметризований INSERT/UPDATE/DELETE і повернути кількість змінених рядків.
function db_exec($dbc, $sql, $types, ...$params) {
    $st = mysqli_prepare($dbc, $sql);
    mysqli_stmt_bind_param($st, $types, ...$params);
    mysqli_stmt_execute($st);
    $n = mysqli_stmt_affected_rows($st);
    mysqli_stmt_close($st);
    return $n;
}

// Значення зі списку дозволених (select): перевірка на сервері, що його не підмінили.
function field_choice($src, $key, $label, $allowed, &$errors) {
    $v = isset($src[$key]) ? trim((string)$src[$key]) : '';
    if (!in_array($v, $allowed, true)) { $errors[] = "Поле «{$label}»: оберіть значення зі списку."; return null; }
    return $v;
}
