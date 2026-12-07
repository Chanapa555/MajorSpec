<?php
// ===== ดึงรายชื่อคณะ สาขา และชั้นปีที่มีวิชา จากตาราง major + majorcourse =====
require 'db.php';

$sql = "SELECT m.major_id, m.major_name, m.faculty,
               GROUP_CONCAT(DISTINCT mc.year ORDER BY mc.year) AS years
        FROM major m
        LEFT JOIN majorcourse mc ON mc.major_id = m.major_id
        GROUP BY m.major_id, m.major_name, m.faculty
        ORDER BY m.faculty, m.major_id";

$rows = $pdo->query($sql)->fetchAll();

// จัดกลุ่มเป็น คณะ -> [สาขา, ...]
$faculties = [];
foreach ($rows as $r) {
    $faculties[$r['faculty']][] = [
        'major_id'   => (int)$r['major_id'],
        'major_name' => $r['major_name'],
        'years'      => $r['years'] ? array_map('intval', explode(',', $r['years'])) : [],
    ];
}

$out = [];
foreach ($faculties as $name => $majors) {
    $out[] = ['faculty' => $name, 'majors' => $majors];
}

respond(['ok' => true, 'faculties' => $out]);
