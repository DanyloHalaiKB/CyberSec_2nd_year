<?php
declare(strict_types=1);

/**
 * App - спільні сервіси застосунку: конфігурація, макет сторінки (шапка/підвал),
 * flash-повідомлення, перенаправлення, екранування виводу, словники статусів.
 */
final class App
{
    private static ?array $config = null;

    /** Статуси рейсу: код у БД => [підпис українською, CSS-клас] */
    public const STATUS = [
        'SCHEDULED' => ['За розкладом', 'st-sched'],
        'CHECKIN'   => ['Реєстрація',   'st-checkin'],
        'BOARDING'  => ['Посадка',      'st-boarding'],
        'DEPARTED'  => ['Вилетів',      'st-done'],
        'EXPECTED'  => ['Очікується',   'st-sched'],
        'LANDED'    => ['Прибув',       'st-done'],
        'DELAYED'   => ['Затримується', 'st-delayed'],
        'CANCELLED' => ['Скасовано',    'st-cancelled'],
    ];
    /** Які статуси допустимі для якого напряму (те саме перевіряє тригер у БД) */
    public const STATUS_BY_DIR = [
        'DEP' => ['SCHEDULED', 'CHECKIN', 'BOARDING', 'DEPARTED', 'DELAYED', 'CANCELLED'],
        'ARR' => ['SCHEDULED', 'EXPECTED', 'LANDED', 'DELAYED', 'CANCELLED'],
    ];
    public const DAYS = [1 => 'Пн', 2 => 'Вт', 3 => 'Ср', 4 => 'Чт', 5 => 'Пт', 6 => 'Сб', 7 => 'Нд'];

    public static function config(): array
    {
        return self::$config ??= require __DIR__ . '/../config.php';
    }

    /** Екранування для HTML - захист від XSS. Увесь вивід даних іде через цю функцію. */
    public static function h(mixed $v): string
    {
        return htmlspecialchars((string)$v, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
    }

    public static function redirect(string $url): never
    {
        header('Location: ' . $url);
        exit;
    }

    public static function flash(string $type, string $text): void
    {
        $_SESSION['flash'][] = [$type, $text];
    }

    public static function statusBadge(string $status): string
    {
        [$label, $cls] = self::STATUS[$status] ?? [$status, ''];
        return '<span class="badge ' . $cls . '">' . self::h($label) . '</span>';
    }

    /** Дата, на яку показувати табло за замовчуванням: сьогодні або найближча дата з даними. */
    public static function defaultDate(PDO $db): string
    {
        $d = $db->query('SELECT flight_date FROM v_board
                          ORDER BY ABS(DATEDIFF(flight_date, CURDATE())), flight_date LIMIT 1')->fetchColumn();
        return $d ?: date('Y-m-d');
    }

    /** Перевіряє рядок дати формату YYYY-MM-DD; повертає його або $default. */
    public static function dateParam(?string $v, string $default): string
    {
        $d = DateTime::createFromFormat('Y-m-d', (string)$v);
        return ($d && $d->format('Y-m-d') === $v) ? $v : $default;
    }

    public static function fmtTime(?string $dt): string
    {
        return $dt ? date('H:i', strtotime($dt)) : '';
    }

    // ---------------- Макет ----------------

    /** Піктограми меню (inline SVG, без зовнішніх файлів: це дозволяє політика CSP). */
    private static function icon(string $name): string
    {
        $paths = [
            'board'    => '<rect x="3" y="4" width="18" height="14" rx="2"/><path d="M7 9h4M7 13h6M15 9h2M15 13h2"/>',
            'info'     => '<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/>',
            'dispatch' => '<path d="M3 12l18-8-6 16-3-7-9-1z"/>',
            'gates'    => '<path d="M4 20V8l8-4 8 4v12M9 20v-6h6v6"/>',
            'checkin'  => '<rect x="4" y="3" width="16" height="18" rx="2"/><path d="M8 8h8M8 12h8M8 16h5"/>',
            'reports'  => '<path d="M4 20V10M10 20V4M16 20v-7M22 20H2"/>',
            'schedule' => '<rect x="3" y="5" width="18" height="16" rx="2"/><path d="M3 10h18M8 3v4M16 3v4"/>',
            'admin'    => '<ellipse cx="12" cy="6" rx="8" ry="3"/><path d="M4 6v6c0 1.7 3.6 3 8 3s8-1.3 8-3V6M4 12v6c0 1.7 3.6 3 8 3s8-1.3 8-3v-6"/>',
            'audit'    => '<path d="M8 3h8l4 4v14H4V3h4zM8 12h8M8 16h8"/>',
            'login'    => '<path d="M15 4h4v16h-4M10 8l-4 4 4 4M6 12h10"/>',
            'logout'   => '<path d="M9 4H5v16h4M14 8l4 4-4 4M18 12H8"/>',
            'menu'     => '<path d="M4 6h16M4 12h16M4 18h16"/>',
            'chevron'  => '<path d="M15 6l-6 6 6 6"/>',
        ];
        return '<svg class="ico" viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" '
             . 'stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">'
             . ($paths[$name] ?? '') . '</svg>';
    }

    public static function header(string $title): void
    {
        $cfg  = self::config()['app'];
        $user = Auth::user();
        $role = Auth::role();
        $cur  = basename($_SERVER['SCRIPT_NAME'] ?? '');

        // Пункти меню: [файл, підпис, піктограма, ролі, яким видно]
        $menu = [
            ['index.php',    'Табло',      'board',    ['guest', 'dispatcher', 'admin']],
            ['info.php',     'Довідка',    'info',     ['guest', 'dispatcher', 'admin']],
            ['dispatch.php', 'Диспетчер',  'dispatch', ['dispatcher', 'admin']],
            ['gates.php',    'Гейти',      'gates',    ['dispatcher', 'admin']],
            ['checkin.php',  'Реєстрація', 'checkin',  ['dispatcher', 'admin']],
            ['reports.php',  'Звіти',      'reports',  ['dispatcher', 'admin']],
            ['schedule.php', 'Розклад',    'schedule', ['admin']],
            ['admin.php',    'Довідники',  'admin',    ['admin']],
            ['audit.php',    'Журнал',     'audit',    ['admin']],
        ];

        // Стан бічної панелі (згорнута/розгорнута) зберігає app.js у cookie «sb»; PHP читає його,
        // щоб панель не «блимала» при завантаженні сторінки (вбудовані скрипти CSP забороняє).
        $collapsed = (($_COOKIE['sb'] ?? '') === '1') ? ' sb-collapsed' : '';

        echo '<!DOCTYPE html><html lang="uk"><head><meta charset="utf-8">';
        echo '<meta name="viewport" content="width=device-width, initial-scale=1">';
        echo '<title>' . self::h($title . ' · ' . $cfg['title']) . '</title>';
        echo '<link rel="icon" href="data:,"><link rel="stylesheet" href="assets/style.css"><script src="assets/app.js" defer></script>';
        echo '</head><body class="' . trim($collapsed) . '"><div class="shell">';

        // ---- бічна панель
        echo '<aside class="sidebar" id="sidebar" aria-label="Головне меню"><div class="sb-inner">';
        echo '<div class="sb-head"><a class="brand" href="index.php" title="Табло">'
           . '<span class="logo">✈</span><span class="sb-text"> ' . self::h($cfg['airport_code'])
           . '<small>довідкова система аеропорту</small></span></a>'
           . '<button type="button" class="sb-toggle js-sb-toggle" title="Згорнути / розгорнути меню" '
           . 'aria-label="Згорнути або розгорнути меню">' . self::icon('chevron') . '</button></div>';

        echo '<nav class="sb-nav">';
        foreach ($menu as [$file, $label, $ico, $roles]) {
            if (in_array($role, $roles, true)) {
                $active = $cur === $file ? ' class="active" aria-current="page"' : '';
                echo '<a href="' . $file . '"' . $active . ' title="' . self::h($label) . '">'
                   . self::icon($ico) . '<span class="sb-text">' . $label . '</span></a>';
            }
        }
        echo '</nav>';

        echo '<div class="sb-user">';
        if ($user) {
            $roleName = $user['role'] === 'admin' ? 'адміністратор' : 'диспетчер';
            // у ПІБ може бути приписка «(адміністратор)»: роль показуємо окремим рядком
            $name     = trim((string)preg_replace('/\s*\(.*\)\s*$/u', '', (string)$user['full_name']));
            $initial  = mb_strtoupper(mb_substr($name, 0, 1));
            echo '<div class="sb-who" title="' . self::h($name . ', ' . $roleName) . '">'
               . '<span class="avatar">' . self::h($initial) . '</span>'
               . '<span class="sb-text"><b>' . self::h($name) . '</b><em>' . $roleName . '</em></span></div>';
            echo '<form method="post" action="logout.php">' . Auth::csrfField()
               . '<button class="sb-btn" title="Вийти">' . self::icon('logout')
               . '<span class="sb-text">Вийти</span></button></form>';
        } else {
            echo '<a class="sb-btn" href="login.php" title="Вхід для персоналу">' . self::icon('login')
               . '<span class="sb-text">Вхід для персоналу</span></a>';
        }
        echo '</div></div></aside>';
        echo '<div class="sb-backdrop js-sb-close"></div>';

        // ---- вміст
        echo '<div class="content">';
        echo '<div class="mobilebar"><button type="button" class="sb-toggle js-sb-open" aria-label="Відкрити меню">'
           . self::icon('menu') . '</button><a class="brand" href="index.php"><span class="logo">✈</span> '
           . self::h($cfg['airport_code']) . '</a></div>';
        echo '<main class="wrap">';
        echo '<h1>' . self::h($title) . '</h1>';

        foreach ($_SESSION['flash'] ?? [] as [$type, $text]) {
            echo '<div class="alert alert-' . self::h($type) . '">' . self::h($text) . '</div>';
        }
        unset($_SESSION['flash']);
    }

    public static function footer(): void
    {
        echo '</main><footer class="wrap foot">Курсова робота з дисципліни «Бази даних та знань» · '
           . 'НУЛП, КБ-205 · ' . date('Y') . '</footer></div></div></body></html>';
    }
}
