<?php
// ===== ใช้ร่วมกันทุกไฟล์ที่ต้องรู้ว่าใครล็อกอินอยู่ =====
require_once 'db.php';
ms_session_start();

// คืน user_id ของคนที่ล็อกอินอยู่ (ถ้ายังไม่ล็อกอิน = null)
function current_user_id() {
    return isset($_SESSION['user_id']) ? (int)$_SESSION['user_id'] : null;
}

// หน้าที่ต้องล็อกอินก่อน: ถ้ายังไม่ล็อกอินให้ตอบ 401 แล้วหน้าเว็บจะพากลับไปหน้า Log In
function require_login() {
    $uid = current_user_id();
    if (!$uid) {
        respond(['ok' => false, 'reason' => 'not_logged_in', 'message' => 'กรุณาเข้าสู่ระบบก่อน'], 401);
    }
    return $uid;
}
