<?php
// =====================================================
// MajorSpec : ฟังก์ชันจับคู่โน้ตบุ๊ก (ใช้ร่วมกันใน match.php และ history.php)
// เกณฑ์แนะนำ: ทุกโปรแกรมต้องได้ level > 0  และ  Match % >= 80
// เรียง: Match % มากไปน้อย ถ้าเท่ากันราคาถูกก่อน
// =====================================================

const MS_BRANDS = ['ASUS', 'Lenovo', 'Acer', 'HP', 'Dell'];

// แปลง "1,2,3" -> [1,2,3] (เอาเฉพาะปี 1-4)
function ms_parse_years($text) {
    return array_values(array_unique(array_filter(
        array_map('intval', explode(',', (string)$text)),
        fn($y) => $y >= 1 && $y <= 4
    )));
}

// แปลง "ASUS,HP" -> ['ASUS','HP'] (เอาเฉพาะแบรนด์ที่มีในระบบ)
function ms_parse_brands($text) {
    return array_values(array_intersect(MS_BRANDS, array_map('trim', explode(',', (string)$text))));
}

// สร้าง ?,?,? ให้เท่าจำนวนค่า
function ms_qs($arr) {
    return implode(',', array_fill(0, count($arr), '?'));
}

// โปรแกรมที่สาขา + ชั้นปีนั้นใช้
function ms_programs($pdo, $majorId, $years) {
    if (!$years) return [];
    $st = $pdo->prepare("
        SELECT DISTINCT p.pg_id, p.pg_name, p.pg_image
        FROM   MatchingCourse mc
        JOIN   MajorCourse c ON c.major_id    = mc.major_id
                            AND c.course_code = mc.course_code
        JOIN   Program p     ON p.pg_id       = mc.pg_id
        WHERE  mc.major_id = ? AND c.year IN (" . ms_qs($years) . ")
        ORDER BY p.pg_id");
    $st->execute(array_merge([$majorId], $years));
    return array_map(fn($p) => [
        'pg_id' => (int)$p['pg_id'], 'name' => $p['pg_name'], 'image' => $p['pg_image'],
    ], $st->fetchAll());
}

// จัดรูปแบบข้อมูลโน้ตบุ๊ก 1 แถว (MB -> GB, เลขเป็น int)
function ms_notebook_row($n) {
    return [
        'nb_id'     => (int)$n['nb_id'],
        'brand'     => $n['nb_brand'],
        'model'     => $n['nb_model'],
        'price'     => (int)$n['nb_price'],
        'image'     => $n['nb_image'],
        'cpu'       => $n['nb_cpu'],
        'cpu_cores' => (int)$n['nb_cpu_cores'],
        'gpu'       => $n['nb_gpu'],
        'vram_gb'   => intdiv((int)$n['nb_gpu_vram'], 1024),
        'ram_gb'    => intdiv((int)$n['nb_ram'], 1024),
        'ssd_gb'    => intdiv((int)$n['nb_ssd'], 1024),
        'display'   => $n['nb_display'],
    ];
}

// คอลัมน์โน้ตบุ๊ก + CPU + GPU ที่ใช้บ่อย
const MS_NB_COLS = "n.nb_id, n.nb_brand, n.nb_model, n.nb_price, n.nb_image,
                    n.nb_cpu, cpu.nb_cpu_cores, n.nb_gpu, gpu.nb_gpu_vram,
                    n.nb_ram, n.nb_display, n.nb_ssd";
const MS_NB_JOIN = "JOIN CPU cpu ON cpu.nb_cpu = n.nb_cpu
                   JOIN GPU gpu ON gpu.nb_gpu = n.nb_gpu";

// จับคู่โน้ตบุ๊ก คืน ['programs' => [...], 'notebooks' => [...]]
function ms_match($pdo, $majorId, $years, $brands, $priceMin = null, $priceMax = null) {
    $programs = ms_programs($pdo, $majorId, $years);
    if (!$programs || !$brands) return ['programs' => $programs, 'notebooks' => []];
    $pgIds = array_map(fn($p) => $p['pg_id'], $programs);

    $st = $pdo->prepare("
        SELECT " . MS_NB_COLS . ",
               COUNT(*)                                    AS program_count,
               MIN(mn.level)                               AS lowest_level,
               ROUND(SUM(mn.level) * 100 / (3 * COUNT(*))) AS match_percent
        FROM   Notebook n
        " . MS_NB_JOIN . "
        JOIN   MatchingNotebook mn ON mn.nb_id = n.nb_id
        WHERE  mn.pg_id IN (" . ms_qs($pgIds) . ")
          AND  n.nb_brand IN (" . ms_qs($brands) . ")
          AND  n.nb_price BETWEEN ? AND ?
        GROUP BY " . MS_NB_COLS . "
        HAVING MIN(mn.level) > 0
           AND SUM(mn.level) * 100 / (3 * COUNT(*)) >= 80
        ORDER BY match_percent DESC, n.nb_price ASC");
    $st->execute(array_merge($pgIds, $brands, [$priceMin ?? 0, $priceMax ?? 10000000]));
    $rows = $st->fetchAll();

    // ดาว (level) รายโปรแกรม
    $levels = [];
    if ($rows) {
        $nbIds = array_map(fn($n) => (int)$n['nb_id'], $rows);
        $st = $pdo->prepare("SELECT nb_id, pg_id, level FROM MatchingNotebook
                             WHERE nb_id IN (" . ms_qs($nbIds) . ") AND pg_id IN (" . ms_qs($pgIds) . ")");
        $st->execute(array_merge($nbIds, $pgIds));
        foreach ($st->fetchAll() as $r) $levels[(int)$r['nb_id']][(int)$r['pg_id']] = (int)$r['level'];
    }

    $out = [];
    foreach ($rows as $n) {
        $row = ms_notebook_row($n);
        $row['program_count'] = (int)$n['program_count'];
        $row['lowest_level']  = (int)$n['lowest_level'];
        $row['match_percent'] = (int)$n['match_percent'];
        $row['levels'] = array_map(fn($pg) => ['pg_id' => $pg, 'level' => $levels[$row['nb_id']][$pg] ?? 0], $pgIds);
        $out[] = $row;
    }
    return ['programs' => $programs, 'notebooks' => $out];
}
