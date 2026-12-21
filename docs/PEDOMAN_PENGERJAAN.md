# Pedoman Pengerjaan Pusling+ (berdasarkan repo `embim_apps`)

Sumber acuan: https://github.com/kavyar-01/embim_apps (commit `508cdab`, aplikasi rental mobil EMBIM).
Dokumen ini pedoman **pola pengerjaan**, bukan salinan kode.

## Keputusan database project ini (FINAL, ditetapkan pemilik project)

**Struktur folder dan pola kode menyamakan `embim_apps`; databasenya MySQL + SQLite.
Firebase sudah dihapus total dari project ini (tidak ada lagi package/import Firebase).**

| Lapisan | EMBIM (acuan) | Pusling+ (project ini) |
|---|---|---|
| Remote / external | Node.js/Express + MySQL via Dio/Retrofit | **Sama persis**: backend Node.js/Express di `backend/` + MySQL XAMPP (`pusling_db`), Flutter lewat Dio + Retrofit (`data/remote/pusling_api.dart`) |
| Lokal / internal | SQLite via sqflite (`data/local/` + DAO) | **Sama persis**: SQLite `pusling_lokal.db` (`data/local/` + DAO) |
| Koleksi/tabel | `pengguna, mobil, pemesanan, pembayaran, ulasan` | MySQL: `pengguna, pasien, pendaftaran, asesmen_awal, transaksi, counters, jadwal_pusling, layanan, obat, stok_obat, resep, rekam_medis` · SQLite: `sesi_pengguna, draf_pendaftaran, notifikasi_jadwal, cache_pasien, cache_obat` |

Alur bisnis tidak berubah (login per role, pendaftaran, antrean, obat, resep,
rekam medis, jadwal, layanan); yang berubah hanya lapisan databasenya.
Transaksi yang dulu memakai Firestore transaction/batch sekarang dilakukan
server dalam satu transaksi MySQL (pendaftaran, resep, obat+stok).

Menjalankan: nyalakan MySQL XAMPP -> import `backend/database/pusling_db.sql`
di phpMyAdmin -> `cp backend/.env.example backend/.env` -> `npm start` di
`backend/` -> `flutter run -d chrome`. Akun contoh ada di file SQL.

## 1. Pola arsitektur yang ditiru

Struktur `lib/` EMBIM dipisahkan per tanggung jawab. Terapkan padanannya di Pusling+:

```
lib/
  config/            # app_config.dart: tema/warna + nama koleksi (padanan api_config.dart EMBIM)
  data/
    remote/          # dio_client.dart + pusling_api.dart/.g.dart: Dio/Retrofit ke backend MySQL
    local/           # local_database.dart (SQLite), db_factory_stub/web, sesi_dao.dart
  models/            # 1 file per entitas + models.dart (barrel export)
  services/          # 1 service per domain, satu-satunya pintu ke API MySQL + SQLite
  utils/             # format.dart: tanggal/jam/angka berbahasa Indonesia
  widgets/           # status_view.dart: Loading/Error/Empty + tampilkanPesan
  responsive.dart    # Responsif/KontenTengah/GridResponsif (batas 600/1024)
  dokter/ apoteker/ puskesmas/   # halaman per peran (yang sudah ada di Pusling+)
```

Folder fondasi di atas **sudah dibuat** mengikuti struktur EMBIM. Halaman lama tidak
dipindah (file di root `lib/` tetap, perannya tetap), agar import yang sudah ada tidak rusak.

Aturan utama: **halaman tidak memanggil API/SQLite langsung.**
Semua halaman sudah dimigrasi ke service per domain (`AuthService`,
`PasienService`, `ObatService`, `PendaftaranService`, `JadwalService`,
`LayananService`, `ResepService`, `StatistikService`) seperti di EMBIM:
service memanggil API MySQL (external) lewat `ApiService.panggil`, lalu
menyimpan salinan/konteks lokal ke SQLite (internal) lewat DAO.

## 2. Model (dari `lib/models/` EMBIM)

- Satu file per entitas, diexport lewat barrel `models/models.dart`.
- Serialization eksplisit `fromJson`/`toJson`: backend mengirim key camelCase
  (alias SQL), model membaca lewat `fromMap`/`fromJson` dan menulis lewat `toMap`.
- Status disimpan sebagai `enum` + factory `dariDb(String)` dengan fallback aman
  (di EMBIM: `StatusPemesanan.dariDb`). Terapkan untuk status antrean, resep, obat aktif/nonaktif.
- Perhitungan bersama ditaruh di model/mixin, bukan diulang di tiap halaman
  (di EMBIM: `PerhitunganSewa.hitungDurasi()/hitungTotal()`).
- Helper konversi aman dari JSON: `keInt`, `keBool` di `utils/format.dart` EMBIM.
  Backend mengirim angka kadang sebagai teks, jadi helper ini tetap dipakai model.
- Password tidak pernah masuk objek model pengguna (hash bcrypt hanya ada di MySQL).

Kondisi sekarang: `models/pengguna.dart`, `pasien.dart`, `obat.dart` sudah punya
serialization (`fromJson`/`fromMap`/`toMap`). `data_obat.dart`/`data_pasien.dart`
masih berisi data dummy cadangan untuk halaman resep — bukan sumber data utama.

## 3. Service & error handling (dari `lib/services/` + `dio_client.dart` EMBIM)

- Service per domain hanya berisi operasi CRUD + 1-2 aturan bisnis domainnya
  (contoh EMBIM: `PemesananService.konfirmasi/batalkan` sekalian mengurus draft SQLite
  dan notifikasi; `AuthService.login` sekalian menyimpan sesi lokal).
- Semua error diterjemahkan ke **pesan Bahasa Indonesia** di satu tempat:
  `ApiException.dari(...)` di `data/remote/dio_client.dart`, membaca field `pesan` dari JSON error backend — sama seperti EMBIM.
- Sesi login: sama seperti EMBIM, sesi disimpan di SQLite (`sesi_pengguna` via `SesiDao`)
  dan dimuat di `main()` lewat `AuthService.muatSesi()` sebelum `runApp` — sudah terpasang.
  `AuthService` (`services/auth_service.dart`, sudah dibuat) memegang
  `ValueNotifier<Pengguna?> penggunaAktif`; logika cek role dari `Users` di `login.dart`
  lama sudah dipindah ke `AuthService.login` (`login.dart` memakainya langsung).

## 4. Tampilan bersama (dari `widgets/status_view.dart`, `utils/format.dart`, `responsive.dart`)

- `widgets/status_view.dart` (sudah dibuat): `LoadingView`, `ErrorView` (dengan tombol
  *Coba Lagi*), `EmptyView`, dan `tampilkanPesan()`. Pakai di semua daftar (antrean, obat,
  jadwal, pasien) — jangan bespoke per halaman.
- `utils/format.dart` (sudah dibuat): format tanggal Indonesia (`13 Mei 2026`, `Rabu, 13 Mei`),
  rentang tanggal, `tanggalSql`/`parseTanggal`, `jamPendek` (`07.00`), `menitDariJam`,
  `formatRupiah`, `keInt`/`keBool`.
- `responsive.dart` (sudah dibuat): kelas `Responsif` dengan batas `600` (tablet) & `1024`
  (lebar), `KontenTengah`, `GridResponsif`. Adopsi bertahap untuk menggantikan penyesuaian
  `textScaler` ad-hoc per breakpoint di `main.dart` Pusling+.
- Tema: konstanta warna terpusat di `config/app_config.dart` (`primaryColor` 0xFF1689D3,
  `backgroundColor`, `borderColor`, `mutedColor`) dan sudah dipakai `main.dart`;
  `firebase_options.dart` (hasil generate) tetap di root `lib/`.

## 5. Entry point (dari `main.dart` EMBIM)

- Urutan: `ensureInitialized` → muat sesi SQLite (`AuthService.instance.muatSesi()`,
  sudah terpasang) → `runApp`. Tidak ada inisialisasi Firebase lagi.
- `DevicePreview(enabled: !kReleaseMode)` — sudah disamakan dari `enabled: true`.
- Bila `DevicePreview` dipakai, `locale: DevicePreview.locale(context)` dan
  `builder: DevicePreview.appBuilder` wajib keduanya (komentar di `main.dart` EMBIM).
- Routing: EMBIM memakai named routes (`/car_catalog`, `/payment_proof`, ...).
  Pusling+ sekarang `home: LoginPage` + navigasi imperatif per role — boleh dipertahankan,
  tapi destinasi per role selalu lewat satu pemetaan role→halaman di `AuthService`.

## 6. Backend & skema (backend MySQL Pusling+ mengikuti pola EMBIM)

Backend Pusling+ ada di folder `backend/` dengan pola yang sama seperti EMBIM
(`src/db.js` pool mysql2, `src/helpers.js`, `src/routes/*.js` per domain,
error JSON `{pesan}`). Yang tidak ditiru hanya domain EMBIM-nya (mobil,
pembayaran, ulasan) dan folder `web copy`:

- **Skema tertulis**: `backend/database/pusling_db.sql` (tabel, FK `ON DELETE CASCADE`,
  ENUM status, data awal + akun contoh) — padanan `embim_db.sql` EMBIM.
- **Validasi di server**: `helpers.wajib`, hash password bcrypt, dan role diperiksa di
  backend saat login (Pengguna.fromJson di Flutter tidak pernah menerima kata sandi).
- **Transaksi multi-tabel di server**: pendaftaran (Pasien+Pendaftaran+Transaksi+
  AsesmenAwal+counter) dan resep (Resep+stok+status pasien) memakai transaksi MySQL.
- **Route per domain** (`routes/auth.js`, `pasien.js`, `pendaftaran.js`, `obat.js`,
  `jadwal.js`, `resep.js`, `master.js`) berpasangan dengan service per domain di Flutter.
- **Test**: `flutter test` untuk widget login; uji API manual lewat endpoint
  `/api` dan `/api/auth/login` (skrip `backend/tests/uji_api.js`).

## 7. Konvensi penamaan (Bahasa Indonesia, mengikuti EMBIM)

- Nama file & variabel domain dalam Bahasa Indonesia, **snake_case untuk file**
  (`rekam_medis.dart`, `detail_kecocokan_page.dart` di EMBIM). Pusling+ belum konsisten:
  `editObat.dart`, `tambahObat.dart`, `editPendaftar.dart` (camelCase) dan salah ketik
  `apoteker/antian_obat.dart` (seharusnya `antrean_obat.dart`). Rapikan saat menyentuh file itu.
- Jelaskan **READ/WRITE, internal/external** secara singkat di komentar fungsi service
  (gaya komentar EMBIM), bukan komentar panjang.
- Hindari halaman raksasa: halaman EMBIM ada yang 800–1400 baris dan itu **bukan** pola yang
  ditiru — pecah widget (kartu, sheet, form) ke `widgets/` atau file pendamping per halaman
  (pola yang sudah bagus di Pusling+: `apoteker/detail_resep_sheet.dart`).
- Jangan duplikasi halaman yang mirip (EMBIM punya `payment_proof.dart` + `payment_proof2.dart`
  sebagai anti-contoh). Di Pusling+: `laporan.dart` masih kosong (0 baris) — isi atau hapus.

## 8. Urutan penerapan di Pusling+ (perubahan bertahap, jangan big-bang)

Sudah selesai (migrasi Firebase -> MySQL mengikuti struktur EMBIM):

- [x] `backend/` Node.js/Express/MySQL lengkap: `pusling_db.sql`, routes per
      domain, pool mysql2, error JSON `{pesan}`, akun contoh ter-hash bcrypt.
- [x] Flutter: `config/api_config.dart`, `data/remote/dio_client.dart`,
      `pusling_api.dart` + `.g.dart` (manual, pola retrofit), `ApiService`.
- [x] Semua service domain memakai API + cache/persistensi SQLite dual-write;
      semua halaman sudah dimigrasi dari Firebase ke API MySQL.
- [x] Package Firebase dihapus dari `pubspec.yaml`; `firebase_options.dart`
      dihapus; `main.dart` tanpa inisialisasi Firebase.
- [x] `flutter analyze` tanpa error; `flutter test` lulus; endpoint backend
      terverifikasi (login+role, pendaftaran, pasien, obat, statistik).

Langkah berikutnya (opsional, bukan sisa migrasi):

1. Rapikan nama file (snake_case, perbaiki `antian_obat.dart`), putuskan `laporan.dart`.
2. Realtime diganti polling 8 detik; bila perlu ubah interval di service.
3. Tambah unit test model/DAO; pertimbangkan refresh manual (pull-to-refresh).

Catatan SQLite Web: sebelum local database dipakai di Chrome, jalankan sekali
`dart run sqflite_common_ffi_web:setup` (lihat `data/local/db_factory_web.dart`).
Di Android/iOS tidak perlu setup tambahan.
