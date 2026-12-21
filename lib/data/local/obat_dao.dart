import 'dart:convert';

import 'package:sqflite/sqflite.dart' show ConflictAlgorithm;

import '../../models/obat.dart';
import 'local_database.dart';

/// Cache SQLite `cache_obat`: salinan dokumen Firestore `Obat` (+ stok
/// dari `StokObat`) terakhir yang dibaca/ditulis `ObatService`, untuk
/// dibuka offline. Pola DAO sama seperti `pasien_dao.dart`.
class ObatDao {
  const ObatDao();

  static const _tabel = 'cache_obat';

  /// CREATE/UPDATE satu obat (mis. setelah batch-commit di Firestore).
  Future<void> simpanSatu(Obat obat) async {
    final db = await LocalDatabase.instance.database;
    await db.insert(
      _tabel,
      {
        'doc_id': obat.idObat,
        'payload': jsonEncode(obat.toMap()),
        'diubah_pada': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// CREATE/UPDATE: menyimpan salinan terbaru daftar obat (satu transaksi).
  Future<void> simpanSemua(List<Obat> daftar) async {
    final db = await LocalDatabase.instance.database;
    final sekarang = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await txn.delete(_tabel);
      for (final obat in daftar) {
        await txn.insert(_tabel, {
          'doc_id': obat.idObat,
          'payload': jsonEncode(obat.toMap()),
          'diubah_pada': sekarang,
        });
      }
    });
  }

  /// READ: semua obat dari cache lokal.
  Future<List<Obat>> ambilSemua() async {
    final db = await LocalDatabase.instance.database;
    final rows = await db.query(_tabel, orderBy: 'doc_id');
    return [
      for (final row in rows)
        Obat.fromMap(
          row['doc_id'] as String,
          jsonDecode(row['payload'] as String) as Map<String, dynamic>,
        ),
    ];
  }
}
