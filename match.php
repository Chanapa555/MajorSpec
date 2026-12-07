<?php
// =====================================================
// MajorSpec : จับคู่โน้ตบุ๊กกับสาขา / ชั้นปี / แบรนด์ ที่ผู้ใช้เลือก
// เรียกจากหน้า results.html เช่น
//   match.php?major_id=1&years=1,2,3&brands=ASUS,Lenovo&save=1
//   price_min / price_max = กรองราคา (ไม่ใส่ = ไม่กรอง)
//   save=1 = บันทึกการค้นหานี้ลง UserData / UserData_Year / UserData_Brand
//            (บันทึกเฉพาะตอนล็อกอินอยู่)
// ส่งกลับเป็น JSON:
//   programs    = โปรแกรมที่สาขา+ชั้นปีนั้นใช้ (ชื่อ + โลโก้)
//   notebooks   = เครื่องที่ผ่านเกณฑ์ พร้อมสเปก, Match % และดาว (level) รายโปรแกรม
//   userdata_id = เลขที่ของการค้นหาที่บันทึก (ถ้า save=1)
// =====================================================
require 'auth.php';
require 'match_lib.php';

$majorId  = (int)($_GET['major_id'] ?? 0);
$years    = ms_parse_years($_GET['years'] ?? '');
$brands   = ms_parse_brands($_GET['brands'] ?? '');
$priceMin = isset($_GET['price_min']) && $_GET['price_min'] !== '' ? (int)$_GET['price_min'] : null;
$priceMax = isset($_GET['price_max']) && $_GET['price_max'] !== '' ? (int)$_GET['price_max'] : null;

if ($majorId <= 0 || !$years || !$brands) {
    respond(['ok' => false, 'reason' => 'missing',
             'message' => 'ต้องเลือกสาขา ชั้นปี และแบรนด์อย่างน้อยอย่างละ 1'], 400);
}

$result = ms_match($pdo, $majorId, $years, $brands, $priceMin, $priceMax);

// ---------- บันทึกการค้นหาลง UserData (ถ้าล็อกอินอยู่ และขอให้บันทึก) ----------
$userdataId = null;
$uid = current_user_id();
if ($uid && ($_GET['save'] ?? '') === '1') {
    $pdo->beginTransaction();
    $st = $pdo->prepare('INSERT INTO UserData (user_id, major_id, price_min, price_max, searched_at)
                         VALUES (?, ?, ?, ?, ?)');
    $st->execute([$uid, $majorId, $priceMin, $priceMax, now_th()]);
    $userdataId = (int)$pdo->lastInsertId();

    $st = $pdo->prepare('INSERT INTO UserData_Year (userdata_id, yeardata) VALUES (?, ?)');
    foreach ($years as $y) $st->execute([$userdataId, $y]);

    $st = $pdo->prepare('INSERT INTO UserData_Brand (userdata_id, nb_branddata) VALUES (?, ?)');
    foreach ($brands as $b) $st->execute([$userdataId, $b]);
    $pdo->commit();
}

respond(['ok' => true, 'programs' => $result['programs'], 'notebooks' => $result['notebooks'],
         'userdata_id' => $userdataId]);
