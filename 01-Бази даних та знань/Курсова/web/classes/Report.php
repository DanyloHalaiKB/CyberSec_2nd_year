<?php
declare(strict_types=1);

/**
 * Report - аналітичні звіти системи. Кожен метод повертає масив рядків;
 * сторінка reports.php показує їх таблицею або віддає CSV-файлом.
 */
final class Report
{
    public function __construct(private PDO $db) {}

    /** Пунктуальність авіакомпаній за період (збережена процедура з RANK()). */
    public function punctuality(string $from, string $to): array
    {
        $st = $this->db->prepare('CALL sp_airline_punctuality(?, ?)');
        $st->execute([$from, $to]);
        $rows = $st->fetchAll();
        $st->closeCursor();          // процедура повертає ще й службовий результат - закриваємо
        return $rows;
    }

    /** Завантаженість рейсів на дату: продано / місць, зареєстровано. */
    public function load(string $date): array
    {
        $st = $this->db->prepare(
            'SELECT l.flight_number, l.direction, ap.city, l.seat_capacity, l.sold, l.checked_in, l.load_pct
               FROM v_load l
               JOIN flight f  ON f.flight_number = l.flight_number
               JOIN airport ap ON ap.airport_id  = f.airport_id
              WHERE l.flight_date = ?
              ORDER BY l.load_pct DESC');
        $st->execute([$date]);
        return $st->fetchAll();
    }

    /** Завантаженість гейтів на дату (хвилини зайнятості за інтервалами v_instance_window). */
    public function gateUsage(string $date): array
    {
        $st = $this->db->prepare(
            "SELECT g.gate_code, g.max_size, g.is_active,
                    COUNT(w.instance_id) AS flights,
                    IFNULL(SUM(TIMESTAMPDIFF(MINUTE, w.occ_start, w.occ_end)), 0) AS busy_min,
                    ROUND(100 * IFNULL(SUM(TIMESTAMPDIFF(MINUTE, w.occ_start, w.occ_end)), 0) / 1080, 1) AS busy_pct
               FROM gate g
               LEFT JOIN v_instance_window w
                      ON w.gate_id = g.gate_id AND w.flight_date = ? AND w.status <> 'CANCELLED'
              GROUP BY g.gate_id, g.gate_code, g.max_size, g.is_active
              ORDER BY g.gate_code");
        $st->execute([$date]);
        return $st->fetchAll();
    }

    /** Пасажиропотік і виручка за напрямками за період, з підсумками (WITH ROLLUP). */
    public function paxFlow(string $from, string $to): array
    {
        $st = $this->db->prepare(
            "SELECT IFNULL(ap.country, 'УСЬОГО') AS country,
                    IFNULL(ap.city, '- разом -') AS city,
                    SUM(f.direction = 'DEP') AS dep_tickets,
                    SUM(f.direction = 'ARR') AS arr_tickets,
                    COUNT(*)                 AS tickets,
                    SUM(tk.price)            AS revenue_eur
               FROM ticket tk
               JOIN flight_instance fi ON fi.instance_id = tk.instance_id
               JOIN flight f           ON f.flight_id    = fi.flight_id
               JOIN airport ap         ON ap.airport_id  = f.airport_id
              WHERE fi.flight_date BETWEEN ? AND ?
              GROUP BY ap.country, ap.city WITH ROLLUP");
        $st->execute([$from, $to]);
        return $st->fetchAll();
    }

    /** Віддає рядки як CSV (Excel відкриває завдяки BOM і розділювачу «;»). */
    public static function sendCsv(string $filename, array $rows): never
    {
        header('Content-Type: text/csv; charset=utf-8');
        header('Content-Disposition: attachment; filename="' . $filename . '"');
        $out = fopen('php://output', 'w');
        fwrite($out, "\xEF\xBB\xBF");
        if ($rows) {
            fputcsv($out, array_keys($rows[0]), ';');
            foreach ($rows as $r) {
                fputcsv($out, $r, ';');
            }
        }
        exit;
    }
}
