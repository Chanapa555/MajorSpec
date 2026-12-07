<?php
// ===== ออกจากระบบ: ล้าง session แล้วกลับไปหน้า Log In =====
// รับเฉพาะ POST (กันเว็บอื่นแอบฝังลิงก์ logout.php ให้ผู้ใช้หลุดจากระบบ)
require 'auth.php';
if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    respond(['ok' => false, 'reason' => 'method'], 405);
}
$_SESSION = [];
session_destroy();
respond(['ok' => true]);
