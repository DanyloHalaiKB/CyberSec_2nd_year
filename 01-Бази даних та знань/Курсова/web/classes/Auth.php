<?php
declare(strict_types=1);

/**
 * Auth - автентифікація, авторизація за ролями, захист сесії та форм.
 *
 * Ролі: гість (без входу), dispatcher (диспетчер), admin (адміністратор).
 * Заходи безпеки:
 *  - паролі зберігаються лише як bcrypt-хеш (password_hash / password_verify);
 *  - після входу ідентифікатор сесії оновлюється (захист від фіксації сесії);
 *  - вихід після 30 хв бездіяльності;
 *  - блокування входу після 5 невдалих спроб за 15 хв (захист від підбору пароля);
 *  - CSRF-токен у кожній POST-формі;
 *  - усі входи та невдалі спроби пишуться в журнал аудиту.
 */
final class Auth
{
    private static ?array $user = null;
    private static bool $loaded = false;

    public static function startSession(): void
    {
        session_set_cookie_params([
            'httponly' => true,     // cookie недоступна JavaScript (захист від крадіжки через XSS)
            'samesite' => 'Strict', // cookie не надсилається з чужих сайтів (додатковий захист від CSRF)
            'secure'   => !empty($_SERVER['HTTPS']),
        ]);
        session_name('AIRPORTSID');
        session_start();

        $idle = App::config()['app']['session_idle_min'] * 60;
        if (isset($_SESSION['uid'], $_SESSION['last_seen']) && time() - $_SESSION['last_seen'] > $idle) {
            self::logout();
            App::flash('warning', 'Сесію завершено через бездіяльність. Увійдіть знову.');
        }
        $_SESSION['last_seen'] = time();
    }

    /** Поточний користувач (перечитується з БД: вимкнений обліковий запис одразу втрачає доступ). */
    public static function user(): ?array
    {
        if (!self::$loaded) {
            self::$loaded = true;
            if (!empty($_SESSION['uid'])) {
                $st = Database::app()->prepare(
                    'SELECT user_id, login, full_name, role, is_active FROM app_user WHERE user_id = ?');
                $st->execute([(int)$_SESSION['uid']]);
                $row = $st->fetch();
                self::$user = ($row && $row['is_active']) ? $row : null;
                if (!self::$user) {
                    unset($_SESSION['uid']);
                }
            }
        }
        return self::$user;
    }

    public static function userId(): ?int
    {
        return isset($_SESSION['uid']) ? (int)$_SESSION['uid'] : null;
    }

    public static function role(): string
    {
        return self::user()['role'] ?? 'guest';
    }

    public static function hasRole(string ...$roles): bool
    {
        return in_array(self::role(), $roles, true);
    }

    /** Доступ до сторінки лише для перелічених ролей; інакше - на сторінку входу або 403. */
    public static function requireRole(string ...$roles): void
    {
        if (self::user() === null) {
            App::flash('warning', 'Ця сторінка доступна лише персоналу. Увійдіть у систему.');
            App::redirect('login.php?next=' . urlencode($_SERVER['REQUEST_URI'] ?? ''));
        }
        if (!self::hasRole(...$roles)) {
            http_response_code(403);
            App::header('Доступ заборонено');
            echo '<div class="alert alert-error">Недостатньо прав для цієї сторінки.</div>';
            App::footer();
            exit;
        }
    }

    /**
     * Спроба входу. Повертає null при успіху або текст помилки.
     */
    public static function login(string $login, string $password): ?string
    {
        $db  = Database::app();
        $cfg = App::config()['app'];
        $ip  = $_SERVER['REMOTE_ADDR'] ?? 'cli';

        // 1) логін має відповідати формату з CHECK у таблиці app_user
        if (!preg_match('/^[a-z0-9_.]{3,30}$/', $login)) {
            self::audit('LOGIN_FAIL', 'app_user', null, 'login=? ip=' . $ip);
            return 'Невірний логін або пароль.';
        }

        // 2) захист від підбору: скільки невдалих спроб для цього логіна за 15 хв
        $st = $db->prepare("SELECT COUNT(*) FROM audit_log
                             WHERE action = 'LOGIN_FAIL' AND details LIKE ?
                               AND created_at > NOW() - INTERVAL 15 MINUTE");
        $st->execute(['login=' . $login . ' %']);
        if ((int)$st->fetchColumn() >= $cfg['login_max_fails']) {
            return 'Забагато невдалих спроб. Вхід для цього логіна заблоковано на 15 хвилин.';
        }

        // 3) перевірка пароля
        $st = $db->prepare('SELECT user_id, password_hash, is_active FROM app_user WHERE login = ?');
        $st->execute([$login]);
        $row = $st->fetch();
        // якщо користувача немає, однаково викликаємо password_verify,
        // щоб час відповіді не видавав, чи існує такий логін
        $hash = $row['password_hash'] ?? '$2y$10$9qK.XCpbAtUkXmoORVEYvuuTT4iWWc1S7/kNgybMjyiExGSNFpWgu';
        $ok   = password_verify($password, $hash) && $row && $row['is_active'];

        if (!$ok) {
            self::audit('LOGIN_FAIL', 'app_user', $row['user_id'] ?? null, 'login=' . $login . ' ip=' . $ip);
            return 'Невірний логін або пароль.';
        }

        session_regenerate_id(true);           // захист від фіксації сесії
        $_SESSION['uid'] = (int)$row['user_id'];
        $_SESSION['last_seen'] = time();
        self::$loaded = false;
        $db->prepare('SET @app_user_id = ?')->execute([$_SESSION['uid']]);
        self::audit('LOGIN_OK', 'app_user', (int)$row['user_id'], 'login=' . $login . ' ip=' . $ip);
        return null;
    }

    public static function logout(): void
    {
        $_SESSION = [];
        session_regenerate_id(true);
        self::$user = null;
        self::$loaded = true;
    }

    // ---------------- CSRF ----------------

    public static function csrfToken(): string
    {
        return $_SESSION['csrf'] ??= bin2hex(random_bytes(32));
    }

    public static function csrfField(): string
    {
        return '<input type="hidden" name="csrf" value="' . self::csrfToken() . '">';
    }

    /** Для POST-запитів перевіряє, що форму надіслано з нашого сайту. */
    public static function checkCsrf(): void
    {
        if ($_SERVER['REQUEST_METHOD'] === 'POST'
            && !hash_equals(self::csrfToken(), (string)($_POST['csrf'] ?? ''))) {
            http_response_code(400);
            exit('Недійсний CSRF-токен. Оновіть сторінку й повторіть дію.');
        }
    }

    // ---------------- Аудит ----------------

    public static function audit(string $action, ?string $table, ?int $recordId, string $details): void
    {
        Database::app()
            ->prepare('INSERT INTO audit_log (user_id, action, table_name, record_id, details) VALUES (?, ?, ?, ?, ?)')
            ->execute([self::userId(), $action, $table, $recordId, mb_substr($details, 0, 500)]);
    }
}
