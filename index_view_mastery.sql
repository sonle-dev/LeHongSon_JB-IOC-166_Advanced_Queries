CREATE DATABASE techmaster_db;

CREATE SCHEMA IF NOT EXISTS techmaster;

SET search_path TO techmaster;

DROP MATERIALIZED VIEW IF EXISTS mv_thong_ke_toan_truong;

DROP VIEW IF EXISTS v_sinh_vien_ca_nhan;
DROP VIEW IF EXISTS v_giang_vien;
DROP VIEW IF EXISTS v_thong_ke_lop;
DROP VIEW IF EXISTS v_bao_cao_diem;

DROP TABLE IF EXISTS bangdiem;
DROP TABLE IF EXISTS monhoc;
DROP TABLE IF EXISTS sinhvien;
DROP TABLE IF EXISTS lophoc;

-- TẠO BẢNG

CREATE TABLE SinhVien (
                          id SERIAL PRIMARY KEY,
                          ma_sv VARCHAR(20) UNIQUE,
                          ho_ten VARCHAR(100) NOT NULL,
                          email VARCHAR(150) NOT NULL,
                          gioi_tinh VARCHAR(10),
                          que_quan VARCHAR(100),
                          ngay_sinh DATE,
                          lop_id INTEGER,
                          created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE LopHoc (
                        id SERIAL PRIMARY KEY,
                        ma_lop VARCHAR(20) UNIQUE,
                        ten_lop VARCHAR(100),
                        khoa_id INTEGER
);

CREATE TABLE MonHoc (
                        id SERIAL PRIMARY KEY,
                        ma_mon VARCHAR(20) UNIQUE,
                        ten_mon VARCHAR(100)
);

CREATE TABLE BangDiem (
                          id SERIAL PRIMARY KEY,
                          sinh_vien_id INTEGER,
                          mon_hoc_id INTEGER,
                          diem_so DECIMAL(4,2),
                          hoc_ky VARCHAR(10),
                          created_at TIMESTAMP DEFAULT NOW()
);


-- THÊM RÀNG BUỘC KHÓA NGOẠI

ALTER TABLE SinhVien
    ADD CONSTRAINT fk_sinhvien_lophoc
        FOREIGN KEY (lop_id)
            REFERENCES LopHoc(id);

ALTER TABLE BangDiem
    ADD CONSTRAINT fk_bangdiem_sinhvien
        FOREIGN KEY (sinh_vien_id)
            REFERENCES SinhVien(id);

ALTER TABLE BangDiem
    ADD CONSTRAINT fk_bangdiem_monhoc
        FOREIGN KEY (mon_hoc_id)
            REFERENCES MonHoc(id);

-- THÊM DỮ LIỆU MẪU

INSERT INTO LopHoc (ma_lop, ten_lop, khoa_id)
SELECT
    'Lop' || gs,
    'Lớp Công nghệ thông tin ' || gs,
    (gs % 10) + 1
FROM generate_series(1, 500) AS gs;

INSERT INTO MonHoc (ma_mon, ten_mon)
SELECT
    'MH' || gs,
    'Môn học ' || gs
FROM generate_series(1, 200) AS gs;

INSERT INTO SinhVien (
    ma_sv,
    ho_ten,
    email,
    gioi_tinh,
    que_quan,
    ngay_sinh,
    lop_id
)
SELECT
    'SV' || gs,
    'Sinh viên ' || gs,
    'student' || gs || '@techmaster.edu.vn',

    CASE
        WHEN gs % 2 = 0 THEN 'Nam'
        ELSE 'Nữ'
        END,

    CASE
        WHEN gs % 6 = 0 THEN 'Hà Nội'
        WHEN gs % 6 = 1 THEN 'Đà Nẵng'
        WHEN gs % 6 = 2 THEN 'Hồ Chí Minh'
        WHEN gs % 6 = 3 THEN 'Thái Nguyên'
        WHEN gs % 6 = 4 THEN 'Hải Phòng'
        ELSE 'Cần Thơ'
        END,

    DATE '2003-01-01' + ((gs % 1500) || ' days')::INTERVAL,
    ((gs - 1) % 500) + 1
FROM generate_series(1, 30000) AS gs;

-- Thêm riêng 1 sinh viên đúng email đề bài để test
INSERT INTO SinhVien (
    ma_sv,
    ho_ten,
    email,
    gioi_tinh,
    que_quan,
    ngay_sinh,
    lop_id
)
VALUES
    ('SV999999', 'Nguyễn Văn Nam', 'nam.nguyen@techmaster.edu.vn', 'Nam', 'Hà Nội', '2003-09-27', 1);

INSERT INTO BangDiem (
    sinh_vien_id,
    mon_hoc_id,
    diem_so,
    hoc_ky
)
SELECT
    sv.id,
    ((mh.gs - 1) % 200) + 1,
    ROUND((random() * 4 + 6)::numeric, 2),
    CASE
    WHEN mh.gs % 2 = 0 THEN 'HK1'
    ELSE 'HK2'
END
FROM SinhVien AS sv
CROSS JOIN generate_series(1, 5) AS mh(gs);

ANALYZE SinhVien;
ANALYZE LopHoc;
ANALYZE MonHoc;
ANALYZE BangDiem;

-- PHÂN TÍCH HIỆN TRẠNG TRƯỚC KHI TẠO INDEX

EXPLAIN ANALYZE
SELECT *
FROM SinhVien
WHERE email = 'nam.nguyen@techmaster.edu.vn';

EXPLAIN ANALYZE
SELECT *
FROM SinhVien
WHERE lop_id = 1;

EXPLAIN ANALYZE
SELECT *
FROM SinhVien
WHERE que_quan = 'Hà Nội';

EXPLAIN ANALYZE
SELECT *
FROM SinhVien
WHERE gioi_tinh = 'Nam'
  AND que_quan = 'Hà Nội';

-- TẠO INDEX CẦN THIẾT

--  Index cho email: tìm kiếm nhanh theo email
CREATE INDEX idx_sinhvien_email
    ON SinhVien(email);

-- Index cho khóa ngoại lop_id: JOIN nhanh với LopHoc
CREATE INDEX idx_sinhvien_lop_id
    ON SinhVien(lop_id);

--  Index cho que_quan: báo cáo theo địa phương
CREATE INDEX idx_sinhvien_que_quan
    ON SinhVien(que_quan);

-- Composite Index cho báo cáo kết hợp giới tính + quê quán
CREATE INDEX idx_sinhvien_gioitinh_quequan
    ON SinhVien(gioi_tinh, que_quan);

--  Index cho bảng điểm để JOIN nhanh
CREATE INDEX idx_bangdiem_sinh_vien_id
    ON BangDiem(sinh_vien_id);

CREATE INDEX idx_bangdiem_mon_hoc_id
    ON BangDiem(mon_hoc_id);

ANALYZE SinhVien;
ANALYZE BangDiem;

--  SO SÁNH HIỆU NĂNG SAU KHI TẠO INDEX

EXPLAIN ANALYZE
SELECT *
FROM SinhVien
WHERE email = 'nam.nguyen@techmaster.edu.vn';

EXPLAIN ANALYZE
SELECT *
FROM SinhVien
WHERE lop_id = 1;

EXPLAIN ANALYZE
SELECT *
FROM SinhVien
WHERE que_quan = 'Hà Nội';

EXPLAIN ANALYZE
SELECT *
FROM SinhVien
WHERE gioi_tinh = 'Nam'
  AND que_quan = 'Hà Nội';

-- View báo cáo điểm tổng hợp

CREATE VIEW v_bao_cao_diem AS
SELECT
    sv.id AS sinh_vien_id,
    sv.ma_sv,
    sv.ho_ten,
    sv.email,
    sv.gioi_tinh,
    sv.que_quan,
    l.ten_lop,
    COUNT(bd.id) AS so_mon_hoc,
    ROUND(AVG(bd.diem_so), 2) AS diem_trung_binh
FROM SinhVien AS sv
         JOIN LopHoc AS l
              ON sv.lop_id = l.id
         JOIN BangDiem AS bd
              ON sv.id = bd.sinh_vien_id
GROUP BY
    sv.id,
    sv.ma_sv,
    sv.ho_ten,
    sv.email,
    sv.gioi_tinh,
    sv.que_quan,
    l.ten_lop;

SELECT *
FROM v_bao_cao_diem
         LIMIT 10;

--  View thống kê lớp học
-- Sĩ số từng lớp, điểm trung bình lớp, phân loại học lực

CREATE VIEW v_thong_ke_lop AS
SELECT
    ten_lop,
    COUNT(sinh_vien_id) AS si_so,
    ROUND(AVG(diem_trung_binh), 2) AS diem_trung_binh_lop,

    CASE
        WHEN AVG(diem_trung_binh) >= 8 THEN 'Giỏi'
        WHEN AVG(diem_trung_binh) >= 6.5 THEN 'Khá'
        WHEN AVG(diem_trung_binh) >= 5 THEN 'Trung bình'
        ELSE 'Yếu'
        END AS phan_loai_hoc_luc

FROM v_bao_cao_diem
GROUP BY ten_lop;

SELECT *
FROM v_thong_ke_lop
ORDER BY diem_trung_binh_lop DESC
    LIMIT 10;

-- Materialized View cho báo cáo tổng hợp toàn trường

CREATE MATERIALIZED VIEW mv_thong_ke_toan_truong AS
SELECT
    que_quan,
    gioi_tinh,
    COUNT(*) AS so_luong,
    ROUND(AVG(diem_trung_binh), 2) AS diem_tb_tinh
FROM v_bao_cao_diem
GROUP BY
    que_quan,
    gioi_tinh;

SELECT *
FROM mv_thong_ke_toan_truong
ORDER BY que_quan, gioi_tinh;

-- Làm mới Materialized View khi dữ liệu gốc thay đổi
REFRESH MATERIALIZED VIEW mv_thong_ke_toan_truong;

EXPLAIN ANALYZE
INSERT INTO SinhVien (
    ma_sv,
    ho_ten,
    email,
    gioi_tinh,
    que_quan,
    ngay_sinh,
    lop_id
)
VALUES
(
    'SVTEST001',
    'Sinh viên test insert',
    'test.insert001@techmaster.edu.vn',
    'Nam',
    'Hà Nội',
    '2003-01-01',
    1
);

EXPLAIN ANALYZE
UPDATE SinhVien
SET que_quan = 'Đà Nẵng'
WHERE email = 'test.insert001@techmaster.edu.vn';

-- Kiểm tra dung lượng bảng và index

SELECT
    relname AS object_name,
    pg_size_pretty(pg_total_relation_size(relid)) AS total_size
FROM pg_catalog.pg_statio_user_tables
ORDER BY pg_total_relation_size(relid) DESC;

SELECT
    indexrelname AS index_name,
    pg_size_pretty(pg_relation_size(indexrelid)) AS index_size
FROM pg_catalog.pg_statio_user_indexes
ORDER BY pg_relation_size(indexrelid) DESC;

--  SECURITY WITH VIEW

CREATE VIEW v_sinh_vien_ca_nhan AS
SELECT
    ma_sv,
    ho_ten,
    email,
    ten_lop,
    diem_trung_binh
FROM v_bao_cao_diem
WHERE email = CURRENT_USER;

CREATE VIEW v_giang_vien AS
SELECT
    ma_sv,
    ho_ten,
    ten_lop,
    diem_trung_binh
FROM v_bao_cao_diem;

SELECT *
FROM v_giang_vien
         LIMIT 10;

-- KIỂM TRA DANH SÁCH INDEX VÀ VIEW

SELECT
    schemaname,
    tablename,
    indexname,
    indexdef
FROM pg_indexes
WHERE schemaname = 'techmaster'
ORDER BY tablename, indexname;

SELECT
    table_schema,
    table_name,
    table_type
FROM information_schema.tables
WHERE table_schema = 'techmaster'
ORDER BY table_type, table_name;
