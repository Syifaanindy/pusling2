import 'dart:convert';

import 'package:sqflite/sqflite.dart' show ConflictAlgorithm;

import '../../models/pasien.dart';
import 'local_database.dart';

/// Cache SQLite `cache_pasien`: salinan dokumen Firestore `Pasien`
/// terakhir yang dibaca/ditulis `PasienService`, untuk dibuka offline.
/// Pola DAO sama seperti `draf_dao.dart` EMBIM (insert/update per doc_id).
class PasienDao {
  const PasienDao();

  static const _tabel = 'cache_pasien';

  /// CREATE/UPDATE: menyimpan salinan terbaru daftar pasien (satu transaksi).
  Future<void> simpanSemua(List<Pasien> daftar) async {
    final db = await LocalDatabase.instance.database;
    final sekarang = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await txn.delete(_tabel);
      for (final pasien in daftar) {
        await txn.insert(_tabel, {
          'doc_id': pasien.idPasien,
          'payload': jsonEncode(pasien.toMap()),
          'diubah_pada': sekarang,
        });
      }
    });
  }

  /// CREATE/UPDATE satu pasien (mis. setelah statusnya diubah di Firestore).
  Future<void> simpanSatu(Pasien pasien) async {
    final db = await LocalDatabase.instance.database;
    await db.insert(
      _tabel,
      {
        'doc_id': pasien.idPasien,
        'payload': jsonEncode(pasien.toMap()),
        'diubah_pada': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// READ: semua pasien dari cache lokal (urutan penyimpanan terakhir).
  Future<List<Pasien>> ambilSemua() async {
    final db = await LocalDatabase.instance.database;
    final rows = await db.query(_tabel, orderBy: 'diubah_pada DESC');
    return [
      for (final row in rows)
        Pasien.fromMap(
          row['doc_id'] as String,
          jsonDecode(row['payload'] as String) as Map<String, dynamic>,
        ),
    ];
  }
}
