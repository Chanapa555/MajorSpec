<?php
// ===== เข้าสู่ระบบ: เช็คอีเมลกับรหัสผ่านจากตาราง user =====
require 'auth.php';   // db.php + session

$email    = strtolower(trim($input['email'] ?? ''));
$password = $input['password'] ?? '';

if ($email === '' || $password === '') {
    respond(['ok' => false, 'reason' => 'missing'], 400);
}

// ---------- กันการสุ่มเดารหัสผ่าน ----------
// ใส่รหัสผิด 5 ครั้งติด -> ล็อกอีเมลนี้ 5 นาที
// ตัวนับเก็บเป็นไฟล์ชั่วคราวใน C:\xampp\tmp\majorspec_login\ (ไม่ได้เก็บในดาต้าเบส)
const LOGIN_MAX_FAILS = 5;
const LOGIN_LOCK_SEC  = 300;

$lockFile = ms_login_lock_file($email);
$lock = is_file($lockFile) ? (json_decode((string)file_get_contents($lockFile), true) ?: []) : [];
$fails = (int)($lock['fails'] ?? 0);
$until = (int)($lock['until'] ?? 0);

if ($until > time()) {
    $wait = $until - time();
    respond(['ok' => false, 'reason' => 'locked', 'wait' => $wait,
             'message' => 'Too many wrong passwords. Please try again in ' . ceil($wait / 60) . ' minute(s), or use Forgot password.']);
}

$stmt = $pdo->prepare('SELECT user_id, name, password FROM `user` WHERE email = ?');
$stmt->execute([$email]);
$user = $stmt->fetch();

// ไม่เจออีเมลนี้ในตาราง = ยังไม่ได้ลงทะเบียน
if (!$user) {
    respond(['ok' => false, 'reason' => 'not_found']);
}

// เจออีเมลแต่รหัสไม่ตรง
if (!password_verify($password, $user['password'])) {
    $fails++;
    if ($fails >= LOGIN_MAX_FAILS) {
        @file_put_contents($lockFile, json_encode(['fails' => 0, 'until' => time() + LOGIN_LOCK_SEC]));
        respond(['ok' => false, 'reason' => 'locked', 'wait' => LOGIN_LOCK_SEC,
                 'message' => 'Too many wrong passwords. Please try again in ' . (LOGIN_LOCK_SEC / 60) . ' minutes, or use Forgot password.']);
    }
    @file_put_contents($lockFile, json_encode(['fails' => $fails, 'until' => 0]));
    respond(['ok' => false, 'reason' => 'wrong_password', 'left' => LOGIN_MAX_FAILS - $fails]);
}

// ผ่าน: ล้างตัวนับ, เปลี่ยนเลข session ใหม่ (กันคนที่แอบรู้เลข session เก่า) แล้วจำว่าใครล็อกอินอยู่
@unlink($lockFile);
session_regenerate_id(true);
$_SESSION['user_id'] = $user['user_id'];
$_SESSION['name']    = $user['name'];

respond(['ok' => true, 'name' => $user['name']]);
