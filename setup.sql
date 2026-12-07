-- ===== MajorSpec: สร้างดาต้าเบสและตาราง user =====
-- วิธีใช้: เปิด phpMyAdmin > แท็บ SQL > วางทั้งหมดนี้ > กด Go

CREATE DATABASE IF NOT EXISTS majorspec
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

USE majorspec;

CREATE TABLE IF NOT EXISTS `user` (
  user_id   INT AUTO_INCREMENT PRIMARY KEY,
  name      VARCHAR(100) NOT NULL,
  email     VARCHAR(255) NOT NULL UNIQUE,
  password  VARCHAR(255) NOT NULL          -- เก็บรหัสที่เข้ารหัสแล้ว (hash) ยาว ~60 ตัว
);

-- ถ้ามีตาราง user อยู่แล้วแต่ยังไม่มีคอลัมน์ name ให้รันบรรทัดนี้แทน:
-- ALTER TABLE `user` ADD COLUMN name VARCHAR(100) NOT NULL AFTER user_id;
-- ถ้าคอลัมน์ password สั้นกว่า 255 ให้รัน:
-- ALTER TABLE `user` MODIFY password VARCHAR(255) NOT NULL;
