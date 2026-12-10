<?php
declare(strict_types=1);

/**
 * Database - фабрика підключень PDO до MySQL.
 *
 * Два підключення з різними правами (принцип мінімальних привілеїв):
 *  - guest(): обліковий запис airport_guest, лише SELECT публічних даних;
 *  - app():   обліковий запис airport_app, робота персоналу з даними.
 * Кожне підключення створюється один раз за запит (шаблон «одинак» / Singleton).
 */
final class Database
{
    /** @var array<string, PDO> вже відкриті підключення */
    private static array $pool = [];

    public static function guest(): PDO
    {
        return self::$pool['guest'] ??= self::connect('guest');
    }

    public static function app(): PDO
    {
        if (!isset(self::$pool['app'])) {
            $pdo = self::connect('app');
            // Передаємо в MySQL, хто працює: тригер аудиту trg_instance_au
            // запише цей ідентифікатор у журнал при зміні рейсу.
            $uid = Auth::userId();
            $pdo->prepare('SET @app_user_id = ?')->execute([$uid]);
            self::$pool['app'] = $pdo;
        }
        return self::$pool['app'];
    }

    private static function connect(string $account): PDO
    {
        $cfg = App::config()['db'];
        $dsn = sprintf('mysql:host=%s;port=%d;dbname=%s;charset=utf8mb4',
                       $cfg['host'], $cfg['port'], $cfg['name']);
        return new PDO($dsn, $cfg[$account]['user'], $cfg[$account]['pass'], [
            PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION, // помилки SQL -> винятки
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,       // рядки як асоціативні масиви
            PDO::ATTR_EMULATE_PREPARES   => false,                  // справжні підготовлені запити
        ]);
    }

    /**
     * Перетворює виняток MySQL на зрозуміле користувачу повідомлення.
     * Коди: 1062 - дублікат унікального ключа, 1451/1452 - зовнішні ключі,
     * 3819 - порушення CHECK, 1644 - SIGNAL з тригера (текст беремо з повідомлення).
     */
    public static function humanError(PDOException $e): string
    {
        $code = (int)($e->errorInfo[1] ?? 0);
        $msg  = (string)($e->errorInfo[2] ?? $e->getMessage());
        return match ($code) {
            1062    => 'Такий запис уже існує (порушено унікальність: ' . self::keyName($msg) . ').',
            1451    => 'Не можна видалити або змінити: на цей запис посилаються інші дані.',
            1452    => 'Посилання на неіснуючий запис (зовнішній ключ).',
            3819    => 'Значення не пройшло перевірку формату (' . self::keyName($msg) . ').',
            1644    => $msg,                      // текст із SIGNAL у тригері
            1048    => 'Не заповнено обов\'язкове поле.',
            1406    => 'Задовге значення поля.',
            default => 'Помилка бази даних (код ' . $code . ').',
        };
    }

    private static function keyName(string $msg): string
    {
        return preg_match("/'([^']+)'/u", $msg, $m) ? $m[1] : 'обмеження';
    }
}
