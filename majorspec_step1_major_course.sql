-- =====================================================
-- MajorSpec : ตาราง Major / Course / MajorCourse (ขั้นที่ 1)
-- วิธีใช้: phpMyAdmin > คลิก majorspec ทางซ้าย > แถบ Import > เลือกไฟล์นี้ > Import
-- รันซ้ำได้ (จะลบ 3 ตารางนี้แล้วสร้างใหม่) ตาราง user จะไม่ถูกแตะ
-- =====================================================

USE majorspec;
SET NAMES utf8mb4;

DROP TABLE IF EXISTS MajorCourse;
DROP TABLE IF EXISTS Course;
DROP TABLE IF EXISTS Major;

-- ---------- 1) Major : major_id -> {major_name, faculty} ----------
CREATE TABLE Major (
  major_id    INT          NOT NULL AUTO_INCREMENT,
  major_name  VARCHAR(100) NOT NULL,
  faculty     VARCHAR(100) NOT NULL,
  PRIMARY KEY (major_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------- 2) Course : course_code -> course_name ----------
-- course_code เป็น CHAR(8) ไม่ใช่ INT เพราะรหัสวิชาขึ้นต้นด้วย 0 (INT จะตัด 0 ทิ้ง)
CREATE TABLE Course (
  course_code CHAR(8)      NOT NULL,
  course_name VARCHAR(100) NOT NULL,
  PRIMARY KEY (course_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------- 3) MajorCourse : {major_id, course_code} -> year ----------
CREATE TABLE MajorCourse (
  major_id    INT     NOT NULL,
  course_code CHAR(8) NOT NULL,
  year        TINYINT NOT NULL,
  PRIMARY KEY (major_id, course_code),
  FOREIGN KEY (major_id)    REFERENCES Major(major_id),
  FOREIGN KEY (course_code) REFERENCES Course(course_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ===================== ข้อมูล =====================

INSERT INTO Major (major_id, major_name, faculty) VALUES
  (1, 'วิศวกรรมไฟฟ้า', 'วิศวกรรมศาสตร์'),
  (2, 'วิศวกรรมอิเล็กทรอนิกส์', 'วิศวกรรมศาสตร์'),
  (3, 'ศิลปกรรม มีเดียอาตส์และอิลลัสเตชันอาร์ต', 'สถาปัตยกรรม'),
  (4, 'สถาปัตยกรรมภายใน', 'สถาปัตยกรรม'),
  (5, 'เทคโนโลยีสารสนเทศ', 'เทคโนโลยีสารสนเทศ'),
  (6, 'วิทยาการข้อมูลและการวิเคราะห์เชิงธุรกิจ', 'เทคโนโลยีสารสนเทศ');

INSERT INTO Course (course_code, course_name) VALUES
  ('01006050', 'COMPUTER ALGORITHM, CODING AND NETWORK'),
  ('01006051', 'DRAWING AND COMPUTER AIDED DRAWING FOR ENGINEERING'),
  ('01026211', 'ENGINEERING ELECTRONICS'),
  ('01026215', 'ELECTRICAL ENGINEERING LABORATORY 2'),
  ('01026306', 'ILLUMINATION ENGINEERING'),
  ('01026312', 'CONTROL SYSTEMS'),
  ('01026313', 'ELECTRICAL SYSTEMS DESIGN'),
  ('01026326', 'ELECTRICAL MACHINES, DRIVES AND SYSTEMS'),
  ('90642118', 'APPLICATION SOFTWARE FOR BUSINESS'),
  ('01046704', 'ELECTRIC CIRCUIT ANALYSIS'),
  ('01046701', 'ENGINEERING MATHEMATICS 4'),
  ('01046715', 'ELECTRIC LABORATORY 2'),
  ('01046719', 'SIGNALS AND SYSTEMS'),
  ('01046717', 'DIGITAL INTEGRATED CIRCUITS'),
  ('02386011', 'THREE-DIMENSIONAL ART 1'),
  ('02386015', 'ILLUSTRATION ART 1'),
  ('02386021', 'MEDIA ART 3'),
  ('02386013', 'THREE-DIMENSIONAL ART 3'),
  ('02236424', 'COMPUTER AIDED DRAFTING DESIGN FOR INTERIOR ARCHITECTURE'),
  ('02236238', 'INTERIOR ARCHITECTURE DESIGN 5'),
  ('02236316', 'FURNITURE DESIGN AND WORKSHOP 1'),
  ('06016402', 'INFORMATION TECHNOLOGY FUNDAMENTALS'),
  ('06016411', 'INTRODUCTION TO COMPUTER SYSTEMS'),
  ('06016408', 'OBJECT-ORIENTED PROGRAMMING'),
  ('06016403', 'MULTIMEDIA TECHNOLOGY'),
  ('06066300', 'DATABASE SYSTEM CONCEPTS'),
  ('06066302', 'FOUNDATION WEB PROGRAMMING'),
  ('06016425', 'VISUAL DESIGN FUNDAMENTALS FOR INTERACTIVE MEDIA'),
  ('06016418', 'SERVER-SIDE WEB DEVELOPMENT'),
  ('06016426', 'COMPUTER GRAPHICS AND ANIMATION'),
  ('06016427', 'INTRODUCTION TO GAME DESIGN AND DEVELOPMENT'),
  ('06066303', 'PROBLEM SOLVING AND COMPUTER PROGRAMMING'),
  ('06026206', 'DATA ANALYTICS AND PROGRAMMING'),
  ('06026211', 'APPLIED MACHINE LEARNING'),
  ('06026212', 'DATA WAREHOUSING');

INSERT INTO MajorCourse (major_id, course_code, year) VALUES
  (1, '01006050', 1),   -- วิศวกรรมไฟฟ้า ปี 1
  (1, '01006051', 2),   -- วิศวกรรมไฟฟ้า ปี 2
  (1, '01026211', 2),   -- วิศวกรรมไฟฟ้า ปี 2
  (1, '01026215', 2),   -- วิศวกรรมไฟฟ้า ปี 2
  (1, '01026306', 3),   -- วิศวกรรมไฟฟ้า ปี 3
  (1, '01026312', 3),   -- วิศวกรรมไฟฟ้า ปี 3
  (1, '01026313', 3),   -- วิศวกรรมไฟฟ้า ปี 3
  (1, '01026326', 3),   -- วิศวกรรมไฟฟ้า ปี 3
  (1, '90642118', 3),   -- วิศวกรรมไฟฟ้า ปี 3
  (2, '01046704', 2),   -- วิศวกรรมอิเล็กทรอนิกส์ ปี 2
  (2, '01046701', 2),   -- วิศวกรรมอิเล็กทรอนิกส์ ปี 2
  (2, '01046715', 2),   -- วิศวกรรมอิเล็กทรอนิกส์ ปี 2
  (2, '01046719', 3),   -- วิศวกรรมอิเล็กทรอนิกส์ ปี 3
  (2, '01046717', 3),   -- วิศวกรรมอิเล็กทรอนิกส์ ปี 3
  (3, '02386011', 2),   -- ศิลปกรรม มีเดียอาตส์และอิลลัสเตชันอาร์ต ปี 2
  (3, '02386015', 2),   -- ศิลปกรรม มีเดียอาตส์และอิลลัสเตชันอาร์ต ปี 2
  (3, '02386021', 3),   -- ศิลปกรรม มีเดียอาตส์และอิลลัสเตชันอาร์ต ปี 3
  (3, '02386013', 3),   -- ศิลปกรรม มีเดียอาตส์และอิลลัสเตชันอาร์ต ปี 3
  (4, '02236424', 2),   -- สถาปัตยกรรมภายใน ปี 2
  (4, '02236238', 3),   -- สถาปัตยกรรมภายใน ปี 3
  (4, '02236316', 3),   -- สถาปัตยกรรมภายใน ปี 3
  (5, '06016402', 1),   -- เทคโนโลยีสารสนเทศ ปี 1
  (5, '06016411', 1),   -- เทคโนโลยีสารสนเทศ ปี 1
  (5, '06016408', 1),   -- เทคโนโลยีสารสนเทศ ปี 1
  (5, '06016403', 2),   -- เทคโนโลยีสารสนเทศ ปี 2
  (5, '06066300', 2),   -- เทคโนโลยีสารสนเทศ ปี 2
  (5, '06066302', 2),   -- เทคโนโลยีสารสนเทศ ปี 2
  (5, '06016425', 2),   -- เทคโนโลยีสารสนเทศ ปี 2
  (5, '06016418', 3),   -- เทคโนโลยีสารสนเทศ ปี 3
  (5, '06016426', 3),   -- เทคโนโลยีสารสนเทศ ปี 3
  (5, '06016427', 3),   -- เทคโนโลยีสารสนเทศ ปี 3
  (6, '06066303', 1),   -- วิทยาการข้อมูลและการวิเคราะห์เชิงธุรกิจ ปี 1
  (6, '06026206', 2),   -- วิทยาการข้อมูลและการวิเคราะห์เชิงธุรกิจ ปี 2
  (6, '06066300', 2),   -- วิทยาการข้อมูลและการวิเคราะห์เชิงธุรกิจ ปี 2
  (6, '06026211', 3),   -- วิทยาการข้อมูลและการวิเคราะห์เชิงธุรกิจ ปี 3
  (6, '06026212', 3);   -- วิทยาการข้อมูลและการวิเคราะห์เชิงธุรกิจ ปี 3
