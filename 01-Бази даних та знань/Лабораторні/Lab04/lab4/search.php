<?php
// search.php — пошук у поданні з фільтром; параметризований (підготовлений) запит.
include_once 'db.php';
include_once 'lib.php';

page_start('Пошук документів');
$q = isset($_GET['q']) ? (string)$_GET['q'] : '';
?>
<form method="get" action="search.php">
  ПІБ особи або номер бланка (від 2 символів):
  <input type="text" name="q" value="<?= h($q) ?>" required minlength="2" maxlength="50"
         pattern=".*[^\s].*" title="Введіть хоча б 2 символи, не лише пробіли">
  <input type="submit" value="Знайти">
</form>
<?php
if (isset($_GET['q'])) {
    $errors = [];
    // літери (у т.ч. кирилиця), цифри, пробіл, дефіс, апостроф, крапка
    $q = field_text($_GET, 'q', 'Пошук', 50, "/^[\p{L}\p{N} .'’-]{2,50}$/u", $errors);
    if ($errors) {
        show_errors($errors);           // запит до БД не формуємо
    } else {
        $stmt = mysqli_prepare($dbc,
            'SELECT form_number, doc_kind, drawn_dt, person, article, review_status
             FROM v_document_public
             WHERE person LIKE ? OR form_number LIKE ?
             ORDER BY drawn_dt DESC');
        $like = '%' . $q . '%';
        mysqli_stmt_bind_param($stmt, 'ss', $like, $like);
        mysqli_stmt_execute($stmt);
        $res = mysqli_stmt_get_result($stmt);
        echo '<p>Знайдено: ' . mysqli_num_rows($res) . '</p>';
        if (mysqli_num_rows($res) > 0) {
            echo '<table><tr><th>Бланк</th><th>Вид</th><th>Дата</th><th>Особа</th><th>Стаття</th><th>Статус</th></tr>';
            while ($row = mysqli_fetch_assoc($res)) {
                echo '<tr><td>' . h($row['form_number']) . '</td><td>' . h($row['doc_kind']) . '</td><td>' . h($row['drawn_dt'])
                   . '</td><td>' . h($row['person']) . '</td><td>' . h($row['article']) . '</td><td>' . h($row['review_status']) . '</td></tr>';
            }
            echo '</table>';
        }
        mysqli_stmt_close($stmt);
    }
}
page_end();
