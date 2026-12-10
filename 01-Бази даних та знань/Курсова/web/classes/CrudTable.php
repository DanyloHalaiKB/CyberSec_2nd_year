<?php
declare(strict_types=1);

/**
 * CrudTable - універсальний модуль перегляду й редагування довідника
 * (Create / Read / Update / Delete), що працює за описом таблиці (метаданими).
 *
 * Опис таблиці (див. inc/tables.php) задає: назву, первинний ключ, поля з типами,
 * поля для пошуку, сортування за замовчуванням. З опису клас будує:
 *   - список із пошуком (LIKE), фільтрами за полями-списками, сортуванням і сторінками;
 *   - форму додавання / редагування з перевіркою значень;
 *   - видалення з підтвердженням.
 * Безпека: імена таблиць і стовпців беруться ЛИШЕ з опису (білий список),
 * а значення користувача передаються тільки через параметри підготовлених запитів.
 */
final class CrudTable
{
    private array $lookups = [];

    public function __construct(private PDO $db, private string $table, private array $def) {}

    public function title(): string { return $this->def['title']; }
    public function pk(): string    { return $this->def['pk']; }

    /** @return array<string, array> лише редаговані поля (без PK) */
    public function fields(): array { return $this->def['fields']; }

    // ---------------------------------------------------------------- READ

    /**
     * Список записів. $q - рядок пошуку, $filters - [поле => значення],
     * $sort/$dir - сортування, $page - номер сторінки.
     * @return array{rows: list<array>, total: int}
     */
    public function list(string $q, array $filters, string $sort, string $dir, int $page, int $size): array
    {
        $where = [];
        $args  = [];

        if ($q !== '' && !empty($this->def['search'])) {
            $or = [];
            foreach ($this->def['search'] as $col) {
                $or[]   = "`$col` LIKE ?";
                $args[] = '%' . $q . '%';
            }
            $where[] = '(' . implode(' OR ', $or) . ')';
        }
        foreach ($filters as $col => $val) {
            if ($val !== '' && isset($this->def['fields'][$col])
                && in_array($this->def['fields'][$col]['type'], ['enum', 'fk', 'bool'], true)) {
                $where[] = "`$col` = ?";
                $args[]  = $val;
            }
        }
        $sql   = " FROM `{$this->table}`" . ($where ? ' WHERE ' . implode(' AND ', $where) : '');
        $count = $this->db->prepare('SELECT COUNT(*)' . $sql);
        $count->execute($args);

        // сортування: лише за відомим полем (білий список), напрям лише ASC/DESC
        $sortable = array_merge([$this->def['pk']], array_keys($this->def['fields']));
        if (!in_array($sort, $sortable, true)) {
            $sort = $this->def['sort'];
        }
        $dir = strtoupper($dir) === 'DESC' ? 'DESC' : 'ASC';

        $cols = array_filter(array_keys($this->def['fields']),
                             fn($c) => ($this->def['fields'][$c]['type'] ?? '') !== 'password');
        $st = $this->db->prepare(
            'SELECT `' . $this->def['pk'] . '`, `' . implode('`, `', $cols) . '`' . $sql
            . " ORDER BY `$sort` $dir LIMIT ? OFFSET ?");
        $st->execute([...$args, $size, ($page - 1) * $size]);

        return ['rows' => $st->fetchAll(), 'total' => (int)$count->fetchColumn()];
    }

    public function find(int $id): ?array
    {
        $st = $this->db->prepare("SELECT * FROM `{$this->table}` WHERE `{$this->def['pk']}` = ?");
        $st->execute([$id]);
        return $st->fetch() ?: null;
    }

    /** Варіанти для поля-зовнішнього ключа: [id => підпис] */
    public function lookup(string $col): array
    {
        if (!isset($this->lookups[$col])) {
            $this->lookups[$col] = [];
            foreach ($this->db->query($this->def['fields'][$col]['sql']) as $r) {
                $this->lookups[$col][$r['id']] = $r['label'];
            }
        }
        return $this->lookups[$col];
    }

    /** Значення поля для показу в таблиці (підписи для FK, «так/ні» для bool тощо) */
    public function display(string $col, mixed $val): string
    {
        $f = $this->def['fields'][$col];
        if ($val === null) {
            return '-';
        }
        return match ($f['type']) {
            'fk'    => $this->lookup($col)[$val] ?? (string)$val,
            'bool'  => $val ? 'так' : 'ні',
            'enum'  => $f['options'][$val] ?? (string)$val,
            default => (string)$val,
        };
    }

    // ---------------------------------------------------------------- CREATE / UPDATE

    /**
     * Перевіряє дані форми. Повертає [дані для запису, помилки].
     * @return array{0: array<string, mixed>, 1: array<string, string>}
     */
    public function validate(array $in, bool $isNew): array
    {
        $data = [];
        $err  = [];
        foreach ($this->def['fields'] as $col => $f) {
            if (!empty($f['readonly'])) {
                continue;
            }
            $raw = $in[$col] ?? null;
            $v   = is_string($raw) ? trim($raw) : $raw;

            if ($f['type'] === 'bool') {
                $data[$col] = !empty($v) ? 1 : 0;
                continue;
            }
            if ($f['type'] === 'password') {
                if ($v === '' || $v === null) {
                    if ($isNew) {
                        $err[$col] = 'Задайте пароль.';
                    }
                    continue;                   // при редагуванні порожнє = не змінювати
                }
                if (mb_strlen($v) < 8 || !preg_match('/\d/', $v) || !preg_match('/\p{L}/u', $v)) {
                    $err[$col] = 'Пароль: щонайменше 8 символів, літери й цифри.';
                    continue;
                }
                $data[$col] = password_hash($v, PASSWORD_BCRYPT);
                continue;
            }
            if ($v === '' || $v === null) {
                if (!empty($f['required'])) {
                    $err[$col] = 'Обов\'язкове поле.';
                } else {
                    $data[$col] = null;
                }
                continue;
            }
            if (!empty($f['upper'])) {
                $v = mb_strtoupper($v);
            }
            $ok = match ($f['type']) {
                'int'     => filter_var($v, FILTER_VALIDATE_INT) !== false,
                'decimal' => is_numeric($v),
                'date'    => (bool)DateTime::createFromFormat('Y-m-d', $v),
                'time'    => (bool)preg_match('/^\d{2}:\d{2}(:\d{2})?$/', $v),
                'enum'    => array_key_exists($v, $f['options']),
                'fk'      => array_key_exists((int)$v, $this->lookup($col)),
                default   => true,
            };
            if ($ok && isset($f['pattern']) && !preg_match('/^(?:' . $f['pattern'] . ')$/u', $v)) {
                $ok = false;
            }
            if ($ok && isset($f['max']) && mb_strlen((string)$v) > $f['max']) {
                $ok = false;
            }
            if (!$ok) {
                $err[$col] = $f['hint'] ?? 'Некоректне значення.';
                continue;
            }
            $data[$col] = $v;
        }
        return [$data, $err];
    }

    public function insert(array $data): int
    {
        $cols = array_keys($data);
        $st = $this->db->prepare(
            "INSERT INTO `{$this->table}` (`" . implode('`, `', $cols) . '`) VALUES ('
            . implode(', ', array_fill(0, count($cols), '?')) . ')');
        $st->execute(array_values($data));
        $id = (int)$this->db->lastInsertId();
        Auth::audit('INSERT', $this->table, $id, $this->summary($data));
        return $id;
    }

    public function update(int $id, array $data): void
    {
        $set = implode(', ', array_map(fn($c) => "`$c` = ?", array_keys($data)));
        $st = $this->db->prepare("UPDATE `{$this->table}` SET $set WHERE `{$this->def['pk']}` = ?");
        $st->execute([...array_values($data), $id]);
        Auth::audit('UPDATE', $this->table, $id, $this->summary($data));
    }

    // ---------------------------------------------------------------- DELETE

    public function delete(int $id): void
    {
        $st = $this->db->prepare("DELETE FROM `{$this->table}` WHERE `{$this->def['pk']}` = ?");
        $st->execute([$id]);
        Auth::audit('DELETE', $this->table, $id, 'видалено запис');
    }

    /** Короткий опис змін для журналу (без хешів паролів) */
    private function summary(array $data): string
    {
        $parts = [];
        foreach ($data as $c => $v) {
            $parts[] = $c . '=' . (($this->def['fields'][$c]['type'] ?? '') === 'password' ? '***' : (string)$v);
        }
        return implode('; ', $parts);
    }
}
