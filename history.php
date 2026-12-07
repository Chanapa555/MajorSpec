<?php
// =====================================================
// MajorSpec : ประวัติ (หน้า history.html)
//   GET  history.php  -> searches = ประวัติการค้นหา (UserData) 30 วันล่าสุด
//                        views    = โน้ตบุ๊กที่เคยเปิดดู (ViewHistory) 30 วันล่าสุด
//   POST history.php {action, ...}
//        delete_search {userdata_id}   ลบการค้นหา 1 รายการ
//        clear_searches                ลบประวัติการค้นหาทั้งหมด
//        delete_view   {nb_id}         ลบประวัติการดูเครื่องนี้
//        clear_views                   ลบประวัติการดูทั้งหมด
//        clear_all                     ลบทั้งประวัติการค้นหาและประวัติการดู (ปุ่ม Clear All)
//        set_price     {userdata_id, price_min, price_max}  บันทึกช่วงราคาที่ผู้ใช้กรอง
// ทุกคำสั่งทำได้เฉพาะข้อมูลของผู้ใช้ที่ล็อกอินอยู่เท่านั้น
// =====================================================
require 'auth.php';
require 'match_lib.php';

$uid = require_login();

// ห้ามเบราว์เซอร์/Cloudflare จำผลเก่าไว้ (ลบแล้วต้องเห็นผลใหม่ทันที)
header('Cache-Control: no-store, no-cache, must-revalidate, max-age=0');

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $input['action'] ?? '';
    switch ($action) {
        case 'delete_search':
            // UserData_Year / UserData_Brand ถูกลบตามเอง (ON DELETE CASCADE)
            $pdo->prepare('DELETE FROM UserData WHERE userdata_id = ? AND user_id = ?')
                ->execute([(int)($input['userdata_id'] ?? 0), $uid]);
            break;
        case 'clear_searches':
            $pdo->prepare('DELETE FROM UserData WHERE user_id = ?')->execute([$uid]);
            break;
        case 'delete_view':
            $pdo->prepare('DELETE FROM ViewHistory WHERE user_id = ? AND nb_id = ?')
                ->execute([$uid, (int)($input['nb_id'] ?? 0)]);
            break;
        case 'clear_views':
            $pdo->prepare('DELETE FROM ViewHistory WHERE user_id = ?')->execute([$uid]);
            break;
        case 'clear_all':
            $pdo->beginTransaction();
            $pdo->prepare('DELETE FROM UserData WHERE user_id = ?')->execute([$uid]);
            $pdo->prepare('DELETE FROM ViewHistory WHERE user_id = ?')->execute([$uid]);
            $pdo->commit();
            break;
        case 'set_price':
            $min = isset($input['price_min']) ? (int)$input['price_min'] : null;
            $max = isset($input['price_max']) ? (int)$input['price_max'] : null;
            if ($min !== null && $max !== null && $min > $max) [$min, $max] = [$max, $min];
            $pdo->prepare('UPDATE UserData SET price_min = ?, price_max = ? WHERE userdata_id = ? AND user_id = ?')
                ->execute([$min, $max, (int)($input['userdata_id'] ?? 0), $uid]);
            break;
        default:
            respond(['ok' => false, 'reason' => 'bad_action'], 400);
    }
    respond(['ok' => true]);
}

$since = date('Y-m-d H:i:s', strtotime('-30 days'));

// ---------- ประวัติการค้นหา ----------
$st = $pdo->prepare('
    SELECT u.userdata_id, u.major_id, u.price_min, u.price_max, u.searched_at,
           m.major_name, m.faculty
    FROM   UserData u
    JOIN   Major m ON m.major_id = u.major_id
    WHERE  u.user_id = ? AND u.searched_at >= ?
    ORDER BY u.searched_at DESC, u.userdata_id DESC
    LIMIT 30');
$st->execute([$uid, $since]);
$rows = $st->fetchAll();

$stYears  = $pdo->prepare('SELECT yeardata FROM UserData_Year WHERE userdata_id = ? ORDER BY yeardata');
$stBrands = $pdo->prepare('SELECT nb_branddata FROM UserData_Brand WHERE userdata_id = ?');
$allYears = $pdo->prepare('SELECT DISTINCT year FROM MajorCourse WHERE major_id = ?');

$searches = [];
foreach ($rows as $r) {
    $stYears->execute([$r['userdata_id']]);
    $years = array_map('intval', array_column($stYears->fetchAll(), 'yeardata'));
    $stBrands->execute([$r['userdata_id']]);
    $brands = array_values(array_intersect(MS_BRANDS, array_column($stBrands->fetchAll(), 'nb_branddata')));
    $allYears->execute([$r['major_id']]);
    $majorYears = array_column($allYears->fetchAll(), 'year');

    $pmin = $r['price_min'] === null ? null : (int)$r['price_min'];
    $pmax = $r['price_max'] === null ? null : (int)$r['price_max'];
    $result = ms_match($pdo, (int)$r['major_id'], $years, $brands, $pmin, $pmax);

    $searches[] = [
        'userdata_id' => (int)$r['userdata_id'],
        'major_id'    => (int)$r['major_id'],
        'major'       => $r['major_name'],
        'faculty'     => $r['faculty'],
        'years'       => $years,
        'all_years'   => count($years) >= count($majorYears),
        'brands'      => $brands,
        'price_min'   => $pmin,
        'price_max'   => $pmax,
        'searched_at' => $r['searched_at'],
        'programs'    => array_column($result['programs'], 'name'),
        'match_count' => count($result['notebooks']),
        'top'         => $result['notebooks'][0] ?? null,
    ];
}

// ---------- ประวัติการดู (โชว์เครื่องละ 1 รายการ เวลาดูล่าสุด) ----------
$st = $pdo->prepare("
    SELECT " . MS_NB_COLS . ", v.last_viewed, v.view_count,
           CASE WHEN f.nb_id IS NULL THEN 0 ELSE 1 END AS is_favorite
    FROM  (SELECT nb_id, MAX(viewed_at) AS last_viewed, COUNT(*) AS view_count
           FROM   ViewHistory
           WHERE  user_id = ? AND viewed_at >= ?
           GROUP BY nb_id) v
    JOIN   Notebook n ON n.nb_id = v.nb_id
    " . MS_NB_JOIN . "
    LEFT JOIN Favorite f ON f.nb_id = n.nb_id AND f.user_id = ?
    ORDER BY v.last_viewed DESC");
$st->execute([$uid, $since, $uid]);

$views = [];
foreach ($st->fetchAll() as $r) {
    $row = ms_notebook_row($r);
    $row['viewed_at']   = $r['last_viewed'];
    $row['view_count']  = (int)$r['view_count'];
    $row['is_favorite'] = (bool)$r['is_favorite'];
    $views[] = $row;
}

respond(['ok' => true, 'searches' => $searches, 'views' => $views]);
