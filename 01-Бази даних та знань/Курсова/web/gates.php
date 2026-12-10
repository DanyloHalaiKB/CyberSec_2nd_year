<?php
declare(strict_types=1);
/**
 * Автоматизація: призначення гейтів на добу (клас GateAssigner).
 * Крок 1 - попередній перегляд плану (БД не змінюється).
 * Крок 2 - «Застосувати»: усі зміни записуються однією транзакцією.
 */
require __DIR__ . '/inc/bootstrap.php';
Auth::requireRole('dispatcher', 'admin');

$db   = Database::app();
$h    = [App::class, 'h'];
$date = App::dateParam($_GET['date'] ?? $_POST['date'] ?? null, App::defaultDate($db));
$mode = (($_GET['mode'] ?? $_POST['mode'] ?? '') === GateAssigner::MODE_UNASSIGNED)
      ? GateAssigner::MODE_UNASSIGNED : GateAssigner::MODE_ALL;

$assigner = new GateAssigner($db);
$plan     = $assigner->plan($date, $mode);

if ($_SERVER['REQUEST_METHOD'] === 'POST' && ($_POST['action'] ?? '') === 'apply') {
    try {
        $n = $assigner->apply($plan);
        Auth::audit('GATE_AUTO', 'flight_instance', null, "дата=$date; режим=$mode; змінено=$n");
        App::flash('success', "Гейти призначено. Змінено рейсів: $n.");
    } catch (PDOException $e) {
        App::flash('error', Database::humanError($e));
    }
    App::redirect('gates.php?date=' . $date . '&mode=' . $mode);
}

$conf = $db->prepare('SELECT COUNT(*) FROM v_gate_conflicts WHERE flight_date = ?');
$conf->execute([$date]);
$conflicts = (int)$conf->fetchColumn();

App::header('Автоматичне призначення гейтів');
echo '<form method="get" class="toolbar"><input type="date" name="date" value="' . $h($date) . '">'
   . '<select name="mode"><option value="all"' . ($mode === 'all' ? ' selected' : '') . '>Усі рейси, що ще не почались (виправляє конфлікти)</option>'
   . '<option value="unassigned"' . ($mode === 'unassigned' ? ' selected' : '') . '>Лише рейси без гейта</option></select>'
   . '<button class="btn">Розрахувати план</button></form>';

echo '<div class="stats"><div><b>' . count($plan['rows']) . '</b><span>рейсів до розподілу</span></div>'
   . '<div><b>' . $plan['assigned'] . '</b><span>отримають гейт</span></div>'
   . '<div><b>' . $plan['changed'] . '</b><span>призначень і перенесень</span></div>'
   . '<div class="' . ($plan['failed'] ? 'bad' : '') . '"><b>' . $plan['failed'] . '</b><span>без гейта</span></div>'
   . '<div class="' . ($conflicts ? 'bad' : '') . '"><b>' . $conflicts . '</b><span>конфліктів зараз</span></div></div>';

echo '<p class="muted">Правило зайнятості гейту: виліт - від -50 до +10 хв від очікуваного часу; '
   . 'приліт - від -15 до +40 хв. Рейси зі статусом «Посадка», «Вилетів», «Прибув» не переносяться. '
   . 'Обирається поточний гейт (якщо вільний), інакше найменший придатний за категорією ПС.</p>';

echo '<div class="table-wrap"><table class="data"><thead><tr><th>Рейс</th><th>Напрям</th><th>Займає гейт</th>'
   . '<th>Категорія ПС</th><th>Було</th><th>Буде</th><th>Коментар</th></tr></thead><tbody>';
foreach ($plan['rows'] as $r) {
    $changed = $r['new_gate'] !== null && $r['new_gate'] !== $r['old_gate'];
    echo '<tr class="' . ($r['new_gate'] === null ? 'row-bad' : ($changed ? 'row-changed' : '')) . '">'
       . '<td><b>' . $h($r['flight_number']) . '</b></td><td>' . ($r['direction'] === 'DEP' ? 'виліт' : 'приліт') . '</td>'
       . '<td>' . App::fmtTime($r['occ_start']) . '-' . App::fmtTime($r['occ_end']) . '</td>'
       . '<td>' . $h($r['size'] ?? '?') . '</td><td>' . $h($r['old_gate'] ?? '-') . '</td>'
       . '<td><b>' . $h($r['new_gate'] ?? '-') . '</b></td><td>'
       . $h($r['reason'] ?: (!$changed ? 'без змін' : ($r['old_gate'] === null ? 'призначено' : 'перенесено'))) . '</td></tr>';
}
if (!$plan['rows']) {
    echo '<tr><td colspan="7" class="empty">Немає рейсів для розподілу на цю дату.</td></tr>';
}
echo '</tbody></table></div>';

if ($plan['changed'] > 0) {
    echo '<form method="post">' . Auth::csrfField() . '<input type="hidden" name="action" value="apply">'
       . '<input type="hidden" name="date" value="' . $h($date) . '"><input type="hidden" name="mode" value="' . $mode . '">'
       . '<button class="btn">Застосувати план (' . $plan['changed'] . ' змін)</button></form>';
}
App::footer();
