-- =====================================================
-- MajorSpec : ตาราง UserData / UserData_Year / UserData_Brand (ขั้นที่ 2)
-- เก็บสิ่งที่ผู้ใช้เลือกในหน้า Find Your Perfect Notebook
-- วิธีใช้: phpMyAdmin > คลิก majorspec ทางซ้าย > แถบ Import > เลือกไฟล์นี้ > Import
-- ต้อง Import ไฟล์ขั้นที่ 1 (major, course, majorcourse) ก่อน
-- รันซ้ำได้ (จะลบ 3 ตารางนี้แล้วสร้างใหม่) ตาราง user / major / course / majorcourse ไม่ถูกแตะ
-- =====================================================

USE majorspec;
SET NAMES utf8mb4;

DROP TABLE IF EXISTS UserData_Year;
DROP TABLE IF EXISTS UserData_Brand;
DROP TABLE IF EXISTS UserData;

-- ---------- 1) UserData : การค้นหา 1 ครั้ง ----------
-- FD: userdata_id -> {user_id, major_id, price_min, price_max, searched_at}
-- ไม่เก็บ faculty เพราะ major_id -> faculty อยู่ในตาราง major แล้ว
-- price_min / price_max เป็น NULL ได้ (ผู้ใช้ไม่กรองช่วงราคา)
-- searched_at ใส่วันเวลาที่ค้นหาให้อัตโนมัติ ไม่ต้องส่งค่ามาเอง
CREATE TABLE UserData (
  userdata_id INT      NOT NULL AUTO_INCREMENT,
  user_id     INT      NOT NULL,
  major_id    INT      NOT NULL,
  price_min   INT      NULL,
  price_max   INT      NULL,
  searched_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (userdata_id),
  FOREIGN KEY (user_id)  REFERENCES `user`(user_id) ON DELETE CASCADE,
  FOREIGN KEY (major_id) REFERENCES major(major_id),
  CHECK (price_min IS NULL OR price_max IS NULL OR price_min <= price_max)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------- 2) UserData_Year : ชั้นปีที่ติ๊ก (เลือกได้หลายปี) ----------
-- PK = (userdata_id, yeardata)  ไม่มี FD อื่น (all-key)
CREATE TABLE UserData_Year (
  userdata_id INT     NOT NULL,
  yeardata    TINYINT NOT NULL,
  PRIMARY KEY (userdata_id, yeardata),
  FOREIGN KEY (userdata_id) REFERENCES UserData(userdata_id) ON DELETE CASCADE,
  CHECK (yeardata BETWEEN 1 AND 4)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------- 3) UserData_Brand : แบรนด์ที่ติ๊ก (เลือกได้หลายแบรนด์) ----------
-- PK = (userdata_id, nb_branddata)  ไม่มี FD อื่น (all-key)
CREATE TABLE UserData_Brand (
  userdata_id INT         NOT NULL,
  nb_branddata VARCHAR(20) NOT NULL,
  PRIMARY KEY (userdata_id, nb_branddata),
  FOREIGN KEY (userdata_id) REFERENCES UserData(userdata_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
