<?php
// =====================================================
// MajorSpec : ลืมรหัสผ่าน (3 หน้า)
//   forgot.html -> POST {action:'request', email}   ส่งรหัส OTP เข้าอีเมล
//   verify.html -> POST {action:'verify', otp}       ตรวจรหัส OTP
//                  POST {action:'resend'}            ส่งรหัสใหม่ไปอีเมลเดิม
//   reset.html  -> POST {action:'reset', password}   ตั้งรหัสผ่านใหม่ (ต้องผ่าน verify ก่อน)
//   ทุกหน้า     -> POST {action:'status'}            ถามว่าตอนนี้อยู่ขั้นไหน (ไว้กันเข้าหน้าข้ามขั้น)
//
// ใช้ 3 attribute ในตาราง user : reset_otp, otp_expires_at, otp_attempts
// ส่วน "อีเมลที่กำลังรีเซ็ต" และ "ผ่าน OTP แล้วหรือยัง" จำไว้ใน PHP session (ไม่ได้เก็บในดาต้าเบส)
//
// ความปลอดภัย
//   - เก็บ OTP เป็น hash ไม่เก็บตัวเลขจริง
//   - ขอรหัสใหม่ได้ทุก 60 วินาที, รหัสใหม่ทับรหัสเก่า (มีได้ทีละ 1 รหัส)
//   - กรอกผิดได้ไม่เกิน 5 ครั้ง, ใช้ได้ครั้งเดียว
//   - ผ่าน OTP แล้วต้องตั้งรหัสใหม่ภายใน 10 นาที
//   - ส่งรหัสเฉพาะอีเมลที่ลงทะเบียนไว้ในตาราง user เท่านั้น
// =====================================================
require 'auth.php';     // session_start() + db.php
require 'mailer.php';

const OTP_MINUTES   = 10;   // อายุรหัส OTP (นาที)
const RESEND_WAIT   = 60;   // ต้องรอกี่วินาทีจึงขอรหัสใหม่ได้
const MAX_ATTEMPTS  = 5;    // กรอกผิดได้กี่ครั้ง
const RESET_MINUTES = 10;   // ผ่าน OTP แล้วต้องตั้งรหัสใหม่ภายในกี่นาที

$action = $input['action'] ?? '';

function find_user($pdo, $email) {
    $st = $pdo->prepare('SELECT user_id, name, reset_otp, otp_expires_at, otp_attempts FROM `user` WHERE email = ?');
    $st->execute([$email]);
    return $st->fetch();
}

function verified_uid() {
    if (empty($_SESSION['reset_uid']) || ($_SESSION['reset_until'] ?? 0) < time()) return null;
    return (int)$_SESSION['reset_uid'];
}

// ---------- สุ่ม OTP + บันทึก + ส่งอีเมล (ใช้ทั้ง request และ resend) ----------
function send_otp($pdo, $email) {
    if (!ms_mail_ready()) {
        respond(['ok' => false, 'reason' => 'mail_not_configured',
                 'message' => 'Email sending is not set up yet. Put the Gmail App Password in mail_config.php.'], 500);
    }
    $user = find_user($pdo, $email);

    if (!$user) {
        respond(['ok' => false, 'reason' => 'not_found',
                 'message' => 'This email is not registered. Please sign up first.']);
    }
    $uid = (int)$user['user_id'];

    // กันกดขอรหัสถี่ๆ : เวลาที่ขอครั้งล่าสุด = otp_expires_at - 10 นาที
    if ($user['otp_expires_at'] !== null) {
        $wait = RESEND_WAIT - (time() - (strtotime($user['otp_expires_at']) - OTP_MINUTES * 60));
        if ($wait > 0) {
            respond(['ok' => false, 'reason' => 'wait', 'wait' => $wait, 'email' => $email,
                     'message' => "Please wait $wait seconds before requesting a new code."], 429);
        }
    }

    $otp = str_pad((string)random_int(0, 999999), 6, '0', STR_PAD_LEFT);
    $exp = date('Y-m-d H:i:s', time() + OTP_MINUTES * 60);
    $pdo->prepare('UPDATE `user` SET reset_otp = ?, otp_expires_at = ?, otp_attempts = 0 WHERE user_id = ?')
        ->execute([password_hash($otp, PASSWORD_DEFAULT), $exp, $uid]);

    $name = htmlspecialchars($user['name'], ENT_QUOTES, 'UTF-8');
    $html = "<div style=\"font-family:Arial,sans-serif;max-width:420px;margin:auto;padding:24px;border:1px solid #ece5d3;border-radius:16px\">
               <h2 style=\"color:#5a0a15;margin:0 0 12px\">MajorSpec</h2>
               <p>Hi $name,</p>
               <p>Your password reset code is:</p>
               <p style=\"font-size:32px;font-weight:bold;letter-spacing:8px;color:#5a0a15;margin:12px 0\">$otp</p>
               <p>This code expires in " . OTP_MINUTES . " minutes and can be used once.</p>
               <p style=\"color:#6f6a66;font-size:12px\">If you didn't ask to reset your password, you can ignore this email.</p>
             </div>";
    $text = "Your MajorSpec password reset code is $otp (expires in " . OTP_MINUTES . " minutes).";

    $sent = ms_send_mail($email, 'MajorSpec password reset code', $html, $text);
    if ($sent !== true) {
        // ส่งไม่สำเร็จ: ล้าง OTP ทิ้ง จะได้กดขอใหม่ได้ทันที
        $pdo->prepare('UPDATE `user` SET reset_otp = NULL, otp_expires_at = NULL, otp_attempts = 0 WHERE user_id = ?')
            ->execute([$uid]);
        respond(['ok' => false, 'reason' => 'mail_failed', 'message' => 'Could not send the email: ' . $sent], 500);
    }
    respond(['ok' => true, 'email' => $email]);
}

switch ($action) {

// =====================================================
// ขั้นที่ 1 (forgot.html) : กรอกอีเมล -> ส่งรหัส
// =====================================================
case 'request':
    $email = strtolower(trim($input['email'] ?? ''));
    if ($email === '' || !filter_var($email, FILTER_VALIDATE_EMAIL)) {
        respond(['ok' => false, 'reason' => 'bad_email', 'message' => 'Please enter a valid email.'], 400);
    }
    // ตรวจก่อนว่าอีเมลนี้ลงทะเบียนไว้ในตาราง user แล้วจริง ถ้ายังไม่เคยสมัคร = ไม่ส่งรหัส
    if (!find_user($pdo, $email)) {
        respond(['ok' => false, 'reason' => 'not_found',
                 'message' => 'This email is not registered. Please sign up first.']);
    }
    // เริ่มรอบใหม่: จำอีเมลไว้ใน session, ล้างสถานะ "ผ่าน OTP" ของรอบก่อน
    $_SESSION['reset_email'] = $email;
    unset($_SESSION['reset_uid'], $_SESSION['reset_until']);
    send_otp($pdo, $email);

// =====================================================
// ขั้นที่ 2 (verify.html) : ส่งรหัสใหม่ไปอีเมลเดิม
// =====================================================
case 'resend':
    if (empty($_SESSION['reset_email'])) respond(['ok' => false, 'reason' => 'no_session'], 400);
    send_otp($pdo, $_SESSION['reset_email']);

// =====================================================
// ขั้นที่ 2 (verify.html) : ตรวจรหัส OTP
// =====================================================
case 'verify':
    if (empty($_SESSION['reset_email'])) respond(['ok' => false, 'reason' => 'no_session'], 400);
    $otp = preg_replace('/\D/', '', $input['otp'] ?? '');
    if (strlen($otp) !== 6) {
        respond(['ok' => false, 'reason' => 'missing', 'message' => 'Please enter the 6-digit code.'], 400);
    }
    $invalid = ['ok' => false, 'reason' => 'invalid',
                'message' => 'This code is invalid or has expired. Please request a new code.'];

    $user = find_user($pdo, $_SESSION['reset_email']);
    if (!$user || $user['reset_otp'] === null || $user['otp_expires_at'] < now_th()) respond($invalid);
    $uid = (int)$user['user_id'];

    if (!password_verify($otp, $user['reset_otp'])) {
        $attempts = (int)$user['otp_attempts'] + 1;
        if ($attempts >= MAX_ATTEMPTS) {
            // ผิดครบ 5 ครั้ง: ล้าง OTP ทิ้ง (เก็บ otp_expires_at ไว้ใช้นับเวลารอขอรหัสใหม่)
            $pdo->prepare('UPDATE `user` SET reset_otp = NULL, otp_attempts = ? WHERE user_id = ?')
                ->execute([MAX_ATTEMPTS, $uid]);
            respond(['ok' => false, 'reason' => 'too_many',
                     'message' => 'Too many wrong attempts. Please request a new code.']);
        }
        $pdo->prepare('UPDATE `user` SET otp_attempts = ? WHERE user_id = ?')->execute([$attempts, $uid]);
        $left = MAX_ATTEMPTS - $attempts;
        respond(['ok' => false, 'reason' => 'wrong_code', 'left' => $left,
                 'message' => "Incorrect code. $left " . ($left === 1 ? 'try' : 'tries') . ' left.']);
    }

    // ถูกต้อง: ล้าง OTP (ใช้ซ้ำไม่ได้) แล้วจำไว้ใน session ว่าผ่านแล้ว ให้ไปหน้า reset.html ได้
    $pdo->prepare('UPDATE `user` SET reset_otp = NULL, otp_expires_at = NULL, otp_attempts = 0 WHERE user_id = ?')
        ->execute([$uid]);
    $_SESSION['reset_uid']   = $uid;
    $_SESSION['reset_until'] = time() + RESET_MINUTES * 60;
    respond(['ok' => true]);

// =====================================================
// ขั้นที่ 3 (reset.html) : ตั้งรหัสผ่านใหม่
// =====================================================
case 'reset':
    $uid = verified_uid();
    if (!$uid) {
        respond(['ok' => false, 'reason' => 'not_verified',
                 'message' => 'Your session has expired. Please request a new code.'], 403);
    }
    $password = $input['password'] ?? '';
    if ($password === '') {
        respond(['ok' => false, 'reason' => 'missing', 'message' => 'Please enter a new password.'], 400);
    }
    if ($msg = password_problem($password)) {
        respond(['ok' => false, 'reason' => 'weak_password', 'message' => $msg], 400);
    }
    $pdo->prepare('UPDATE `user` SET password = ? WHERE user_id = ?')
        ->execute([password_hash($password, PASSWORD_DEFAULT), $uid]);
    // ถ้าเคยโดนล็อกเพราะใส่รหัสผิดหลายครั้ง ตั้งรหัสใหม่แล้วให้ล็อกอินได้ทันที
    @unlink(ms_login_lock_file($_SESSION['reset_email'] ?? ''));
    unset($_SESSION['reset_email'], $_SESSION['reset_uid'], $_SESSION['reset_until']);
    respond(['ok' => true]);

// =====================================================
// ทุกหน้า : ตอนนี้อยู่ขั้นไหน
// =====================================================
case 'status':
    respond(['ok' => true,
             'email'    => $_SESSION['reset_email'] ?? null,
             'verified' => verified_uid() !== null]);
}

respond(['ok' => false, 'reason' => 'bad_action'], 400);
