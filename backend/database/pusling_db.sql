-- =====================================================================
-- DATABASE EXTERNAL Pusling+ (MySQL di XAMPP)
-- Struktur tabel mengikuti koleksi Firestore lama (Users, Pasien,
-- Pendaftaran, AsesmenAwal, Transaksi, Obat, StokObat, Resep,
-- RekamMedis, jadwal_pusling, Layanan, Counters).
-- Cara pakai: nyalakan XAMPP (MySQL) -> buka phpMyAdmin -> Import file
-- ini, atau copy-paste ke tab SQL. File ini membuat database
-- `pusling_db` sekaligus mengisinya dengan data awal.
-- =====================================================================

DROP DATABASE IF EXISTS pusling_db;
CREATE DATABASE pusling_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE pusling_db;

-- ---------------------------------------------------------------------
-- 1. pengguna : akun login semua peran (pengganti koleksi Users)
-- ---------------------------------------------------------------------
CREATE TABLE pengguna (
  id_pengguna  INT AUTO_INCREMENT PRIMARY KEY,
  nama         VARCHAR(100) NOT NULL,
  email        VARCHAR(100) NOT NULL UNIQUE,
  no_telepon   VARCHAR(20),
  kata_sandi   VARCHAR(255) NOT NULL,          -- hash bcrypt, tidak pernah dikirim ke aplikasi
  role         ENUM('petugas', 'dokter', 'apoteker', 'puskesmas') NOT NULL DEFAULT 'petugas',
  dibuat_pada  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- ---------------------------------------------------------------------
-- 2. pasien : antrean & data pasien (pengganti koleksi Pasien)
--    id_pasien teks "P00001" memakai counter di tabel counters.
-- ---------------------------------------------------------------------
CREATE TABLE pasien (
  id_pasien       VARCHAR(10) PRIMARY KEY,
  nik             VARCHAR(20),
  nama            VARCHAR(100) NOT NULL,
  status_bpjs     VARCHAR(30),
  umur            INT          NOT NULL,
  kategori_pasien VARCHAR(30),
  nomor_antrean   VARCHAR(10)  NOT NULL,
  status          ENUM('Menunggu', 'Diperiksa', 'Selesai') NOT NULL DEFAULT 'Menunggu',
  created_at      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- ---------------------------------------------------------------------
-- 3. counters : nomor urut idPasien (pengganti koleksi Counters)
-- ---------------------------------------------------------------------
CREATE TABLE counters (
  nama        VARCHAR(30) PRIMARY KEY,
  last_number INT NOT NULL DEFAULT 0
);

-- ---------------------------------------------------------------------
-- 4. jadwal_pusling : jadwal kegiatan (pengganti koleksi jadwal_pusling)
-- ---------------------------------------------------------------------
CREATE TABLE jadwal_pusling (
  id_jadwal   INT AUTO_INCREMENT PRIMARY KEY,
  lokasi      VARCHAR(150) NOT NULL,
  petugas     VARCHAR(100),
  tanggal     DATE         NOT NULL,
  waktu       VARCHAR(20),
  wilayah     VARCHAR(100),
  dibuat_pada DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- ---------------------------------------------------------------------
-- 5. pendaftaran : jembatan pasien <-> jadwal (pengganti koleksi Pendaftaran)
-- ---------------------------------------------------------------------
CREATE TABLE pendaftaran (
  id_pendaftaran INT AUTO_INCREMENT PRIMARY KEY,
  id_pasien      VARCHAR(10) NOT NULL,
  id_jadwal      INT         NULL,
  id_user        INT         NOT NULL,
  id_pelayanan   JSON        NOT NULL,  -- array id_layanan terpilih, mis [1,3]
  waktu_daftar   DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_pendaftaran_pasien FOREIGN KEY (id_pasien)
    REFERENCES pasien (id_pasien) ON DELETE CASCADE,
  CONSTRAINT fk_pendaftaran_jadwal FOREIGN KEY (id_jadwal)
    REFERENCES jadwal_pusling (id_jadwal) ON DELETE SET NULL,
  CONSTRAINT fk_pendaftaran_user FOREIGN KEY (id_user)
    REFERENCES pengguna (id_pengguna)
);

-- ---------------------------------------------------------------------
-- 6. asesmen_awal : pemeriksaan awal petugas (pengganti AsesmenAwal)
-- ---------------------------------------------------------------------
CREATE TABLE asesmen_awal (
  id_asesmen     INT AUTO_INCREMENT PRIMARY KEY,
  id_pendaftaran INT NOT NULL,
  id_pasien      VARCHAR(10) NOT NULL,
  bb             DOUBLE,
  tb             DOUBLE,
  tekanan_darah  VARCHAR(20),
  catatan_awal   TEXT,
  created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_asesmen_pendaftaran FOREIGN KEY (id_pendaftaran)
    REFERENCES pendaftaran (id_pendaftaran) ON DELETE CASCADE,
  CONSTRAINT fk_asesmen_pasien FOREIGN KEY (id_pasien)
    REFERENCES pasien (id_pasien) ON DELETE CASCADE
);

-- ---------------------------------------------------------------------
-- 7. layanan : jenis layanan & tarif (pengganti koleksi Layanan)
-- ---------------------------------------------------------------------
CREATE TABLE layanan (
  id_layanan    INT AUTO_INCREMENT PRIMARY KEY,
  nama_layanan  VARCHAR(100) NOT NULL,
  harga_layanan INT          NOT NULL DEFAULT 0,
  kategori      VARCHAR(50)
);

-- ---------------------------------------------------------------------
-- 8. transaksi : biaya sekali per pendaftaran (pengganti koleksi Transaksi)
-- ---------------------------------------------------------------------
CREATE TABLE transaksi (
  id_transaksi   INT AUTO_INCREMENT PRIMARY KEY,
  id_pendaftaran INT NOT NULL,
  id_user        INT NOT NULL,
  total_biaya    INT NOT NULL DEFAULT 0,
  created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_transaksi_pendaftaran FOREIGN KEY (id_pendaftaran)
    REFERENCES pendaftaran (id_pendaftaran) ON DELETE CASCADE,
  CONSTRAINT fk_transaksi_user FOREIGN KEY (id_user)
    REFERENCES pengguna (id_pengguna)
);

-- ---------------------------------------------------------------------
-- 9. obat : data master obat (pengganti koleksi Obat)
-- ---------------------------------------------------------------------
CREATE TABLE obat (
  id_obat      INT AUTO_INCREMENT PRIMARY KEY,
  kode_kfa     VARCHAR(30)  UNIQUE,
  nama_obat    VARCHAR(150) NOT NULL,
  harga        DOUBLE,
  berat        VARCHAR(50),
  bentuk       VARCHAR(50),
  status_aktif TINYINT(1)   NOT NULL DEFAULT 1,
  dibuat_pada  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- ---------------------------------------------------------------------
-- 10. stok_obat : stok per kegiatan (pengganti koleksi StokObat)
-- ---------------------------------------------------------------------
CREATE TABLE stok_obat (
  id_stok_obat INT AUTO_INCREMENT PRIMARY KEY,
  id_obat      INT NOT NULL,
  id_jadwal    INT NULL,
  id_user      INT NULL,
  stok_awal    INT NOT NULL DEFAULT 0,
  stok_akhir   INT NOT NULL DEFAULT 0,
  dibuat_pada  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_stok_obat FOREIGN KEY (id_obat)
    REFERENCES obat (id_obat) ON DELETE CASCADE,
  CONSTRAINT fk_stok_jadwal FOREIGN KEY (id_jadwal)
    REFERENCES jadwal_pusling (id_jadwal) ON DELETE SET NULL,
  CONSTRAINT fk_stok_user FOREIGN KEY (id_user)
    REFERENCES pengguna (id_pengguna) ON DELETE SET NULL
);

-- ---------------------------------------------------------------------
-- 11. resep : resep dokter untuk apoteker (pengganti koleksi Resep)
-- ---------------------------------------------------------------------
CREATE TABLE resep (
  id_resep      INT AUTO_INCREMENT PRIMARY KEY,
  id_pasien     VARCHAR(10) NOT NULL,
  id_dokter     INT NULL,
  id_jadwal     INT NULL,
  nomor_antrean VARCHAR(10),
  nama_pasien   VARCHAR(100),
  catatan       TEXT,
  status_resep  VARCHAR(30) NOT NULL DEFAULT 'menunggu',
  obat_list     JSON,  -- daftar obat+jumlah, mis [{"idObat":1,"jumlah":2}]
  dibuat_pada   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_resep_pasien FOREIGN KEY (id_pasien)
    REFERENCES pasien (id_pasien) ON DELETE CASCADE
);

-- ---------------------------------------------------------------------
-- 12. rekam_medis : catatan pemeriksaan (pengganti koleksi RekamMedis)
-- ---------------------------------------------------------------------
CREATE TABLE rekam_medis (
  id_rekam_medis INT AUTO_INCREMENT PRIMARY KEY,
  id_pasien      VARCHAR(10) NOT NULL,
  nomor_antrean  VARCHAR(10),
  nama_pasien    VARCHAR(100),
  data           JSON,  -- seluruh isi form rekam medis apa adanya
  dibuat_pada    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_rekam_pasien FOREIGN KEY (id_pasien)
    REFERENCES pasien (id_pasien) ON DELETE CASCADE
);

-- =====================================================================
-- DATA AWAL
-- =====================================================================

-- Akun contoh (kata sandi di-hash bcrypt; ganti sebelum dipakai sungguhan):
--   petugas@pusling.id / petugas123    (role petugas)
--   dokter@pusling.id / dokter123      (role dokter)
--   apoteker@pusling.id / apoteker123  (role apoteker)
--   puskesmas@pusling.id / puskesmas123(role puskesmas)
INSERT INTO pengguna (nama, email, no_telepon, kata_sandi, role) VALUES
  ('Petugas Pusling', 'petugas@pusling.id', '081200000001',
   '$2a$10$QXhi/fv/bH77tR/boxq47O.lxfedl5WlPikLN2wf.t9PpoQeNV1u2', 'petugas'),
  ('Dokter Pusling', 'dokter@pusling.id', '081200000002',
   '$2a$10$59M4iFHS.zXW47aPHbf1XeSnmE8Ocg.GNm.C1wU8ASPAUgvYX2q6q', 'dokter'),
  ('Apoteker Pusling', 'apoteker@pusling.id', '081200000003',
   '$2a$10$y16E7vzmybBUTqb1ck6CW.VSSq1O2fu1KHnNfP7FdldrFAuV8umX6', 'apoteker'),
  ('Admin Puskesmas', 'puskesmas@pusling.id', '081200000004',
   '$2a$10$ng2ywLf8sUIsRLmFwbzfReWvZmnaHglC8j5vQAyipd5UlCFDW7t2O', 'puskesmas');

INSERT INTO layanan (nama_layanan, harga_layanan, kategori) VALUES
  ('Pemeriksaan Umum', 25000, 'Pemeriksaan'),
  ('Pemeriksaan Ibu Hamil', 35000, 'Pemeriksaan'),
  ('Imunisasi', 15000, 'Imunisasi'),
  ('KB', 20000, 'Keluarga Berencana');

INSERT INTO jadwal_pusling (lokasi, petugas, tanggal, waktu, wilayah) VALUES
  ('Balai Desa Sukamaju', 'Petugas Pusling', CURDATE(), '08.00', 'Sukamaju'),
  ('Posyandu Melati', 'Petugas Pusling', DATE_ADD(CURDATE(), INTERVAL 7 DAY), '09.00', 'Melati');

INSERT INTO obat (kode_kfa, nama_obat, harga, berat, bentuk, status_aktif) VALUES
  ('93000001', 'Paracetamol', 5000, '500 mg', 'Tablet', 1),
  ('93000002', 'Amoxicillin', 12000, '500 mg', 'Kapsul', 1),
  ('93000003', 'Vitamin C', 8000, '100 mg', 'Tablet', 1);

INSERT INTO stok_obat (id_obat, id_jadwal, id_user, stok_awal, stok_akhir) VALUES
  (1, 1, 1, 120, 120),
  (2, 1, 1, 80, 80),
  (3, 1, 1, 60, 60);
