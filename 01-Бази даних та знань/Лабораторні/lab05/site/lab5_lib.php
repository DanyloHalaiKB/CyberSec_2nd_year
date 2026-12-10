<?php
// lab5_lib.php — виклик збережених процедур (Лаб. 5).
// CALL виконується підготовленим запитом (як і решта запитів сайту), а вихідний
// параметр OUT повертається окремим SELECT @змінна у тому самому з'єднанні.

// Викликає процедуру з вхідними параметрами $params і одним OUT-параметром
// (його користувацька змінна @out_param). Повертає [рядки результату, значення OUT].
// Якщо процедура сама повертає набір рядків (звіт), вони потрапляють у перший елемент.
function call_proc($dbc, $call_sql, $types, ...$params) {
    $st = mysqli_prepare($dbc, $call_sql);
    if ($types !== '') { mysqli_stmt_bind_param($st, $types, ...$params); }
    mysqli_stmt_execute($st);
    $rows = [];
    $rs = mysqli_stmt_get_result($st);          // результат SELECT усередині процедури (якщо він є)
    if ($rs) { while ($r = mysqli_fetch_assoc($rs)) { $rows[] = $r; } }
    while (mysqli_stmt_more_results($st)) {     // обов'язково вичитуємо службовий результат CALL
        mysqli_stmt_next_result($st);
    }
    mysqli_stmt_close($st);
    $out = mysqli_fetch_row(mysqli_query($dbc, 'SELECT @out'))[0];
    return [$rows, $out];
}

// Розмір стягнення: додатне число з двома знаками після коми (або порожньо для «без розміру»)
function field_money($src, $key, $label, &$errors) {
    $v = isset($src[$key]) ? trim(str_replace(',', '.', (string)$src[$key])) : '';
    if ($v === '') { return null; }
    if (!preg_match('/^\d{1,8}(\.\d{1,2})?$/', $v)) { $errors[] = "Поле «{$label}»: введіть число, наприклад 425 або 425.50."; return null; }
    return $v;
}
