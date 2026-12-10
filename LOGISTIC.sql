CREATE DATABASE LOGICTIS1
USE LOGICTIS1
BEGIN;
CREATE TABLE vai_tro (ma varchar(20) PRIMARY KEY);
INSERT INTO vai_tro VALUES ('ADMIN'), ('DISPATCHER'), ('DRIVER'), ('CUSTOMER');

CREATE TABLE nguoi_dung (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  email varchar(254) NOT NULL UNIQUE,
  mat_khau_bam varchar(100) NOT NULL,
  ho_ten varchar(120) NOT NULL,
  vai_tro varchar(20) NOT NULL REFERENCES vai_tro(ma),
  bat_xac_thuc_2_lop boolean NOT NULL DEFAULT false,
  phien_ban_dang_nhap int NOT NULL DEFAULT 0,
  phien_ban bigint NOT NULL DEFAULT 0,
  tao_luc timestamptz NOT NULL DEFAULT now(),
  xoa_luc timestamptz
);

CREATE TABLE nhat_ky_he_thong (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  nguoi_dung_id bigint REFERENCES nguoi_dung(id),
  hanh_dong varchar(50) NOT NULL,
  doi_tuong varchar(50) NOT NULL,
  ma_doi_tuong varchar(50),
  du_lieu_cu jsonb,
  du_lieu_moi jsonb,
  dia_chi_ip varchar(45),
  tao_luc timestamptz NOT NULL DEFAULT now()
);
CREATE FUNCTION fn_nhat_ky_chi_doc() RETURNS trigger LANGUAGE plpgsql AS
$$ BEGIN RAISE EXCEPTION 'nhat_ky_he_thong chi cho phep ghi them'; END $$;
CREATE TRIGGER trg_nhat_ky_chi_doc BEFORE UPDATE OR DELETE ON nhat_ky_he_thong
  FOR EACH ROW EXECUTE FUNCTION fn_nhat_ky_chi_doc();
-- ========== DANH MỤC ==========
CREATE TABLE khach_hang (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  nguoi_dung_id bigint UNIQUE REFERENCES nguoi_dung(id),
  ten varchar(120) NOT NULL, so_dien_thoai varchar(20) NOT NULL, dia_chi varchar(255),
  xoa_luc timestamptz
);
CREATE TABLE dia_diem (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  dia_chi varchar(255) NOT NULL, phuong_xa varchar(80), quan_huyen varchar(80), tinh_thanh varchar(80) NOT NULL,
  vi_do numeric(9,6), kinh_do numeric(9,6),
  ten_lien_he varchar(120) NOT NULL, sdt_lien_he varchar(20) NOT NULL,
  xoa_luc timestamptz
);
CREATE TABLE loai_hang (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  ten varchar(80) NOT NULL UNIQUE,
  de_vo boolean NOT NULL DEFAULT false,
  khoi_luong_toi_da_kg numeric(8,2) CHECK (khoi_luong_toi_da_kg > 0),
  xoa_luc timestamptz
);
CREATE TABLE tai_xe (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  nguoi_dung_id bigint NOT NULL UNIQUE REFERENCES nguoi_dung(id),
  so_giay_phep varchar(30) NOT NULL UNIQUE, so_dien_thoai varchar(20) NOT NULL,
  trang_thai varchar(10) NOT NULL DEFAULT 'ACTIVE' CHECK (trang_thai IN ('ACTIVE','INACTIVE')),
  xoa_luc timestamptz
);
CREATE TABLE phuong_tien (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  bien_so varchar(20) NOT NULL UNIQUE,
  tai_trong_kg numeric(8,2) CHECK (tai_trong_kg > 0),
  xoa_luc timestamptz
);

-- ========== ĐƠN HÀNG ==========
CREATE TABLE trang_thai_don (ma varchar(12) PRIMARY KEY, ten varchar(50) NOT NULL);
INSERT INTO trang_thai_don VALUES
 ('CREATED','Mới tạo'), ('ASSIGNED','Đã phân công'), ('PICKED','Đã lấy hàng'), ('IN_TRANSIT','Đang giao'),
 ('DELIVERED','Giao thành công'), ('FAILED','Giao thất bại'), ('RETURNED','Đã hoàn hàng'), ('CANCELLED','Đã huỷ');
CREATE TABLE chuyen_trang_thai (
  tu_trang_thai varchar(12) REFERENCES trang_thai_don(ma),
  den_trang_thai varchar(12) REFERENCES trang_thai_don(ma),
  PRIMARY KEY (tu_trang_thai, den_trang_thai)
);
INSERT INTO chuyen_trang_thai VALUES
 ('CREATED','ASSIGNED'), ('CREATED','CANCELLED'), ('ASSIGNED','PICKED'), ('ASSIGNED','CANCELLED'),
 ('PICKED','IN_TRANSIT'), ('PICKED','FAILED'), ('IN_TRANSIT','DELIVERED'), ('IN_TRANSIT','FAILED'),
 ('FAILED','ASSIGNED'), ('FAILED','RETURNED');

CREATE TABLE don_van_chuyen (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  khach_hang_id bigint NOT NULL REFERENCES khach_hang(id),
  diem_lay_id bigint NOT NULL REFERENCES dia_diem(id),
  diem_tra_id bigint NOT NULL REFERENCES dia_diem(id),
  loai_hang_id bigint NOT NULL REFERENCES loai_hang(id),
  khoi_luong_kg numeric(8,2) NOT NULL CHECK (khoi_luong_kg > 0),
  tien_thu_ho numeric(14,0) NOT NULL DEFAULT 0 CHECK (tien_thu_ho >= 0),
  phi_van_chuyen numeric(14,0) NOT NULL DEFAULT 0 CHECK (phi_van_chuyen >= 0),
  trang_thai_hien_tai varchar(12) NOT NULL DEFAULT 'CREATED' REFERENCES trang_thai_don(ma),
  phien_ban bigint NOT NULL DEFAULT 0,
  tao_luc timestamptz NOT NULL DEFAULT now(),
  xoa_luc timestamptz
);
CREATE TABLE van_don (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  don_id bigint NOT NULL UNIQUE REFERENCES don_van_chuyen(id),
  ma_van_don varchar(20) NOT NULL UNIQUE
    DEFAULT 'VD' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 12)),
  cap_luc timestamptz NOT NULL DEFAULT now()
);

-- ========== TUYẾN ==========
CREATE TABLE tuyen_duong (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  tai_xe_id bigint NOT NULL REFERENCES tai_xe(id),
  phuong_tien_id bigint REFERENCES phuong_tien(id),
  ngay_chay date NOT NULL,
  trang_thai varchar(12) NOT NULL DEFAULT 'PLANNED' CHECK (trang_thai IN ('PLANNED','IN_PROGRESS','COMPLETED','CANCELLED')),
  tong_quang_duong_km numeric(8,2) CHECK (tong_quang_duong_km >= 0)
);
-- Giả định: mỗi tài xế tối đa 1 chuyến / ngày
CREATE UNIQUE INDEX uq_tai_xe_ngay ON tuyen_duong (tai_xe_id, ngay_chay) WHERE trang_thai <> 'CANCELLED';
CREATE TABLE diem_dung (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  tuyen_id bigint NOT NULL REFERENCES tuyen_duong(id),
  don_id bigint NOT NULL REFERENCES don_van_chuyen(id),
  loai_diem varchar(8) NOT NULL CHECK (loai_diem IN ('PICKUP','DROPOFF')),
  thu_tu int NOT NULL CHECK (thu_tu > 0),
  UNIQUE (tuyen_id, thu_tu),
  UNIQUE (tuyen_id, don_id, loai_diem)
);

-- ========== TRẠNG THÁI, KÝ NHẬN, COD ==========
CREATE TABLE lich_su_trang_thai (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  don_id bigint NOT NULL REFERENCES don_van_chuyen(id),
  tu_trang_thai varchar(12) REFERENCES trang_thai_don(ma),
  den_trang_thai varchar(12) NOT NULL REFERENCES trang_thai_don(ma),
  nguoi_thuc_hien_id bigint REFERENCES nguoi_dung(id),
  khoa_chong_trung varchar(64) NOT NULL UNIQUE,
  ghi_chu varchar(255),
  tao_luc timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE ky_nhan (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  don_id bigint NOT NULL UNIQUE REFERENCES don_van_chuyen(id),
  anh_url varchar(500), chu_ky_url varchar(500),
  ten_nguoi_nhan varchar(120) NOT NULL,
  ky_luc timestamptz NOT NULL DEFAULT now(),
  vi_do numeric(9,6), kinh_do numeric(9,6),
  CHECK (anh_url IS NOT NULL OR chu_ky_url IS NOT NULL)
);
CREATE TABLE dot_doi_soat (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  loai_dot varchar(8) NOT NULL CHECK (loai_dot IN ('DRIVER','CUSTOMER')),
  tai_xe_id bigint REFERENCES tai_xe(id),
  khach_hang_id bigint REFERENCES khach_hang(id),
  nguoi_tao_id bigint NOT NULL REFERENCES nguoi_dung(id),
  tao_luc timestamptz NOT NULL DEFAULT now(),
  CHECK ((loai_dot = 'DRIVER' AND tai_xe_id IS NOT NULL AND khach_hang_id IS NULL)
      OR (loai_dot = 'CUSTOMER' AND khach_hang_id IS NOT NULL AND tai_xe_id IS NULL))
);
CREATE TABLE giao_dich_cod (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  don_id bigint NOT NULL UNIQUE REFERENCES don_van_chuyen(id),
  tai_xe_id bigint NOT NULL REFERENCES tai_xe(id),
  so_tien numeric(14,0) NOT NULL CHECK (so_tien > 0),
  thu_luc timestamptz NOT NULL DEFAULT now(),
  trang_thai_doi_soat varchar(16) NOT NULL DEFAULT 'PENDING'
    CHECK (trang_thai_doi_soat IN ('PENDING','SUBMITTED','PAID_TO_CUSTOMER')),
  dot_tai_xe_id bigint REFERENCES dot_doi_soat(id),
  dot_khach_hang_id bigint REFERENCES dot_doi_soat(id),
  doi_soat_luc timestamptz,
  phien_ban bigint NOT NULL DEFAULT 0,
  CHECK ((trang_thai_doi_soat = 'PENDING' AND dot_tai_xe_id IS NULL AND dot_khach_hang_id IS NULL)
      OR (trang_thai_doi_soat = 'SUBMITTED' AND dot_tai_xe_id IS NOT NULL AND dot_khach_hang_id IS NULL)
      OR (trang_thai_doi_soat = 'PAID_TO_CUSTOMER' AND dot_tai_xe_id IS NOT NULL AND dot_khach_hang_id IS NOT NULL))
);
CREATE TABLE thong_bao (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  nguoi_dung_id bigint NOT NULL REFERENCES nguoi_dung(id),
  kenh varchar(10) NOT NULL CHECK (kenh IN ('EMAIL','IN_APP')),
  tieu_de varchar(200) NOT NULL, noi_dung text NOT NULL,
  tao_luc timestamptz NOT NULL DEFAULT now(), gui_luc timestamptz, doc_luc timestamptz
);

CREATE INDEX ix_don_khach_hang ON don_van_chuyen (khach_hang_id, tao_luc);
CREATE INDEX ix_don_trang_thai ON don_van_chuyen (trang_thai_hien_tai) WHERE xoa_luc IS NULL;
CREATE INDEX ix_lich_su_don ON lich_su_trang_thai (don_id, tao_luc);
CREATE INDEX ix_diem_dung_don ON diem_dung (don_id);
CREATE INDEX ix_cod_tai_xe ON giao_dich_cod (tai_xe_id, trang_thai_doi_soat);

-- ========== QUY TẮC NGHIỆP VỤ ==========
-- Đơn mới: tự sinh mã vận đơn và sự kiện CREATED
CREATE FUNCTION fn_don_moi() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.trang_thai_hien_tai <> 'CREATED' THEN
    RAISE EXCEPTION 'Đơn mới phải ở trạng thái CREATED' USING ERRCODE = 'check_violation';
  END IF;
  INSERT INTO van_don (don_id) VALUES (NEW.id);
  INSERT INTO lich_su_trang_thai (don_id, den_trang_thai, khoa_chong_trung)
    VALUES (NEW.id, 'CREATED', gen_random_uuid()::text);
  RETURN NEW;
END $$;
CREATE TRIGGER trg_don_moi AFTER INSERT ON don_van_chuyen FOR EACH ROW EXECUTE FUNCTION fn_don_moi();

-- Chỉ đổi trạng thái qua lich_su_trang_thai, theo đúng vòng đời
CREATE FUNCTION fn_kiem_tra_trang_thai() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF pg_trigger_depth() < 2 THEN
    RAISE EXCEPTION 'Đổi trạng thái bằng cách thêm vào lich_su_trang_thai' USING ERRCODE = 'check_violation';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM chuyen_trang_thai WHERE tu_trang_thai = OLD.trang_thai_hien_tai AND den_trang_thai = NEW.trang_thai_hien_tai) THEN
    RAISE EXCEPTION 'Không thể chuyển % -> %', OLD.trang_thai_hien_tai, NEW.trang_thai_hien_tai USING ERRCODE = 'check_violation';
  END IF;
  IF NEW.trang_thai_hien_tai = 'ASSIGNED' AND NOT EXISTS (SELECT 1 FROM diem_dung s JOIN tuyen_duong r ON r.id = s.tuyen_id
       WHERE s.don_id = NEW.id AND s.loai_diem = 'DROPOFF' AND r.trang_thai <> 'CANCELLED') THEN
    RAISE EXCEPTION 'Đơn chưa được xếp vào tuyến' USING ERRCODE = 'check_violation';
  END IF;
  IF NEW.trang_thai_hien_tai = 'DELIVERED' AND NOT EXISTS (SELECT 1 FROM ky_nhan WHERE don_id = NEW.id) THEN
    RAISE EXCEPTION 'Thiếu ảnh hoặc chữ ký ký nhận' USING ERRCODE = 'check_violation';
  END IF;
  NEW.phien_ban := OLD.phien_ban + 1;
  RETURN NEW;
END $$;
CREATE TRIGGER trg_kiem_tra_trang_thai BEFORE UPDATE OF trang_thai_hien_tai ON don_van_chuyen
  FOR EACH ROW WHEN (OLD.trang_thai_hien_tai IS DISTINCT FROM NEW.trang_thai_hien_tai)
  EXECUTE FUNCTION fn_kiem_tra_trang_thai();

-- AFTER INSERT: Idempotency-Key trùng bị chặn trước khi đơn bị cập nhật
CREATE FUNCTION fn_ap_dung_trang_thai() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE s don_van_chuyen%ROWTYPE; d bigint;
BEGIN
  SELECT * INTO s FROM don_van_chuyen WHERE id = NEW.don_id FOR UPDATE;
  IF NEW.tu_trang_thai IS NULL THEN
    IF NEW.den_trang_thai <> 'CREATED' OR s.trang_thai_hien_tai <> 'CREATED' THEN
      RAISE EXCEPTION 'Thiếu tu_trang_thai' USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
  END IF;
  IF s.trang_thai_hien_tai <> NEW.tu_trang_thai OR NEW.tu_trang_thai = NEW.den_trang_thai THEN
    RAISE EXCEPTION 'Trạng thái hiện tại là %', s.trang_thai_hien_tai USING ERRCODE = 'check_violation';
  END IF;
  UPDATE don_van_chuyen SET trang_thai_hien_tai = NEW.den_trang_thai WHERE id = s.id;
  IF NEW.den_trang_thai = 'DELIVERED' AND s.tien_thu_ho > 0 THEN
    SELECT r.tai_xe_id INTO d FROM diem_dung st JOIN tuyen_duong r ON r.id = st.tuyen_id
      WHERE st.don_id = s.id AND st.loai_diem = 'DROPOFF' AND r.trang_thai <> 'CANCELLED'
      ORDER BY r.ngay_chay DESC, st.id DESC LIMIT 1;
    INSERT INTO giao_dich_cod (don_id, tai_xe_id, so_tien) VALUES (s.id, d, s.tien_thu_ho);
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER trg_ap_dung_trang_thai AFTER INSERT ON lich_su_trang_thai FOR EACH ROW EXECUTE FUNCTION fn_ap_dung_trang_thai();

CREATE FUNCTION fn_chi_ghi_them() RETURNS trigger LANGUAGE plpgsql AS
$$ BEGIN RAISE EXCEPTION 'Bảng % chỉ cho phép ghi thêm', TG_TABLE_NAME; END $$;
CREATE TRIGGER trg_lich_su_chi_doc BEFORE UPDATE OR DELETE ON lich_su_trang_thai FOR EACH ROW EXECUTE FUNCTION fn_chi_ghi_them();
CREATE TRIGGER trg_cod_khong_xoa BEFORE DELETE ON giao_dich_cod FOR EACH ROW EXECUTE FUNCTION fn_chi_ghi_them();

-- COD: chỉ đi tới PENDING -> SUBMITTED -> PAID_TO_CUSTOMER.
-- Admin muốn sửa khác: SET LOCAL app.admin_override='on'; SET LOCAL app.nguoi_dung_id='<id>';  (backend phải kiểm tra quyền)
CREATE FUNCTION fn_khoa_cod() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  NEW.phien_ban := OLD.phien_ban + 1;
  IF current_setting('app.admin_override', true) = 'on' THEN
    INSERT INTO nhat_ky_he_thong (nguoi_dung_id, hanh_dong, doi_tuong, ma_doi_tuong, du_lieu_cu, du_lieu_moi)
      VALUES (nullif(current_setting('app.nguoi_dung_id', true), '')::bigint, 'COD_OVERRIDE', 'giao_dich_cod',
              OLD.id::text, to_jsonb(OLD), to_jsonb(NEW));
    RETURN NEW;
  END IF;
  IF NEW.so_tien <> OLD.so_tien OR NEW.don_id <> OLD.don_id OR NEW.tai_xe_id <> OLD.tai_xe_id
     OR NOT ((OLD.trang_thai_doi_soat = 'PENDING' AND NEW.trang_thai_doi_soat = 'SUBMITTED')
          OR (OLD.trang_thai_doi_soat = 'SUBMITTED' AND NEW.trang_thai_doi_soat = 'PAID_TO_CUSTOMER'
              AND NEW.dot_tai_xe_id = OLD.dot_tai_xe_id)) THEN
    RAISE EXCEPTION 'Giao dịch COD đã khoá hoặc chuyển trạng thái sai' USING ERRCODE = 'check_violation';
  END IF;
  NEW.doi_soat_luc := now();
  RETURN NEW;
END $$;
CREATE TRIGGER trg_khoa_cod BEFORE UPDATE ON giao_dich_cod FOR EACH ROW EXECUTE FUNCTION fn_khoa_cod();

-- ========== BÁO CÁO & TRA CỨU ==========
CREATE VIEW v_tra_cuu AS
  SELECT w.ma_van_don, e.den_trang_thai, t.ten AS ten_trang_thai, e.tao_luc
  FROM van_don w JOIN lich_su_trang_thai e ON e.don_id = w.don_id
  JOIN trang_thai_don t ON t.ma = e.den_trang_thai;
-- Tỉ lệ = DELIVERED / (DELIVERED + FAILED), tính theo lượt giao
CREATE VIEW v_ti_le_giao_thanh_cong AS
  SELECT (tao_luc AT TIME ZONE 'Asia/Ho_Chi_Minh')::date AS ngay,
         count(*) FILTER (WHERE den_trang_thai = 'DELIVERED') AS thanh_cong,
         count(*) FILTER (WHERE den_trang_thai = 'FAILED') AS that_bai,
         round(100.0 * count(*) FILTER (WHERE den_trang_thai = 'DELIVERED') / count(*), 2) AS ti_le_thanh_cong
  FROM lich_su_trang_thai WHERE den_trang_thai IN ('DELIVERED','FAILED') GROUP BY 1;
-- Doanh thu chuyến tạm tính = phí vận chuyển (không gồm COD), chỉ đơn đã giao
CREATE VIEW v_doanh_thu_tuyen AS
  SELECT r.id AS tuyen_id, r.ngay_chay, r.tai_xe_id, coalesce(sum(s.phi_van_chuyen), 0) AS doanh_thu
  FROM tuyen_duong r
  LEFT JOIN diem_dung st ON st.tuyen_id = r.id AND st.loai_diem = 'DROPOFF'
    -- đơn giao lại chỉ tính cho tuyến sau cùng
    AND st.id = (SELECT max(x.id) FROM diem_dung x WHERE x.don_id = st.don_id AND x.loai_diem = 'DROPOFF')
  LEFT JOIN don_van_chuyen s ON s.id = st.don_id AND s.trang_thai_hien_tai = 'DELIVERED'
  GROUP BY r.id;
COMMIT;
