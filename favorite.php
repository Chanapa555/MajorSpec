<?php
// =====================================================
// MajorSpec : รายการโปรด (ตาราง Favorite)
//   GET  favorite.php                       -> รายการโปรดทั้งหมดของผู้ใช้ (ใหม่สุดก่อน)
//   POST favorite.php {nb_id, action}       -> action = add / remove / toggle
// =====================================================
require 'auth.php';
require 'match_lib.php';

$uid = require_login();

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $nbId   = (int)($input['nb_id'] ?? 0);
    $action = $input['action'] ?? 'toggle';

    $st = $pdo->prepare('SELECT 1 FROM Notebook WHERE nb_id = ?');
    $st->execute([$nbId]);
    if (!$st->fetchColumn()) {
        respond(['ok' => false, 'reason' => 'not_found', 'message' => 'ไม่พบโน้ตบุ๊กเครื่องนี้'], 404);
    }

    $st = $pdo->prepare('SELECT 1 FROM Favorite WHERE user_id = ? AND nb_id = ?');
    $st->execute([$uid, $nbId]);
    $exists = (bool)$st->fetchColumn();

    if ($action === 'toggle') $action = $exists ? 'remove' : 'add';

    if ($action === 'add' && !$exists) {
        $pdo->prepare('INSERT INTO Favorite (user_id, nb_id, saved_at) VALUES (?, ?, ?)')
            ->execute([$uid, $nbId, now_th()]);
    } elseif ($action === 'remove') {
        $pdo->prepare('DELETE FROM Favorite WHERE user_id = ? AND nb_id = ?')->execute([$uid, $nbId]);
    }

    $st = $pdo->prepare('SELECT COUNT(*) FROM Favorite WHERE user_id = ?');
    $st->execute([$uid]);
    respond(['ok' => true, 'nb_id' => $nbId, 'is_favorite' => $action === 'add', 'count' => (int)$st->fetchColumn()]);
}

// ---------- GET: รายการโปรดทั้งหมด ----------
$st = $pdo->prepare("
    SELECT " . MS_NB_COLS . ", f.saved_at
    FROM   Favorite f
    JOIN   Notebook n ON n.nb_id = f.nb_id
    " . MS_NB_JOIN . "
    WHERE  f.user_id = ?
    ORDER BY f.saved_at DESC");
$st->execute([$uid]);

$items = [];
foreach ($st->fetchAll() as $r) {
    $row = ms_notebook_row($r);
    $row['saved_at'] = $r['saved_at'];
    $items[] = $row;
}
respond(['ok' => true, 'favorites' => $items]);
