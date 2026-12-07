<?php
// ===== สมัครสมาชิก: บันทึกผู้ใช้ใหม่ลงตาราง user =====
require 'db.php';

$name     = trim($input['name'] ?? '');
$email    = strtolower(trim($input['email'] ?? ''));
$password = $input['password'] ?? '';

if ($name === '' || $email === '' || $password === '') {
    respond(['ok' => false, 'reason' => 'missing', 'message' => 'Please fill in every field.'], 400);
}
// ความยาวต้องไม่เกินขนาดคอลัมน์ในตาราง user (name 100, email 255)
if (mb_strlen($name) > 100) {
    respond(['ok' => false, 'reason' => 'too_long', 'message' => 'Name is too long (max 100 characters).'], 400);
}
if (strlen($email) > 255 || !filter_var($email, FILTER_VALIDATE_EMAIL)) {
    respond(['ok' => false, 'reason' => 'bad_email', 'message' => 'Please enter a valid email.'], 400);
}
if ($msg = password_problem($password)) {
    respond(['ok' => false, 'reason' => 'weak_password', 'message' => $msg], 400);
}

// เช็คว่าอีเมลนี้สมัครไปแล้วหรือยัง
$stmt = $pdo->prepare('SELECT user_id FROM `user` WHERE email = ?');
$stmt->execute([$email]);
if ($stmt->fetch()) {
    respond(['ok' => false, 'reason' => 'exists', 'message' => 'This email is already registered.'], 409);
}

// เข้ารหัสรหัสผ่านก่อนเก็บ (ห้ามเก็บรหัสจริงลงดาต้าเบส)
$hash = password_hash($password, PASSWORD_DEFAULT);

$stmt = $pdo->prepare('INSERT INTO `user` (name, email, password) VALUES (?, ?, ?)');
$stmt->execute([$name, $email, $hash]);

respond(['ok' => true, 'user_id' => (int)$pdo->lastInsertId()]);
