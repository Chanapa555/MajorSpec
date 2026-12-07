<?php
// =====================================================
// MajorSpec : ฟังก์ชันส่งอีเมลผ่าน SMTP (ใช้ไลบรารี PHPMailer ในโฟลเดอร์ PHPMailer/)
// ms_send_mail($to, $subject, $html, $text)  ส่งสำเร็จคืน true, ไม่สำเร็จคืนข้อความ error
// =====================================================
require_once __DIR__ . '/PHPMailer/Exception.php';
require_once __DIR__ . '/PHPMailer/PHPMailer.php';
require_once __DIR__ . '/PHPMailer/SMTP.php';

use PHPMailer\PHPMailer\PHPMailer;
use PHPMailer\PHPMailer\Exception as MailException;

function ms_mail_config() {
    return require __DIR__ . '/mail_config.php';
}

function ms_mail_ready() {
    $c = ms_mail_config();
    return $c['password'] !== '' && $c['username'] !== 'yourgroup@gmail.com';
}

function ms_send_mail($to, $subject, $html, $text) {
    $c = ms_mail_config();
    $mail = new PHPMailer(true);
    try {
        $mail->isSMTP();
        $mail->Host       = $c['host'];
        $mail->Port       = $c['port'];
        $mail->SMTPAuth   = true;
        $mail->Username   = $c['username'];
        $mail->Password   = $c['password'];
        if ($c['secure'] === 'tls') {
            $mail->SMTPSecure = PHPMailer::ENCRYPTION_STARTTLS;
        } else {
            $mail->SMTPSecure = '';
            $mail->SMTPAutoTLS = false;
        }
        $mail->CharSet = 'UTF-8';
        $mail->setFrom($c['username'], $c['from_name']);
        $mail->addAddress($to);
        $mail->isHTML(true);
        $mail->Subject = $subject;
        $mail->Body    = $html;
        $mail->AltBody = $text;
        $mail->send();
        return true;
    } catch (MailException $e) {
        return $mail->ErrorInfo ?: $e->getMessage();
    }
}
