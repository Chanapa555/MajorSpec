-- =====================================================
-- MajorSpec : ชุดเต็ม (ขั้นที่ 3+4) CPU / GPU / Notebook / Program / MatchingCourse / MatchingNotebook
-- วิธีใช้: phpMyAdmin > คลิก majorspec ทางซ้าย > แถบ Import > เลือกไฟล์นี้ > Import  (ไฟล์เดียวจบ)
-- ต้อง Import ขั้นที่ 1 (major, course, majorcourse) มาก่อนแล้ว
-- ไฟล์นี้ใช้แทน step3_program.sql, step3b_fix_gpu.sql และ step4_notebook.sql (ไม่ต้อง import ไฟล์เก่าแล้ว)
-- รันซ้ำได้ ตาราง user / major / course / majorcourse / userdata ไม่ถูกแตะ
--
-- หน่วย (ทุกค่าเทียบกันตรงๆ ได้)
--   RAM / VRAM / ความจุ SSD / diskspace = MB   (1 GB = 1024 MB, 1 TB = 1024 GB)
--   CPU = จำนวนคอร์   จอ = ความละเอียด กว้างxสูง
--   NULL ในตาราง Program = ผู้ผลิตไม่ได้กำหนด (ไม่นำมาคิด level)
--
-- กติกา level (0-3 ดาว) ของโน้ตบุ๊ก 1 เครื่อง กับโปรแกรม 1 ตัว
--   0 = ไม่ผ่านค่า _min อย่างน้อย 1 ข้อ (รันไม่ได้)
--   1 = ผ่าน _min ครบ แต่ไม่ผ่าน _rec สักข้อ
--   2 = ผ่าน _min ครบ และผ่าน _rec บางข้อ
--   3 = ผ่าน _min ครบ และผ่าน _rec ทุกข้อที่ระบุ (หรือโปรแกรมไม่ได้ระบุ _rec เลย)
-- =====================================================

USE majorspec;
SET NAMES utf8mb4;

-- ลบตารางเดิม (ปิดเช็ค FK ชั่วคราว จะได้ลบได้ไม่ติดลำดับ)
SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS MatchingNotebook;
DROP TABLE IF EXISTS MatchingCourse;
DROP TABLE IF EXISTS Notebook;
DROP TABLE IF EXISTS CPU;
DROP TABLE IF EXISTS GPU;
DROP TABLE IF EXISTS Program;
SET FOREIGN_KEY_CHECKS = 1;

-- ---------- 1) CPU ----------
-- FD: nb_cpu -> nb_cpu_cores
CREATE TABLE CPU (
  nb_cpu       VARCHAR(50) NOT NULL,
  nb_cpu_cores TINYINT     NOT NULL,
  PRIMARY KEY (nb_cpu),
  CHECK (nb_cpu_cores > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------- 2) GPU ----------
-- FD: nb_gpu -> nb_gpu_vram   (ชื่อการ์ดจอใส่ขนาด VRAM ไว้ในชื่อ เพราะรุ่นเดียวกันมีหลาย VRAM)
-- nb_gpu_vram = 0 คือการ์ดจอออนบอร์ด (ไม่มี VRAM แยก)
CREATE TABLE GPU (
  nb_gpu      VARCHAR(50) NOT NULL,
  nb_gpu_vram INT         NOT NULL DEFAULT 0,
  PRIMARY KEY (nb_gpu),
  CHECK (nb_gpu_vram >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------- 3) Notebook ----------
-- FD: nb_id -> {nb_brand, nb_model, nb_price, nb_cpu, nb_gpu, nb_ram, nb_display, nb_ssd, nb_image}
-- nb_image = ชื่อไฟล์รูปในโฟลเดอร์ images/notebooks/
CREATE TABLE Notebook (
  nb_id      INT          NOT NULL AUTO_INCREMENT,
  nb_brand   VARCHAR(20)  NOT NULL,
  nb_model   VARCHAR(100) NOT NULL,
  nb_price   INT          NOT NULL,
  nb_cpu     VARCHAR(50)  NOT NULL,
  nb_gpu     VARCHAR(50)  NOT NULL,
  nb_ram     INT          NOT NULL,
  nb_display VARCHAR(60)  NOT NULL,
  nb_ssd     INT          NOT NULL,
  nb_image   VARCHAR(100) NULL,
  PRIMARY KEY (nb_id),
  FOREIGN KEY (nb_cpu) REFERENCES CPU(nb_cpu),
  FOREIGN KEY (nb_gpu) REFERENCES GPU(nb_gpu),
  CHECK (nb_price > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------- 4) Program ----------
-- FD: pg_id -> attribute อื่นทั้งหมด   และ  pg_name -> pg_id (candidate key)
-- pg_image = ชื่อไฟล์โลโก้ในโฟลเดอร์ images/programs/
CREATE TABLE Program (
  pg_id            INT          NOT NULL AUTO_INCREMENT,
  pg_name          VARCHAR(50)  NOT NULL UNIQUE,
  pg_ram_min       INT          NOT NULL,
  pg_ram_rec       INT          NULL,
  pg_cpu_min       TINYINT      NULL,
  pg_cpu_rec       TINYINT      NULL,
  pg_gpu_min       INT          NULL,
  pg_gpu_rec       INT          NULL,
  pg_display_min   VARCHAR(20)  NULL,
  pg_display_rec   VARCHAR(20)  NULL,
  pg_diskspace_min INT          NULL,
  pg_diskspace_rec INT          NULL,
  pg_image         VARCHAR(100) NULL,
  PRIMARY KEY (pg_id),
  CHECK (pg_ram_rec       IS NULL OR pg_ram_rec >= pg_ram_min),
  CHECK (pg_cpu_rec       IS NULL OR pg_cpu_min IS NULL OR pg_cpu_rec >= pg_cpu_min),
  CHECK (pg_gpu_rec       IS NULL OR pg_gpu_min IS NULL OR pg_gpu_rec >= pg_gpu_min),
  CHECK (pg_diskspace_rec IS NULL OR pg_diskspace_min IS NULL OR pg_diskspace_rec >= pg_diskspace_min)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------- 5) MatchingCourse : วิชาไหน (ของสาขาไหน) ใช้โปรแกรมอะไร ----------
-- PK = (major_id, course_code, pg_id)  all-key
-- (major_id, course_code) อ้างอิง MajorCourse เพื่อให้ใส่ได้เฉพาะวิชาที่อยู่ในสาขานั้นจริง
CREATE TABLE MatchingCourse (
  major_id    INT     NOT NULL,
  course_code CHAR(8) NOT NULL,
  pg_id       INT     NOT NULL,
  PRIMARY KEY (major_id, course_code, pg_id),
  FOREIGN KEY (major_id, course_code) REFERENCES MajorCourse(major_id, course_code) ON DELETE CASCADE,
  FOREIGN KEY (pg_id) REFERENCES Program(pg_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------- 6) MatchingNotebook : โน้ตบุ๊กแต่ละเครื่องรันแต่ละโปรแกรมได้กี่ดาว ----------
-- FD: (nb_id, pg_id) -> level
CREATE TABLE MatchingNotebook (
  nb_id INT     NOT NULL,
  pg_id INT     NOT NULL,
  level TINYINT NOT NULL,
  PRIMARY KEY (nb_id, pg_id),
  FOREIGN KEY (nb_id) REFERENCES Notebook(nb_id) ON DELETE CASCADE,
  FOREIGN KEY (pg_id) REFERENCES Program(pg_id) ON DELETE CASCADE,
  CHECK (level BETWEEN 0 AND 3)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =====================================================
-- ข้อมูล
-- =====================================================

INSERT INTO CPU (nb_cpu, nb_cpu_cores) VALUES
  ('Intel Core Ultra 5 225H', 14),
  ('Intel Core 5 210H', 8),
  ('Intel Core i7-14650HX', 16),
  ('Intel Core Ultra 5 125H', 14),
  ('Intel Core i5-13450HX', 10),
  ('AMD Ryzen 7 8845HS', 8),
  ('Intel Core i7-14700HX', 20),
  ('AMD Ryzen 7 7445HS', 6),
  ('Intel Core i5-1335U', 10),
  ('Intel Core i7-13700HX', 16);

INSERT INTO GPU (nb_gpu, nb_gpu_vram) VALUES
  ('Intel Arc Graphics', 0),
  ('NVIDIA GeForce RTX 4050 6GB', 6144),
  ('NVIDIA GeForce RTX 4060 8GB', 8192),
  ('Intel Graphics', 0),
  ('NVIDIA GeForce RTX 3050 6GB', 6144),
  ('Intel Iris Xe', 0);

INSERT INTO Notebook
  (nb_id, nb_brand, nb_model, nb_price, nb_cpu, nb_gpu, nb_ram, nb_display, nb_ssd, nb_image)
VALUES
  ( 1, 'ASUS', 'Vivobook 14 X1407CA-LY544WA', 24990, 'Intel Core Ultra 5 225H', 'Intel Arc Graphics', 16384, '14" WUXGA (1920x1200) IPS 60Hz', 524288, 'nb01.webp'),
  ( 2, 'ASUS', 'TUF Gaming F16 FX607VU-RL034W', 36990, 'Intel Core 5 210H', 'NVIDIA GeForce RTX 4050 6GB', 16384, '16" WUXGA (1920x1200) IPS 144Hz', 524288, 'nb02.jpg'),
  ( 3, 'ASUS', 'ROG Strix G16 G614JVR', 52990, 'Intel Core i7-14650HX', 'NVIDIA GeForce RTX 4060 8GB', 32768, '16" QHD+ (2560x1600) IPS 240Hz', 1048576, 'nb03.png'),
  ( 4, 'Lenovo', 'IdeaPad Slim 5 14IMH9 (83DA0090TA)', 25990, 'Intel Core Ultra 5 125H', 'Intel Arc Graphics', 16384, '14" WUXGA (1920x1200) IPS 60Hz', 524288, 'nb04.jpg'),
  ( 5, 'Lenovo', 'LOQ 15IRX9 (83DV00LETA)', 32990, 'Intel Core i5-13450HX', 'NVIDIA GeForce RTX 4050 6GB', 24576, '15.6" FHD (1920x1080) IPS 144Hz', 524288, 'nb05.jpg'),
  ( 6, 'Lenovo', 'Legion Pro 5 16IRX9 (83DF0048TA)', 49990, 'Intel Core i7-14650HX', 'NVIDIA GeForce RTX 4060 8GB', 32768, '16" WQXGA (2560x1600) IPS 240Hz', 1048576, 'nb06.jpg'),
  ( 7, 'Acer', 'Aspire Lite 16 AL16-71P-506A', 24990, 'Intel Core Ultra 5 125H', 'Intel Arc Graphics', 16384, '16" WUXGA (1920x1200) IPS 120Hz', 524288, 'nb07.jpg'),
  ( 8, 'Acer', 'Nitro V 16 ANV16-41', 32990, 'AMD Ryzen 7 8845HS', 'NVIDIA GeForce RTX 4050 6GB', 16384, '16" WUXGA (1920x1200) IPS 165Hz', 524288, 'nb08.jpg'),
  ( 9, 'Acer', 'Predator Helios Neo 16 PHN16-72-72FG', 46990, 'Intel Core i7-14700HX', 'NVIDIA GeForce RTX 4060 8GB', 16384, '16" WQXGA (2560x1600) IPS 165Hz', 524288, 'nb09.jpg'),
  (10, 'HP', 'OmniBook 3 14-hu0038TU', 29590, 'Intel Core 5 210H', 'Intel Graphics', 16384, '14" WUXGA (1920x1200) OLED', 524288, 'nb10.webp'),
  (11, 'HP', 'Victus 15-fb3271AX', 29990, 'AMD Ryzen 7 7445HS', 'NVIDIA GeForce RTX 3050 6GB', 16384, '15.6" FHD (1920x1080) IPS 144Hz', 524288, 'nb11.jpg'),
  (12, 'HP', 'OMEN 16-wf1148TX', 48990, 'Intel Core i7-14700HX', 'NVIDIA GeForce RTX 4060 8GB', 32768, '16.1" QHD (2560x1440) IPS 240Hz', 1048576, 'nb12.jpg'),
  (13, 'Dell', 'Inspiron 15 3530', 23990, 'Intel Core i5-1335U', 'Intel Iris Xe', 16384, '15.6" FHD (1920x1080) IPS 120Hz', 524288, 'nb13.jpeg'),
  (14, 'Dell', 'G15 5530 (OIP5530300201G)', 33990, 'Intel Core i5-13450HX', 'NVIDIA GeForce RTX 4050 6GB', 16384, '15.6" FHD (1920x1080) IPS 165Hz', 524288, 'nb14.avif'),
  (15, 'Dell', 'G16 7630 (OIP7630300801G)', 49990, 'Intel Core i7-13700HX', 'NVIDIA GeForce RTX 4060 8GB', 32768, '16" QHD+ (2560x1600) IPS 240Hz', 1048576, 'nb15.jpg');

INSERT INTO Program
  (pg_id, pg_name, pg_ram_min, pg_ram_rec, pg_cpu_min, pg_cpu_rec, pg_gpu_min, pg_gpu_rec,
   pg_display_min, pg_display_rec, pg_diskspace_min, pg_diskspace_rec, pg_image)
VALUES
  ( 1, 'MATLAB', 8192, 16384, NULL, 4, NULL, 2048, NULL, NULL, 4710, 5120, 'matlab.png'),   -- R2026b
  ( 2, 'Power BI', 2048, 4096, NULL, NULL, NULL, NULL, '1440x900', NULL, 2048, NULL, 'powerbi.webp'),   -- Desktop [ค่าจากข้อมูลกลุ่ม: disk]
  ( 3, 'RStudio', 2048, 8192, NULL, NULL, NULL, NULL, NULL, NULL, 500, NULL, 'rstudio.webp'),   -- Desktop [ค่าจากข้อมูลกลุ่ม: disk, ram]
  ( 4, 'SPSS', 4096, 8192, NULL, NULL, NULL, NULL, '1024x768', NULL, 4096, NULL, 'spss.webp'),   -- Statistics 31
  ( 5, 'Plexim', 2048, 4096, 2, NULL, NULL, NULL, NULL, NULL, 1024, NULL, 'plexim.webp'),   -- PLECS Standalone [ค่าจากข้อมูลกลุ่ม: cpu, disk, ram]
  ( 6, 'DIALux', 4096, 8192, NULL, 4, NULL, 2048, '1920x1080', NULL, 1536, NULL, 'dialux.webp'),   -- evo [ค่าจากข้อมูลกลุ่ม: disk]
  ( 7, 'AutoCAD', 8192, 32768, NULL, NULL, 2048, 8192, '1920x1080', '3840x2160', 10240, NULL, 'autocad.webp'),   -- 2026
  ( 8, 'Proteus', 8192, 16384, NULL, 4, NULL, NULL, NULL, NULL, 1024, NULL, 'proteus.webp'),   -- Design Suite [ค่าจากข้อมูลกลุ่ม: disk]
  ( 9, 'LTspice', 1024, 4096, NULL, NULL, NULL, NULL, NULL, NULL, 500, NULL, 'ltspice.webp'),   -- 24 [ค่าจากข้อมูลกลุ่ม: disk, ram]
  (10, 'Logisim', 512, 2048, NULL, NULL, NULL, NULL, NULL, NULL, 100, NULL, 'logisim.webp'),   -- evolution [ค่าจากข้อมูลกลุ่ม: disk, ram]
  (11, 'Blender', 8192, 32768, 4, 8, 2048, 8192, NULL, '1920x1080', 1024, 5120, 'blender.webp'),   -- 4.x [ค่าจากข้อมูลกลุ่ม: disk]
  (12, 'SketchUp', 8192, NULL, NULL, NULL, 1024, 8192, NULL, NULL, 6144, NULL, 'sketchup.webp'),   -- 2026 [ค่าจากข้อมูลกลุ่ม: gpu]
  (13, 'Adobe Illustrator', 8192, 16384, 2, NULL, NULL, 4096, '1024x768', '1920x1080', 3072, NULL, 'adobeillustrator.webp'),   -- 2025
  (14, 'TouchDesigner', 4096, 8192, 2, NULL, 4096, 8192, NULL, NULL, 1024, NULL, 'touchdesigner.webp'),   -- 2025 [ค่าจากข้อมูลกลุ่ม: cpu, disk, ram]
  (15, 'Resolume Arena', 8192, 16384, NULL, 6, NULL, NULL, NULL, NULL, 2048, NULL, 'resolumearena.webp'),   -- 7 [ค่าจากข้อมูลกลุ่ม: disk]
  (16, '3ds Max', 4096, 8192, 2, NULL, NULL, NULL, NULL, NULL, 9216, NULL, '3dsmax.webp'),   -- 2026
  (17, 'D5 Render', 16384, 32768, NULL, 4, 4096, 12288, NULL, NULL, NULL, NULL, 'd5render.webp'),   -- 2.x
  (18, 'Unity', 8192, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 10240, 25600, 'unity.webp'),   -- 6 [ค่าจากข้อมูลกลุ่ม: disk]
  (19, 'Maya', 8192, 16384, 2, NULL, NULL, NULL, NULL, NULL, 7168, NULL, 'maya.webp'),   -- 2026
  (20, 'Figma', 4096, 8192, 2, NULL, NULL, NULL, NULL, NULL, 200, NULL, 'figma.webp'),   -- Desktop/Web [ค่าจากข้อมูลกลุ่ม: cpu, disk, ram]
  (21, 'Adobe Photoshop', 8192, 16384, 2, NULL, 1536, 4096, '1280x800', '1920x1080', 20480, 102400, 'adobephotoshop.webp'),   -- 2025
  (22, 'Python', 2048, 4096, 2, NULL, NULL, NULL, NULL, NULL, 500, 5120, 'python.webp'),   -- 3.x [ค่าจากข้อมูลกลุ่ม: cpu, disk, ram]
  (23, 'VS Code', 1024, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 500, NULL, 'vscode.webp'),   -- 1.x
  (24, 'PyCharm', 8192, NULL, 4, NULL, NULL, NULL, '1280x720', NULL, 10240, NULL, 'pycharm.webp'),   -- 2025
  (25, 'Apache NetBeans', 2048, 4096, 2, NULL, NULL, NULL, NULL, NULL, 1024, NULL, 'apachenetbeans.webp'),   -- 25 [ค่าจากข้อมูลกลุ่ม: cpu, disk, ram]
  (26, 'MySQL', 4096, 8192, NULL, NULL, NULL, NULL, NULL, NULL, 2048, 4096, 'mysql.webp'),   -- 8.4 [ค่าจากข้อมูลกลุ่ม: disk, ram]
  (27, 'PostgreSQL', 2048, 8192, NULL, NULL, NULL, NULL, NULL, NULL, 500, NULL, 'postgresql.webp'),   -- 17 [ค่าจากข้อมูลกลุ่ม: disk, ram]
  (28, 'Docker', 8192, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 4096, NULL, 'docker.webp');   -- Desktop [ค่าจากข้อมูลกลุ่ม: disk]

INSERT INTO MatchingCourse (major_id, course_code, pg_id) VALUES
  (1, '01006050', 22),   -- วิศวกรรมไฟฟ้า : Python
  (1, '01006050', 23),   -- วิศวกรรมไฟฟ้า : VS Code
  (1, '01006051',  7),   -- วิศวกรรมไฟฟ้า : AutoCAD
  (1, '01026211',  5),   -- วิศวกรรมไฟฟ้า : Plexim
  (1, '01026215',  1),   -- วิศวกรรมไฟฟ้า : MATLAB
  (1, '01026215',  5),   -- วิศวกรรมไฟฟ้า : Plexim
  (1, '01026306',  6),   -- วิศวกรรมไฟฟ้า : DIALux
  (1, '01026312',  1),   -- วิศวกรรมไฟฟ้า : MATLAB
  (1, '01026313',  7),   -- วิศวกรรมไฟฟ้า : AutoCAD
  (1, '01026313',  6),   -- วิศวกรรมไฟฟ้า : DIALux
  (1, '01026326',  5),   -- วิศวกรรมไฟฟ้า : Plexim
  (1, '90642118',  2),   -- วิศวกรรมไฟฟ้า : Power BI
  (2, '01046704',  8),   -- วิศวกรรมอิเล็กทรอนิกส์ : Proteus
  (2, '01046701',  1),   -- วิศวกรรมอิเล็กทรอนิกส์ : MATLAB
  (2, '01046715',  9),   -- วิศวกรรมอิเล็กทรอนิกส์ : LTspice
  (2, '01046719',  1),   -- วิศวกรรมอิเล็กทรอนิกส์ : MATLAB
  (2, '01046717',  9),   -- วิศวกรรมอิเล็กทรอนิกส์ : LTspice
  (3, '02386011', 11),   -- ศิลปกรรม มีเดียอาตส์ฯ : Blender
  (3, '02386011', 12),   -- ศิลปกรรม มีเดียอาตส์ฯ : SketchUp
  (3, '02386015', 11),   -- ศิลปกรรม มีเดียอาตส์ฯ : Blender
  (3, '02386015', 13),   -- ศิลปกรรม มีเดียอาตส์ฯ : Adobe Illustrator
  (3, '02386021', 14),   -- ศิลปกรรม มีเดียอาตส์ฯ : TouchDesigner
  (3, '02386021', 15),   -- ศิลปกรรม มีเดียอาตส์ฯ : Resolume Arena
  (3, '02386013', 11),   -- ศิลปกรรม มีเดียอาตส์ฯ : Blender
  (3, '02386013', 12),   -- ศิลปกรรม มีเดียอาตส์ฯ : SketchUp
  (4, '02236424', 16),   -- สถาปัตยกรรมภายใน : 3ds Max
  (4, '02236424', 13),   -- สถาปัตยกรรมภายใน : Adobe Illustrator
  (4, '02236238',  7),   -- สถาปัตยกรรมภายใน : AutoCAD
  (4, '02236238', 12),   -- สถาปัตยกรรมภายใน : SketchUp
  (4, '02236238', 17),   -- สถาปัตยกรรมภายใน : D5 Render
  (4, '02236238', 21),   -- สถาปัตยกรรมภายใน : Adobe Photoshop
  (4, '02236316', 13),   -- สถาปัตยกรรมภายใน : Adobe Illustrator
  (5, '06016402', 23),   -- เทคโนโลยีสารสนเทศ : VS Code
  (5, '06016411', 10),   -- เทคโนโลยีสารสนเทศ : Logisim
  (5, '06016408', 25),   -- เทคโนโลยีสารสนเทศ : Apache NetBeans
  (5, '06016403', 20),   -- เทคโนโลยีสารสนเทศ : Figma
  (5, '06066300', 26),   -- เทคโนโลยีสารสนเทศ : MySQL
  (5, '06066302', 23),   -- เทคโนโลยีสารสนเทศ : VS Code
  (5, '06016425', 13),   -- เทคโนโลยีสารสนเทศ : Adobe Illustrator
  (5, '06016418', 23),   -- เทคโนโลยีสารสนเทศ : VS Code
  (5, '06016426', 18),   -- เทคโนโลยีสารสนเทศ : Unity
  (5, '06016427', 19),   -- เทคโนโลยีสารสนเทศ : Maya
  (6, '06066303', 23),   -- วิทยาการข้อมูลฯ : VS Code
  (6, '06026206',  3),   -- วิทยาการข้อมูลฯ : RStudio
  (6, '06026206',  4),   -- วิทยาการข้อมูลฯ : SPSS
  (6, '06066300', 27),   -- วิทยาการข้อมูลฯ : PostgreSQL
  (6, '06066300', 23),   -- วิทยาการข้อมูลฯ : VS Code
  (6, '06026211', 24),   -- วิทยาการข้อมูลฯ : PyCharm
  (6, '06026211', 23),   -- วิทยาการข้อมูลฯ : VS Code
  (6, '06026212', 28);   -- วิทยาการข้อมูลฯ : Docker

-- level คำนวณจากสเปกในตาราง Notebook เทียบกับ Program ตามกติกาด้านบน (15 เครื่อง x 28 โปรแกรม = 420 แถว)
INSERT INTO MatchingNotebook (nb_id, pg_id, level) VALUES
  -- nb 1 ASUS Vivobook 14 X1407CA-LY544WA
  (1,1,2), (1,2,3), (1,3,3), (1,4,3), (1,5,3), (1,6,2), (1,7,0), (1,8,3), (1,9,3), (1,10,3), (1,11,0), (1,12,0), (1,13,2), (1,14,0), (1,15,3), (1,16,3), (1,17,0), (1,18,3), (1,19,3), (1,20,3), (1,21,0), (1,22,3), (1,23,3), (1,24,3), (1,25,3), (1,26,3), (1,27,3), (1,28,3),
  -- nb 2 ASUS TUF Gaming F16 FX607VU-RL034W
  (2,1,3), (2,2,3), (2,3,3), (2,4,3), (2,5,3), (2,6,3), (2,7,1), (2,8,3), (2,9,3), (2,10,3), (2,11,2), (2,12,1), (2,13,3), (2,14,2), (2,15,3), (2,16,3), (2,17,2), (2,18,3), (2,19,3), (2,20,3), (2,21,3), (2,22,3), (2,23,3), (2,24,3), (2,25,3), (2,26,3), (2,27,3), (2,28,3),
  -- nb 3 ASUS ROG Strix G16 G614JVR
  (3,1,3), (3,2,3), (3,3,3), (3,4,3), (3,5,3), (3,6,3), (3,7,2), (3,8,3), (3,9,3), (3,10,3), (3,11,3), (3,12,3), (3,13,3), (3,14,3), (3,15,3), (3,16,3), (3,17,2), (3,18,3), (3,19,3), (3,20,3), (3,21,3), (3,22,3), (3,23,3), (3,24,3), (3,25,3), (3,26,3), (3,27,3), (3,28,3),
  -- nb 4 Lenovo IdeaPad Slim 5 14IMH9 (83DA0090TA)
  (4,1,2), (4,2,3), (4,3,3), (4,4,3), (4,5,3), (4,6,2), (4,7,0), (4,8,3), (4,9,3), (4,10,3), (4,11,0), (4,12,0), (4,13,2), (4,14,0), (4,15,3), (4,16,3), (4,17,0), (4,18,3), (4,19,3), (4,20,3), (4,21,0), (4,22,3), (4,23,3), (4,24,3), (4,25,3), (4,26,3), (4,27,3), (4,28,3),
  -- nb 5 Lenovo LOQ 15IRX9 (83DV00LETA)
  (5,1,3), (5,2,3), (5,3,3), (5,4,3), (5,5,3), (5,6,3), (5,7,1), (5,8,3), (5,9,3), (5,10,3), (5,11,2), (5,12,1), (5,13,3), (5,14,2), (5,15,3), (5,16,3), (5,17,2), (5,18,3), (5,19,3), (5,20,3), (5,21,3), (5,22,3), (5,23,3), (5,24,3), (5,25,3), (5,26,3), (5,27,3), (5,28,3),
  -- nb 6 Lenovo Legion Pro 5 16IRX9 (83DF0048TA)
  (6,1,3), (6,2,3), (6,3,3), (6,4,3), (6,5,3), (6,6,3), (6,7,2), (6,8,3), (6,9,3), (6,10,3), (6,11,3), (6,12,3), (6,13,3), (6,14,3), (6,15,3), (6,16,3), (6,17,2), (6,18,3), (6,19,3), (6,20,3), (6,21,3), (6,22,3), (6,23,3), (6,24,3), (6,25,3), (6,26,3), (6,27,3), (6,28,3),
  -- nb 7 Acer Aspire Lite 16 AL16-71P-506A
  (7,1,2), (7,2,3), (7,3,3), (7,4,3), (7,5,3), (7,6,2), (7,7,0), (7,8,3), (7,9,3), (7,10,3), (7,11,0), (7,12,0), (7,13,2), (7,14,0), (7,15,3), (7,16,3), (7,17,0), (7,18,3), (7,19,3), (7,20,3), (7,21,0), (7,22,3), (7,23,3), (7,24,3), (7,25,3), (7,26,3), (7,27,3), (7,28,3),
  -- nb 8 Acer Nitro V 16 ANV16-41
  (8,1,3), (8,2,3), (8,3,3), (8,4,3), (8,5,3), (8,6,3), (8,7,1), (8,8,3), (8,9,3), (8,10,3), (8,11,2), (8,12,1), (8,13,3), (8,14,2), (8,15,3), (8,16,3), (8,17,2), (8,18,3), (8,19,3), (8,20,3), (8,21,3), (8,22,3), (8,23,3), (8,24,3), (8,25,3), (8,26,3), (8,27,3), (8,28,3),
  -- nb 9 Acer Predator Helios Neo 16 PHN16-72-72FG
  (9,1,3), (9,2,3), (9,3,3), (9,4,3), (9,5,3), (9,6,3), (9,7,2), (9,8,3), (9,9,3), (9,10,3), (9,11,2), (9,12,3), (9,13,3), (9,14,3), (9,15,3), (9,16,3), (9,17,2), (9,18,3), (9,19,3), (9,20,3), (9,21,3), (9,22,3), (9,23,3), (9,24,3), (9,25,3), (9,26,3), (9,27,3), (9,28,3),
  -- nb 10 HP OmniBook 3 14-hu0038TU
  (10,1,2), (10,2,3), (10,3,3), (10,4,3), (10,5,3), (10,6,2), (10,7,0), (10,8,3), (10,9,3), (10,10,3), (10,11,0), (10,12,0), (10,13,2), (10,14,0), (10,15,3), (10,16,3), (10,17,0), (10,18,3), (10,19,3), (10,20,3), (10,21,0), (10,22,3), (10,23,3), (10,24,3), (10,25,3), (10,26,3), (10,27,3), (10,28,3),
  -- nb 11 HP Victus 15-fb3271AX
  (11,1,3), (11,2,3), (11,3,3), (11,4,3), (11,5,3), (11,6,3), (11,7,1), (11,8,3), (11,9,3), (11,10,3), (11,11,2), (11,12,1), (11,13,3), (11,14,2), (11,15,3), (11,16,3), (11,17,2), (11,18,3), (11,19,3), (11,20,3), (11,21,3), (11,22,3), (11,23,3), (11,24,3), (11,25,3), (11,26,3), (11,27,3), (11,28,3),
  -- nb 12 HP OMEN 16-wf1148TX
  (12,1,3), (12,2,3), (12,3,3), (12,4,3), (12,5,3), (12,6,3), (12,7,2), (12,8,3), (12,9,3), (12,10,3), (12,11,3), (12,12,3), (12,13,3), (12,14,3), (12,15,3), (12,16,3), (12,17,2), (12,18,3), (12,19,3), (12,20,3), (12,21,3), (12,22,3), (12,23,3), (12,24,3), (12,25,3), (12,26,3), (12,27,3), (12,28,3),
  -- nb 13 Dell Inspiron 15 3530
  (13,1,2), (13,2,3), (13,3,3), (13,4,3), (13,5,3), (13,6,2), (13,7,0), (13,8,3), (13,9,3), (13,10,3), (13,11,0), (13,12,0), (13,13,2), (13,14,0), (13,15,3), (13,16,3), (13,17,0), (13,18,3), (13,19,3), (13,20,3), (13,21,0), (13,22,3), (13,23,3), (13,24,3), (13,25,3), (13,26,3), (13,27,3), (13,28,3),
  -- nb 14 Dell G15 5530 (OIP5530300201G)
  (14,1,3), (14,2,3), (14,3,3), (14,4,3), (14,5,3), (14,6,3), (14,7,1), (14,8,3), (14,9,3), (14,10,3), (14,11,2), (14,12,1), (14,13,3), (14,14,2), (14,15,3), (14,16,3), (14,17,2), (14,18,3), (14,19,3), (14,20,3), (14,21,3), (14,22,3), (14,23,3), (14,24,3), (14,25,3), (14,26,3), (14,27,3), (14,28,3),
  -- nb 15 Dell G16 7630 (OIP7630300801G)
  (15,1,3), (15,2,3), (15,3,3), (15,4,3), (15,5,3), (15,6,3), (15,7,2), (15,8,3), (15,9,3), (15,10,3), (15,11,3), (15,12,3), (15,13,3), (15,14,3), (15,15,3), (15,16,3), (15,17,2), (15,18,3), (15,19,3), (15,20,3), (15,21,3), (15,22,3), (15,23,3), (15,24,3), (15,25,3), (15,26,3), (15,27,3), (15,28,3);
