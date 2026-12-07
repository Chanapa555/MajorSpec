-- =====================================================
-- MajorSpec step 5 : ลืมรหัสผ่าน (ส่งรหัส OTP ทางอีเมล)
-- วิธีใช้: phpMyAdmin > เลือกดาต้าเบส majorspec > แท็บ SQL > วางทั้งหมด > Go
--
-- เพิ่ม 3 attribute ในตาราง user (ไม่เพิ่มตาราง ยังเป็น 15 ตารางเท่าเดิม)
--   reset_otp      : รหัส OTP 6 หลัก เก็บแบบ hash (bcrypt) เหมือน password, NULL = ไม่มีคำขอรีเซ็ต
--   otp_expires_at : วันเวลาที่ OTP หมดอายุ (ขอแล้ว + 10 นาที)
--   otp_attempts   : จำนวนครั้งที่กรอก OTP ผิด (ผิดครบ 5 ครั้ง ล้าง OTP ทิ้ง)
-- FD: user_id -> name, email, password, reset_otp, otp_expires_at, otp_attempts  (ยังอยู่ใน BCNF)
-- =====================================================
USE majorspec;

-- ถ้าเคยรันไฟล์แบบตาราง PasswordReset ไปแล้ว บรรทัดนี้จะลบทิ้งให้ (ถ้าไม่เคยก็ไม่มีผลอะไร)
DROP TABLE IF EXISTS PasswordReset;

ALTER TABLE `user`
  ADD COLUMN IF NOT EXISTS reset_otp      VARCHAR(255) NULL,
  ADD COLUMN IF NOT EXISTS otp_expires_at DATETIME     NULL,
  ADD COLUMN IF NOT EXISTS otp_attempts   TINYINT      NOT NULL DEFAULT 0 CHECK (otp_attempts BETWEEN 0 AND 5);
