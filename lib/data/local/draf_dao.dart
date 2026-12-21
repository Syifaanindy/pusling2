import 'dart:convert';

import 'local_database.dart';

/// CRUD tabel SQLite `draf_pendaftaran` (penyimpanan internal).
/// Padanan `data/local/draf_dao.dart` di EMBIM: satu draf aktif dalam
/// satu waktu; payload adalah Map field form apa adanya (JSON).
class DrafDao {
  const DrafDao();

  static const _tabel = 'draf_pendaftaran';

  /// CREATE: membuat draf baru. Draf lama dihapus dulu karena aplikasi
  /// hanya menyusun satu pendaftaran dalam satu waktu.
  Future<Map<String, dynamic>> buat(Map<String, dynamic> payload) async {
    final db = await LocalDatabase.instance.database;
    await db.transaction((txn) async {
      await txn.delete(_tabel);
      final sekarang = DateTime.now().toIso8601String();
      await txn.insert(_tabel, {
        'payload': jsonEncode(payload),
        'dibuat_pada': sekarang,
        'diubah_pada': sekarang,
      });
    });
    return (await ambilAktif())!;
  }

  /// READ: draf aktif yang terakhir dibuat.
  Future<Map<String, dynamic>?> ambilAktif() async {
    final db = await LocalDatabase.instance.database;
    final rows = await db.query(_tabel, orderBy: 'id_draf DESC', limit: 1);
    if (rows.isEmpty) return null;
    return jsonDecode(rows.first['payload'] as String) as Map<String, dynamic>;
  }

  /// UPDATE: mengganti payload draf aktif.
  Future<Map<String, dynamic>> ubah(Map<String, dynamic> payload) async {
    final db = await LocalDatabase.instance.database;
    await db.update(_tabel, {
      'payload': jsonEncode(payload),
      'diubah_pada': DateTime.now().toIso8601String(),
    });
    return (await ambilAktif())!;
  }

  /// DELETE: menghapus draf (dibatalkan atau setelah terkirim ke Firestore).
  Future<void> hapus() async {
    final db = await LocalDatabase.instance.database;
    await db.delete(_tabel);
  }
}
