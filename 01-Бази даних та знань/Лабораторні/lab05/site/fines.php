<?php
// fines.php — завдання 1 і 2: звіт за період (процедура pr_report_fines)
// та суми штрафів патрульних і осіб (функції fn_fines_officer, fn_fines_person).
include_once 'db.php';
include_once 'lib.php';
include_once 'lab5_lib.php';

$errors = [];
$from = $to = null;
$run  = ($_SERVER['REQUEST_METHOD'] === 'POST');
if ($run) {
    $from = field_date($_POST, 'from', 'Початок періоду', '2000-01-01', '2100-12-31', $errors);
    $to   = field_date($_POST, 'to',   'Кінець періоду',  '2000-01-01', '2100-12-31', $errors);
}
page_start('Звіт про штрафи');
?>
<form method="post" action="fines.php">
  <p>Період складання документів:
     з <input type="date" name="from" required value="<?= h($_POST['from'] ?? '2026-09-20') ?>">
     по <input type="date" name="to" required value="<?= h($_POST['to'] ?? '2026-09-30') ?>">
     <input type="submit" value="Сформувати звіт"></p>
</form>
<?php
if ($run) {
    if ($errors) {
        show_errors($errors);
    } else {
        try {
            // процедура повертає таблицю по патрульних, а кількість документів — у OUT-параметрі
            [$rows, $docs] = call_proc($dbc, 'CALL pr_report_fines(?, ?, @out)', 'ss', $from, $to);
            echo '<h3>Звіт за період ' . h($from) . ' — ' . h($to) . '</h3>';
            echo '<p>Актуальних документів за період: <b>' . h($docs) . '</b></p>';
            echo '<table><tr><th>Жетон</th><th>Патрульний</th><th>Документів</th><th>Сума штрафів, грн</th><th>Частка, %</th></tr>';
            foreach ($rows as $r) {
                echo '<tr><td>' . h($r['badge']) . '</td><td>' . h($r['officer']) . '</td><td>' . h($r['docs']) . '</td><td>'
                   . h($r['fines_sum']) . '</td><td>' . h($r['share_pct']) . '</td></tr>';
            }
            echo '</table>';
        } catch (mysqli_sql_exception $e) {
            // SIGNAL SQLSTATE '45000' із процедури: текст помилки написаний нами, його можна показати
            show_errors([$e->getCode() == 1644 ? $e->getMessage() : 'Помилка виконання звіту.']);
        }
    }
}

// Завдання 2: функції, виклик у SELECT
echo '<h3>Сума штрафів патрульних (функція fn_fines_officer)</h3>';
$res = mysqli_query($dbc, 'SELECT officer_id, badge_number, full_name, fn_fines_officer(officer_id) AS fines,
                                  fn_privileged_count(officer_id) AS priv
                           FROM patrol_officer ORDER BY fines DESC, officer_id');
echo '<table><tr><th>Жетон</th><th>Патрульний</th><th>Сума штрафів, грн</th><th>Привілейованих документів</th></tr>';
while ($r = mysqli_fetch_assoc($res)) {
    echo '<tr><td>' . h($r['badge_number']) . '</td><td>' . h($r['full_name']) . '</td><td>' . h($r['fines']) . '</td><td>' . h($r['priv']) . '</td></tr>';
}
echo '</table>';

echo '<h3>Сума штрафів осіб-порушників (функція fn_fines_person)</h3>';
$res = mysqli_query($dbc, 'SELECT person_id, full_name, fn_fines_person(person_id) AS fines
                           FROM person ORDER BY fines DESC, person_id');
echo '<table><tr><th>Особа</th><th>Сума штрафів, грн</th></tr>';
while ($r = mysqli_fetch_assoc($res)) {
    echo '<tr><td>' . h($r['full_name']) . '</td><td>' . h($r['fines']) . '</td></tr>';
}
echo '</table>';
page_end();
