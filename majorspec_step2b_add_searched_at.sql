-- =====================================================
-- MajorSpec : เพิ่มคอลัมน์ searched_at ในตาราง UserData
-- ใช้ไฟล์นี้ถ้า Import ไฟล์ step2 อันเก่าไปแล้ว (ข้อมูลเดิมในตารางไม่หาย)
-- วิธีใช้: phpMyAdmin > คลิก majorspec > แถบ Import > เลือกไฟล์นี้ > Import
-- =====================================================

USE majorspec;

ALTER TABLE UserData
  ADD COLUMN searched_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP AFTER price_max;
