<?php
declare(strict_types=1);
/**
 * Довідники (лише адміністратор): перегляд, пошук, фільтрація, сортування,
 * додавання, редагування та видалення записів будь-якої таблиці з inc/tables.php.
 */
require __DIR__ . '/inc/bootstrap.php';
Auth::requireRole('admin');

$defs  = require __DIR__ . '/inc/tables.php';
$t     = (string)($_GET['t'] ?? 'airline');
if (!isset($defs[$t])) {
    $t = 'airline';
}
$crud  = new CrudTable(Database::app(), $t, $defs[$t]);
$h     = [App::class, 'h'];
$self  = 'admin.php?t=' . $t;
$errors = [];
$form   = null;

// ------------------------------------------------------------ обробка POST
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';
    $id     = (int)($_POST['id'] ?? 0);
    try {
        if ($action === 'delete' && $id > 0) {
            if ($t === 'app_user') {
                throw new RuntimeException('Користувачів не видаляють, а вимикають (поле «Активний») - так зберігається історія в журналі.');
            }
            $crud->delete($id);
            App::flash('success', 'Запис видалено.');
            App::redirect($self);
        }
        if ($action === 'save') {
            [$data, $errors] = $crud->validate($_POST, $id === 0);
            if ($t === 'app_user' && $id === Auth::userId() && empty($data['is_active'])) {
                $errors['is_active'] = 'Не можна вимкнути власний обліковий запис.';
            }
            if (!$errors) {
                if ($id === 0) {
                    $crud->insert($data);
                    App::flash('success', 'Запис додано.');
                } else {
                    $crud->update($id, $data);
                    App::flash('success', 'Зміни збережено.');
                }
                App::redirect($self);
            }
            $form = ['id' => $id, 'values' => $_POST];
        }
    } catch (PDOException $e) {
        App::flash('error', Database::humanError($e));
        if ($action === 'save') {
            $form = ['id' => $id, 'values' => $_POST];
        } else {
            App::redirect($self);
        }
    } catch (RuntimeException $e) {
        App::flash('error', $e->getMessage());
        App::redirect($self);
    }
}

// ------------------------------------------------------------ форма редагування / додавання
if ($form === null && isset($_GET['edit'])) {
    $row = $crud->find((int)$_GET['edit']);
    if ($row) {
        $form = ['id' => (int)$_GET['edit'], 'values' => $row];
    }
}
if ($form === null && isset($_GET['new'])) {
    $form = ['id' => 0, 'values' => ['is_active' => 1]];
}

App::header('Довідники: ' . $crud->title());

echo '<div class="tabs">';
foreach ($defs as $key => $d) {
    echo '<a class="' . ($key === $t ? 'active' : '') . '" href="admin.php?t=' . $key . '">' . $h($d['title']) . '</a>';
}
echo '</div>';

if ($form !== null) {
    $isNew = $form['id'] === 0;
    echo '<section class="card"><h2>' . ($isNew ? 'Новий запис' : 'Редагування запису #' . $form['id']) . '</h2>';
    echo '<form method="post" action="' . $h($self) . '" class="grid-form">' . Auth::csrfField();
    echo '<input type="hidden" name="action" value="save"><input type="hidden" name="id" value="' . $form['id'] . '">';
    foreach ($crud->fields() as $col => $f) {
        $val = $form['values'][$col] ?? '';
        $err = $errors[$col] ?? '';
        echo '<label><span>' . $h($f['label']) . (!empty($f['required']) ? ' *' : '') . '</span>';
        switch ($f['type']) {
            case 'enum':
            case 'fk':
                $opts = $f['type'] === 'enum' ? $f['options'] : $crud->lookup($col);
                echo '<select name="' . $col . '"><option value="">-</option>';
                foreach ($opts as $k => $label) {
                    $sel = (string)$k === (string)$val ? ' selected' : '';
                    echo '<option value="' . $h($k) . '"' . $sel . '>' . $h($label) . '</option>';
                }
                echo '</select>';
                break;
            case 'bool':
                echo '<input type="checkbox" name="' . $col . '" value="1"' . ($val ? ' checked' : '') . '>';
                break;
            case 'password':
                echo '<input type="password" name="' . $col . '" autocomplete="new-password" placeholder="'
                   . ($isNew ? '' : 'залиште порожнім, щоб не змінювати') . '">';
                break;
            default:
                $type = ['date' => 'date', 'time' => 'time', 'int' => 'number', 'decimal' => 'number'][$f['type']] ?? 'text';
                $step = $f['type'] === 'decimal' ? ' step="0.01"' : '';
                if ($f['type'] === 'time') {
                    $val = substr((string)$val, 0, 5);
                }
                echo '<input type="' . $type . '"' . $step . ' name="' . $col . '" value="' . $h($val) . '">';
        }
        if ($err) {
            echo '<small class="field-error">' . $h($err) . '</small>';
        } elseif (isset($f['hint'])) {
            echo '<small>' . $h($f['hint']) . '</small>';
        }
        echo '</label>';
    }
    echo '<div class="form-actions"><button class="btn">Зберегти</button> <a href="' . $h($self) . '">Скасувати</a></div>';
    echo '</form></section>';
}

// ------------------------------------------------------------ список
$q       = trim((string)($_GET['q'] ?? ''));
$filters = array_map('strval', (array)($_GET['f'] ?? []));
$sort    = (string)($_GET['sort'] ?? $defs[$t]['sort']);
$dir     = (string)($_GET['dir'] ?? 'asc');
$page    = max(1, (int)($_GET['page'] ?? 1));
$size    = App::config()['app']['page_size'];
$res     = $crud->list($q, $filters, $sort, $dir, $page, $size);

echo '<form method="get" class="toolbar"><input type="hidden" name="t" value="' . $t . '">';
echo '<input type="search" name="q" value="' . $h($q) . '" placeholder="Пошук: ' . $h(implode(', ', array_map(
        fn($c) => $defs[$t]['fields'][$c]['label'], $defs[$t]['search']))) . '">';
foreach ($crud->fields() as $col => $f) {
    if (in_array($f['type'], ['enum', 'fk', 'bool'], true) && $col !== 'passenger_id' && $col !== 'instance_id') {
        $opts = match ($f['type']) { 'enum' => $f['options'], 'fk' => $crud->lookup($col), 'bool' => ['1' => 'так', '0' => 'ні'] };
        echo '<select name="f[' . $col . ']"><option value="">' . $h($f['label']) . ': усі</option>';
        foreach ($opts as $k => $label) {
            $sel = (string)$k === ($filters[$col] ?? '') ? ' selected' : '';
            echo '<option value="' . $h($k) . '"' . $sel . '>' . $h($label) . '</option>';
        }
        echo '</select>';
    }
}
echo '<button class="btn">Знайти</button> <a class="btn secondary" href="' . $h($self) . '&new=1">+ Додати</a></form>';

$base = $_GET;
unset($base['page']);
echo '<p class="muted">Знайдено записів: ' . $res['total'] . '</p>';
echo '<div class="table-wrap"><table class="data"><thead><tr>';
foreach (array_merge([$crud->pk() => ['label' => 'ID']], $crud->fields()) as $col => $f) {
    if (($f['type'] ?? '') === 'password') {
        continue;
    }
    $nextDir = ($sort === $col && strtolower($dir) === 'asc') ? 'desc' : 'asc';
    $arrow   = $sort === $col ? (strtolower($dir) === 'asc' ? ' ▲' : ' ▼') : '';
    $link    = 'admin.php?' . http_build_query(array_merge($base, ['sort' => $col, 'dir' => $nextDir]));
    echo '<th><a href="' . $h($link) . '">' . $h($f['label']) . $arrow . '</a></th>';
}
echo '<th></th></tr></thead><tbody>';
foreach ($res['rows'] as $r) {
    $id = (int)$r[$crud->pk()];
    echo '<tr><td>' . $id . '</td>';
    foreach ($crud->fields() as $col => $f) {
        if ($f['type'] !== 'password') {
            echo '<td>' . $h($crud->display($col, $r[$col])) . '</td>';
        }
    }
    echo '<td class="actions"><a href="' . $h($self) . '&edit=' . $id . '">Змінити</a>';
    if ($t !== 'app_user') {
        echo '<form method="post" action="' . $h($self) . '" class="inline confirm" data-confirm="Видалити запис #' . $id . '?">'
           . Auth::csrfField() . '<input type="hidden" name="action" value="delete"><input type="hidden" name="id" value="' . $id . '">'
           . '<button class="btn-link danger">Видалити</button></form>';
    }
    echo '</td></tr>';
}
echo '</tbody></table></div>';

$pages = (int)ceil($res['total'] / $size);
if ($pages > 1) {
    echo '<nav class="pager">';
    for ($p = 1; $p <= $pages; $p++) {
        if ($p === 1 || $p === $pages || abs($p - $page) <= 2) {
            $link = 'admin.php?' . http_build_query(array_merge($base, ['page' => $p]));
            echo $p === $page ? '<b>' . $p . '</b>' : '<a href="' . $h($link) . '">' . $p . '</a>';
        } elseif (abs($p - $page) === 3) {
            echo '<span>…</span>';
        }
    }
    echo '</nav>';
}
App::footer();
