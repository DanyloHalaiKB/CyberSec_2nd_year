<?php
declare(strict_types=1);

/**
 * GateAssigner - задача автоматизації: розподіл гейтів між рейсами на добу.
 *
 * Постановка. Кожен рейс займає гейт у часовому інтервалі [occ_start; occ_end)
 * (його рахує представлення v_instance_window). Потрібно кожному рейсу призначити
 * активний гейт так, щоб:
 *   1) категорія ПС не перевищувала max_size гейту;
 *   2) інтервали рейсів на одному гейті не перетиналися;
 *   3) рейси, що вже йдуть (посадка, виліт, прибуття), не переносилися;
 *   4) по можливості рейс лишався на своєму поточному гейті (менше плутанини для пасажирів).
 *
 * Алгоритм - жадібне розфарбовування інтервального графа:
 *   - сортуємо рейси за початком інтервалу;
 *   - для кожного обираємо серед вільних придатних гейтів:
 *       поточний гейт рейсу, якщо він вільний; інакше - гейт найменшої достатньої
 *       категорії (best-fit: великі гейти бережемо для великих літаків);
 *       серед рівних - той, що звільнився найпізніше (менше простою), далі за кодом.
 *   Складність: O(n log n + n·g·k), n - рейсів, g - гейтів, k - рейсів на гейті.
 */
final class GateAssigner
{
    public const MODE_ALL        = 'all';         // перепризначити всі рейси, що ще не розпочались
    public const MODE_UNASSIGNED = 'unassigned';  // лише рейси без гейта

    /** статуси, за яких рейс уже не можна переносити */
    private const LOCKED = ['BOARDING', 'DEPARTED', 'LANDED'];

    public function __construct(private PDO $db) {}

    /**
     * Будує план розподілу, нічого не змінюючи в БД (попередній перегляд).
     * @return array{rows: list<array>, assigned: int, failed: int, changed: int}
     */
    public function plan(string $date, string $mode): array
    {
        $gates = $this->loadGates();
        $codes = $this->db->query('SELECT gate_id, gate_code FROM gate')->fetchAll(PDO::FETCH_KEY_PAIR);

        // Рейси з сусідніх діб теж займають гейти (вікно може перейти через північ)
        $st = $this->db->prepare(
            "SELECT * FROM v_instance_window
              WHERE flight_date BETWEEN ? - INTERVAL 1 DAY AND ? + INTERVAL 1 DAY
                AND status <> 'CANCELLED'
              ORDER BY occ_start");
        $st->execute([$date, $date]);

        $busy = [];      // gate_id => list of [start, end]
        $targets = [];
        foreach ($st->fetchAll() as $r) {
            $movable = $r['flight_date'] === $date
                && !in_array($r['status'], self::LOCKED, true)
                && ($mode === self::MODE_ALL || $r['gate_id'] === null);
            if ($movable) {
                $targets[] = $r;
            } elseif ($r['gate_id'] !== null) {
                $busy[(int)$r['gate_id']][] = [$r['occ_start'], $r['occ_end']];   // фіксована зайнятість
            }
        }

        $rows = [];
        $assigned = $failed = $changed = 0;
        foreach ($targets as $r) {      // уже відсортовано за occ_start
            $old = $r['gate_id'] !== null ? (int)$r['gate_id'] : null;
            $new = null;
            $reason = '';

            if ($r['size_category'] === null) {
                $reason = 'Не призначено борт - невідомий розмір ПС';
            } else {
                $new = $this->chooseGate($gates, $busy, $r, $old);
                if ($new === null) {
                    $reason = 'Немає вільного гейту категорії ≥ ' . $r['size_category'];
                }
            }

            if ($new !== null) {
                $busy[$new][] = [$r['occ_start'], $r['occ_end']];
                $assigned++;
                if ($new !== $old) {
                    $changed++;
                }
            } else {
                $failed++;
            }
            $rows[] = [
                'instance_id'   => (int)$r['instance_id'],
                'flight_number' => $r['flight_number'],
                'direction'     => $r['direction'],
                'occ_start'     => $r['occ_start'],
                'occ_end'       => $r['occ_end'],
                'size'          => $r['size_category'],
                'old_gate'      => $old !== null ? $codes[$old] : null,
                'new_gate_id'   => $new,
                'new_gate'      => $new !== null ? $gates[$new]['gate_code'] : null,
                'reason'        => $reason,
            ];
        }
        return compact('rows', 'assigned', 'failed', 'changed');
    }

    /**
     * Записує план у БД однією транзакцією: або всі зміни, або жодної.
     * Кожну зміну перевіряє тригер trg_instance_bu і фіксує в журналі trg_instance_au.
     */
    public function apply(array $plan): int
    {
        $upd = $this->db->prepare('UPDATE flight_instance SET gate_id = ? WHERE instance_id = ?');
        $n = 0;
        $this->db->beginTransaction();
        try {
            foreach ($plan['rows'] as $row) {
                if ($row['new_gate_id'] !== null && $row['new_gate'] !== $row['old_gate']) {
                    $upd->execute([$row['new_gate_id'], $row['instance_id']]);
                    $n++;
                }
            }
            $this->db->commit();
        } catch (Throwable $e) {
            $this->db->rollBack();
            throw $e;
        }
        return $n;
    }

    /** @return array<int, array> активні гейти, ключ - gate_id */
    private function loadGates(): array
    {
        $out = [];
        foreach ($this->db->query('SELECT gate_id, gate_code, max_size FROM gate WHERE is_active ORDER BY gate_code') as $g) {
            $out[(int)$g['gate_id']] = $g;
        }
        return $out;
    }

    private function chooseGate(array $gates, array $busy, array $r, ?int $current): ?int
    {
        $best = null;
        $bestKey = null;
        foreach ($gates as $id => $g) {
            if ($r['size_category'] > $g['max_size']) {
                continue;                                    // літак не вміщається
            }
            $lastEnd = '';
            foreach ($busy[$id] ?? [] as [$s, $e]) {
                if ($r['occ_start'] < $e && $s < $r['occ_end']) {
                    continue 2;                              // інтервали перетинаються
                }
                if ($e <= $r['occ_start'] && $e > $lastEnd) {
                    $lastEnd = $e;
                }
            }
            // ключ порівняння: [не поточний гейт, категорія, -останнє звільнення, код]
            $key = [$id === $current ? 0 : 1, $g['max_size'], self::invert($lastEnd), $g['gate_code']];
            if ($bestKey === null || $key < $bestKey) {
                $best = $id;
                $bestKey = $key;
            }
        }
        return $best;
    }

    /** Робить рядок дати «спадним» для порівняння масивів (пізніший момент - менший ключ). */
    private static function invert(string $dt): string
    {
        return $dt === '' ? 'z' : strtr($dt, '0123456789', '9876543210');
    }
}
