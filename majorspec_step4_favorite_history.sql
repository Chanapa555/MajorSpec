-- =====================================================
-- MajorSpec : ตาราง Favorite และ ViewHistory (ขั้นที่ 4)
-- อิงตาม Relational Model:
--   Favorite    (user_id PK/FK, nb_id PK/FK, saved_at)
--   ViewHistory (user_id PK/FK, nb_id PK/FK, viewed_at PK)
-- วิธีใช้: phpMyAdmin > คลิก majorspec > แถบ Import > เลือกไฟล์นี้ > Import
-- ต้องมีตาราง user และ Notebook แล้ว
-- รันซ้ำได้ (ลบ 2 ตารางนี้แล้วสร้างใหม่ ข้อมูลในสองตารางนี้จะหายด้วย) ตารางอื่นไม่ถูกแตะ
-- =====================================================

USE majorspec;
SET NAMES utf8mb4;

DROP TABLE IF EXISTS Favorite;
DROP TABLE IF EXISTS ViewHistory;

-- ---------- 1) Favorite : โน้ตบุ๊กที่ผู้ใช้กดหัวใจเก็บไว้ ----------
-- PK = (user_id, nb_id)  ผู้ใช้ 1 คน กดถูกใจเครื่องเดิมได้ครั้งเดียว (กดซ้ำ = ยกเลิก)
-- FD: (user_id, nb_id) -> saved_at
-- ถ้าลบผู้ใช้หรือลบโน้ตบุ๊ก รายการโปรดที่เกี่ยวข้องจะถูกลบตาม (ON DELETE CASCADE)
CREATE TABLE Favorite (
  user_id  INT      NOT NULL,
  nb_id    INT      NOT NULL,
  saved_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (user_id, nb_id),
  FOREIGN KEY (user_id) REFERENCES `user`(user_id)  ON DELETE CASCADE,
  FOREIGN KEY (nb_id)   REFERENCES Notebook(nb_id)  ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------- 2) ViewHistory : ประวัติการกดดูรายละเอียดโน้ตบุ๊ก ----------
-- PK = (user_id, nb_id, viewed_at)  ดูเครื่องเดิมได้หลายครั้ง แยกกันด้วยเวลาที่ดู
-- all-key (ทุกคอลัมน์เป็นส่วนของ PK) จึงไม่มี FD อื่น
CREATE TABLE ViewHistory (
  user_id   INT      NOT NULL,
  nb_id     INT      NOT NULL,
  viewed_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (user_id, nb_id, viewed_at),
  FOREIGN KEY (user_id) REFERENCES `user`(user_id)  ON DELETE CASCADE,
  FOREIGN KEY (nb_id)   REFERENCES Notebook(nb_id)  ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- index ช่วยให้หน้า History ดึง "ดูล่าสุดก่อน" ของผู้ใช้แต่ละคนได้เร็ว
CREATE INDEX idx_viewhistory_user_time ON ViewHistory (user_id, viewed_at);
