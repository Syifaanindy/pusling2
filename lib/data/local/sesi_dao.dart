import 'local_database.dart';

/// DAO SQLite untuk tabel `sesi_pengguna` (padanan `data/local/sesi_dao.dart`
/// di EMBIM): CREATE/READ/DELETE sesi login di perangkat ini.
class SesiDao {
  const SesiDao();

  Future<void> simpan(Map<String, dynamic> sesi) async {
    final db = await LocalDatabase.instance.database;
    await db.insert('sesi_pengguna', sesi);
  }

  Future<Map<String, dynamic>?> ambil() async {
    final db = await LocalDatabase.instance.database;
    final rows = await db.query('sesi_pengguna', limit: 1);
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> hapus() async {
    final db = await LocalDatabase.instance.database;
    await db.delete('sesi_pengguna');
  }
}
