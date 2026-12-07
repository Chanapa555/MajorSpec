<?php
// =====================================================
// MajorSpec : รายละเอียดโน้ตบุ๊ก 1 เครื่อง (หน้า detail.html)
// เรียกแบบ  notebook.php?nb_id=9&major_id=1&years=1,2,3&record=1
//   major_id / years = ใช้คำนวณความเข้ากันได้รายโปรแกรม
//                      ถ้าไม่ส่งมา จะใช้การค้นหาล่าสุดของผู้ใช้ (ตาราง UserData)
//   record=1 = บันทึกลง ViewHistory ว่าผู้ใช้เปิดดูเครื่องนี้
// =====================================================
require 'auth.php';
require 'match_lib.php';

$uid  = require_login();
$nbId = (int)($_GET['nb_id'] ?? 0);

// ---------- 1) ข้อมูลโน้ตบุ๊ก ----------
$st = $pdo->prepare("SELECT " . MS_NB_COLS . " FROM Notebook n " . MS_NB_JOIN . " WHERE n.nb_id = ?");
$st->execute([$nbId]);
$nb = $st->fetch();
if (!$nb) {
    respond(['ok' => false, 'reason' => 'not_found', 'message' => 'ไม่พบโน้ตบุ๊กเครื่องนี้'], 404);
}
$notebook = ms_notebook_row($nb);
$nbRaw = [   // ค่าดิบหน่วย MB / คอร์ ไว้เทียบกับ Program
    'ram' => (int)$nb['nb_ram'], 'cpu' => (int)$nb['nb_cpu_cores'],
    'gpu' => (int)$nb['nb_gpu_vram'], 'disk' => (int)$nb['nb_ssd'], 'display' => $nb['nb_display'],
];

// ---------- 2) บริบท: สาขา + ชั้นปี ที่ใช้คำนวณความเข้ากันได้ ----------
$majorId = (int)($_GET['major_id'] ?? 0);
$years   = ms_parse_years($_GET['years'] ?? '');
$fromLatestSearch = false;
if ($majorId <= 0 || !$years) {
    $st = $pdo->prepare('SELECT userdata_id, major_id FROM UserData WHERE user_id = ?
                         ORDER BY searched_at DESC, userdata_id DESC LIMIT 1');
    $st->execute([$uid]);
    if ($last = $st->fetch()) {
        $majorId = (int)$last['major_id'];
        $st = $pdo->prepare('SELECT yeardata FROM UserData_Year WHERE userdata_id = ? ORDER BY yeardata');
        $st->execute([$last['userdata_id']]);
        $years = array_map('intval', array_column($st->fetchAll(), 'yeardata'));
        $fromLatestSearch = true;
    }
}

$context = null;
$programs = [];
if ($majorId > 0 && $years) {
    $st = $pdo->prepare('SELECT major_name, faculty FROM Major WHERE major_id = ?');
    $st->execute([$majorId]);
    $m = $st->fetch();
    $context = ['major_id' => $majorId, 'major' => $m['major_name'] ?? '', 'faculty' => $m['faculty'] ?? '',
                'years' => $years, 'from_latest_search' => $fromLatestSearch];

    // โปรแกรม + ค่าสเปกขั้นต่ำ/แนะนำ + ดาวของเครื่องนี้
    $pgIds = array_map(fn($p) => $p['pg_id'], ms_programs($pdo, $majorId, $years));
    if ($pgIds) {
        $st = $pdo->prepare("
            SELECT p.*, mn.level
            FROM   Program p
            JOIN   MatchingNotebook mn ON mn.pg_id = p.pg_id AND mn.nb_id = ?
            WHERE  p.pg_id IN (" . ms_qs($pgIds) . ")
            ORDER BY mn.level DESC, p.pg_id");
        $st->execute(array_merge([$nbId], $pgIds));
        foreach ($st->fetchAll() as $p) {
            $req = [];
            // ชื่อคอลัมน์ใน Program => ชื่อสเปกที่ส่งให้หน้าเว็บ
            $map = ['ram' => 'ram', 'cpu' => 'cpu', 'gpu' => 'gpu', 'diskspace' => 'disk', 'display' => 'display'];
            foreach ($map as $col => $key) {
                $min = $p["pg_{$col}_min"];
                $rec = $p["pg_{$col}_rec"];
                if ($min === null && $rec === null) continue;
                $req[] = ['spec' => $key,
                          'min'  => $key === 'display' ? $min : ($min === null ? null : (int)$min),
                          'rec'  => $key === 'display' ? $rec : ($rec === null ? null : (int)$rec)];
            }
            $programs[] = ['pg_id' => (int)$p['pg_id'], 'name' => $p['pg_name'], 'image' => $p['pg_image'],
                           'level' => (int)$p['level'], 'requirements' => $req];
        }
    }
}

// Match % ของเครื่องนี้กับบริบทนี้ (คำนวณจาก level ไม่ได้เก็บในตาราง)
$matchPercent = null;
$lowestLevel = null;
if ($programs) {
    $sum = array_sum(array_column($programs, 'level'));
    $matchPercent = (int)round($sum * 100 / (3 * count($programs)));
    $lowestLevel = min(array_column($programs, 'level'));
}

// ---------- 3) อยู่ในรายการโปรดไหม ----------
$st = $pdo->prepare('SELECT 1 FROM Favorite WHERE user_id = ? AND nb_id = ?');
$st->execute([$uid, $nbId]);
$isFavorite = (bool)$st->fetchColumn();

// ---------- 4) บันทึกประวัติการเข้าชม ----------
if (($_GET['record'] ?? '') === '1') {
    $now = now_th();
    $st = $pdo->prepare('SELECT 1 FROM ViewHistory WHERE user_id = ? AND nb_id = ? AND viewed_at = ?');
    $st->execute([$uid, $nbId, $now]);
    if (!$st->fetchColumn()) {   // กันกดรีเฟรชซ้ำในวินาทีเดียวกัน (PK ซ้ำ)
        $pdo->prepare('INSERT INTO ViewHistory (user_id, nb_id, viewed_at) VALUES (?, ?, ?)')
            ->execute([$uid, $nbId, $now]);
    }
}

respond(['ok' => true, 'notebook' => $notebook, 'notebook_raw' => $nbRaw, 'context' => $context,
         'programs' => $programs, 'match_percent' => $matchPercent, 'lowest_level' => $lowestLevel,
         'is_favorite' => $isFavorite]);
