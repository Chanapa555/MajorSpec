<?php
// ===== ข้อมูลผู้ใช้ที่ล็อกอินอยู่ (ใช้ในหน้าตั้งค่า) =====
require 'auth.php';
$uid = require_login();
$st = $pdo->prepare('SELECT name, email FROM `user` WHERE user_id = ?');
$st->execute([$uid]);
$u = $st->fetch();
if (!$u) respond(['ok' => false, 'reason' => 'not_logged_in'], 401);
respond(['ok' => true, 'name' => $u['name'], 'email' => $u['email']]);
