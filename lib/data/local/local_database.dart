import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

// Import bersyarat: versi web dipakai hanya saat build untuk Chrome.
import 'db_factory_stub.dart'
    if (dart.library.js_interop) 'db_factory_web.dart';

/// PENYIMPANAN INTERNAL: database SQLite `pusling_lokal.db` di perangkat.
///
/// Pola sama seperti `data/local/local_database.dart` di EMBIM. Isinya data
/// yang hanya perlu ada di perangkat ini:
/// - sesi_pengguna   : pengguna yang sedang login (dari MySQL) (+ role)
/// - draf_pendaftaran: formulir pendaftaran yang belum dikirim ke Firestore
///   (payload disimpan sebagai JSON agar mengikuti field form apa adanya)
/// - notifikasi_jadwal: pengingat jadwal Pusling+ di perangkat ini
/// - cache_pasien / cache_obat: salinan dokumen Firestore terakhir yang
///   dibaca/ditulis service, supaya data tetap bisa dibuka offline
///   (payload JSON = `toMap()` model, doc_id = id baris MySQL)
///
/// Data utama (pasien, obat, resep, jadwal, dst.) tetap di Firestore;
/// tabel cache_* hanya salinan lokalnya, ditulis service setelah
/// save/read API berhasil (MySQL) (pola dual-write seperti EMBIM).
class LocalDatabase {
  LocalDatabase._();
  static final LocalDatabase instance = LocalDatabase._();

  static const _namaFile = 'pusling_lokal.db';
  static const _versi = 3;

  Database? _db;

  Future<Database> get database async => _db ??= await _buka();

  Future<Database> _buka() async {
    final factory = pilihDatabaseFactory();
    final lokasi = kIsWeb
        ? _namaFile
        : p.join(await factory.getDatabasesPath(), _namaFile);

    return factory.openDatabase(
      lokasi,
      options: OpenDatabaseOptions(
        version: _versi,
        // Mengaktifkan foreign key agar ON DELETE CASCADE berjalan.
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: _buatTabel,
        onUpgrade: (db, versiLama, versiBaru) async {
          if (versiLama < 2) await _buatTabelCache(db);
          if (versiLama < 3) {
            // Sesi lama berbasis uid Firebase -> diganti id_pengguna MySQL.
            await db.execute('DROP TABLE IF EXISTS sesi_pengguna');
            await db.execute('''
              CREATE TABLE sesi_pengguna (
                id_pengguna INTEGER PRIMARY KEY,
                nama        TEXT,
                email       TEXT NOT NULL,
                no_telepon  TEXT,
                role        TEXT NOT NULL,
                login_pada  TEXT NOT NULL
              )
            ''');
          }
        },
      ),
    );
  }

  Future<void> _buatTabel(Database db, int versi) async {
    await db.execute('''
      CREATE TABLE sesi_pengguna (
        id_pengguna INTEGER PRIMARY KEY,
        nama        TEXT,
        email       TEXT NOT NULL,
        no_telepon  TEXT,
        role        TEXT NOT NULL,
        login_pada  TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE draf_pendaftaran (
        id_draf      INTEGER PRIMARY KEY AUTOINCREMENT,
        payload      TEXT NOT NULL,
        dibuat_pada  TEXT NOT NULL,
        diubah_pada  TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE notifikasi_jadwal (
        id_notifikasi INTEGER PRIMARY KEY AUTOINCREMENT,
        judul         TEXT NOT NULL,
        isi           TEXT,
        waktu         TEXT NOT NULL,
        id_jadwal     TEXT
      )
    ''');

    await _buatTabelCache(db);
  }

  /// Tabel cache salinan Firestore (versi 2+): payload JSON + id dokumen.
  Future<void> _buatTabelCache(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS cache_pasien (
        doc_id       TEXT PRIMARY KEY,
        payload      TEXT NOT NULL,
        diubah_pada  TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS cache_obat (
        doc_id       TEXT PRIMARY KEY,
        payload      TEXT NOT NULL,
        diubah_pada  TEXT NOT NULL
      )
    ''');
  }
}
