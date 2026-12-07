<?php
// =====================================================
// MajorSpec : โปรแกรมที่สาขาและชั้นปีที่เลือกต้องใช้ (โชว์ในหน้า matching)
// เรียกแบบ  get_programs.php?major_id=1&years=1,2
// ส่งกลับ  programs = [{pg_id, name, image, years:[1,2]}]
//   years = ชั้นปีที่ใช้โปรแกรมนั้น (เฉพาะปีที่ผู้ใช้เลือก)
// =====================================================
require 'db.php';

$majorId = (int)($_GET['major_id'] ?? 0);
$years = array_values(array_unique(array_filter(
    array_map('intval', explode(',', $_GET['years'] ?? '')),
    fn($y) => $y >= 1 && $y <= 4
)));

if ($majorId <= 0 || !$years) {
    respond(['ok' => true, 'programs' => []]);
}

$qs = implode(',', array_fill(0, count($years), '?'));
$st = $pdo->prepare("
    SELECT p.pg_id, p.pg_name, p.pg_image, c.year
    FROM   MatchingCourse mc
    JOIN   MajorCourse c ON c.major_id    = mc.major_id
                        AND c.course_code = mc.course_code
    JOIN   Program p     ON p.pg_id       = mc.pg_id
    WHERE  mc.major_id = ?
      AND  c.year IN ($qs)
    ORDER BY c.year, p.pg_id");
$st->execute(array_merge([$majorId], $years));

// รวมแถวที่ซ้ำกัน (โปรแกรมเดียวใช้หลายวิชา/หลายปี) ให้เหลือโปรแกรมละ 1 รายการ
$programs = [];
foreach ($st->fetchAll() as $r) {
    $id = (int)$r['pg_id'];
    if (!isset($programs[$id])) {
        $programs[$id] = ['pg_id' => $id, 'name' => $r['pg_name'],
                          'image' => $r['pg_image'], 'years' => []];
    }
    $y = (int)$r['year'];
    if (!in_array($y, $programs[$id]['years'], true)) {
        $programs[$id]['years'][] = $y;
    }
}

respond(['ok' => true, 'programs' => array_values($programs)]);
