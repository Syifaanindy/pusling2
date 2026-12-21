import 'local_database.dart';

/// CRUD tabel SQLite `notifikasi_jadwal` (penyimpanan internal).
/// Padanan `data/local/notifikasi_dao.dart` di EMBIM.
class NotifikasiDao {
  const NotifikasiDao();

  static const _tabel = 'notifikasi_jadwal';

  /// CREATE: menyimpan jadwal pengingat untuk satu jadwal Pusling+.
  Future<void> simpan({
    required String judul,
    required String waktu,
    String? isi,
    String? idJadwal,
  }) async {
    final db = await LocalDatabase.instance.database;
    await db.insert(_tabel, {
      'judul': judul,
      'isi': isi,
      'waktu': waktu,
      'id_jadwal': idJadwal,
    });
  }

  /// READ: semua pengingat, paling baru disimpan di atas.
  Future<List<Map<String, dynamic>>> ambilSemua() async {
    final db = await LocalDatabase.instance.database;
    return db.query(_tabel, orderBy: 'id_notifikasi DESC');
  }

  /// DELETE: menghapus pengingat milik satu jadwal (mis. jadwal dibatalkan).
  Future<void> hapusUntukJadwal(String idJadwal) async {
    final db = await LocalDatabase.instance.database;
    await db.delete(_tabel, where: 'id_jadwal = ?', whereArgs: [idJadwal]);
  }
}
