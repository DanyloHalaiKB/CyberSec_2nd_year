<?php
// doc_form.php — форма нового документа або редагування актуального (ключ — номер бланка у прихованому полі fn).
include_once 'db.php';
include_once 'lib.php';
include_once 'doc_types.php';

$errors = [];
$d = ['doc_kind' => '', 'form_number' => '', 'participant_id' => 0, 'officer_id' => 0, 'article_id' => 0, 'drawn_dt' => '', 'review_status' => 'складено'];
$fn = null;
if ($_SERVER['REQUEST_METHOD'] === 'POST' && isset($_POST['fn'])) {
    $fn = field_text($_POST, 'fn', 'Номер бланка', 16, '/^(ААД|ПН)-\d{6}$/u', $errors);
    if ($fn !== null) {
        $found = db_one($dbc, 'SELECT doc_kind, form_number, participant_id, officer_id, article_id, drawn_dt, review_status
                               FROM legal_document WHERE form_number = ? AND is_actual = 1', 's', $fn);
        if ($found) { $d = $found; } else { $errors[] = 'Актуальний документ не знайдено.'; }
    }
}

page_start(isset($_POST['fn']) ? 'Редагування документа' : 'Новий документ');
if ($errors) { show_errors($errors); page_end(); exit; }

// списки для вибору: користувач бачить назви, а сервер отримує ідентифікатор і перевіряє його
$parts = mysqli_query($dbc, "SELECT pa.participant_id, p.full_name, pa.participant_role, i.event_dt, i.place
                             FROM participant pa JOIN person p ON p.person_id = pa.person_id
                             JOIN incident i ON i.incident_id = pa.incident_id ORDER BY i.event_dt, p.full_name");
$offs  = mysqli_query($dbc, 'SELECT officer_id, full_name, badge_number FROM patrol_officer ORDER BY full_name');
$arts  = mysqli_query($dbc, "SELECT article_id, CONCAT(code, ' ст. ', article_number, IF(part = '—', '', CONCAT(' ч. ', part)), ' — ', article_title) AS t
                             FROM article ORDER BY article_id");
$dt = $d['drawn_dt'] ? substr(str_replace(' ', 'T', $d['drawn_dt']), 0, 16) : '';

function opts($res, $key, $label, $cur) {
    while ($r = mysqli_fetch_assoc($res)) {
        echo '<option value="' . (int)$r[$key] . '"' . ((int)$r[$key] === (int)$cur ? ' selected' : '') . '>' . h($label($r)) . '</option>';
    }
}
?>
<form method="post" action="doc_save.php">
  <?php if ($fn): ?>
    <input type="hidden" name="fn" value="<?= h($fn) ?>">
    <p>Номер бланка: <b><?= h($fn) ?></b> (не змінюється)</p>
  <?php else: ?>
    <p>Номер бланка (ААД-000000 або ПН-000000):<br>
       <input name="form_number" required maxlength="10" pattern="(ААД|ПН)-[0-9]{6}" title="Наприклад ААД-000110"></p>
  <?php endif; ?>
  <p>Вид документа:<br><select name="doc_kind" required><option value="">— оберіть —</option>
     <?php foreach ($DOC_KINDS as $k): ?><option value="<?= h($k) ?>" <?= $k === $d['doc_kind'] ? 'selected' : '' ?>><?= h($k) ?></option><?php endforeach; ?>
  </select></p>
  <p>Учасник події:<br><select name="participant_id" required><option value="">— оберіть —</option>
     <?php opts($parts, 'participant_id', fn($r) => $r['full_name'] . ' — ' . $r['participant_role'] . ' (' . $r['event_dt'] . ', ' . $r['place'] . ')', $d['participant_id']); ?>
  </select></p>
  <p>Склав (патрульний):<br><select name="officer_id" required><option value="">— оберіть —</option>
     <?php opts($offs, 'officer_id', fn($r) => $r['full_name'] . ' (' . $r['badge_number'] . ')', $d['officer_id']); ?>
  </select></p>
  <p>Стаття:<br><select name="article_id" required><option value="">— оберіть —</option>
     <?php opts($arts, 'article_id', fn($r) => $r['t'], $d['article_id']); ?>
  </select></p>
  <p>Дата і час складання:<br>
     <input type="datetime-local" name="drawn_dt" value="<?= h($dt) ?>" required min="2020-01-01T00:00" max="<?= date('Y-m-d\TH:i') ?>"></p>
  <p>Статус розгляду (змінюється лише на один крок уперед):<br><select name="review_status" required>
     <?php foreach ($STATUSES as $s): ?><option value="<?= h($s) ?>" <?= $s === $d['review_status'] ? 'selected' : '' ?>><?= h($s) ?></option><?php endforeach; ?>
  </select></p>
  <input type="submit" value="Зберегти">
</form>
<?php
page_end();
