import 'package:flutter/foundation.dart';

import '../data/local/obat_dao.dart';
import '../models/obat.dart';
import 'api_service.dart';

/// Obat: CRUD di MySQL lewat API (external) + cache SQLite (internal).
/// Padanan service domain EMBIM. Stok awal ditulis server dalam satu
/// transaksi bersama data master obatnya.
class ObatService {
  const ObatService();

  final _cache = const ObatDao();

  /// READ (external): daftar obat. [aktif] null = semua, '1' = aktif saja,
  /// '0' = nonaktif saja. Hasil aktif disimpan ke cache SQLite.
  Future<List<Obat>> daftar({String? aktif}) async {
    final rows = await ApiService.panggil((api) => api.daftarObat(aktif: aktif));
    final daftar = rows
        .map(
          (e) => Obat.fromMap(
            (e as Map<String, dynamic>)['idObat'].toString(),
            e,
          ),
        )
        .toList();
    if (aktif == null || aktif == '1') {
      try {
        await _cache.simpanSemua(daftar.where((o) => o.statusAktif).toList());
      } catch (e) {
        debugPrint('Gagal menyimpan cache obat lokal: $e');
      }
    }
    return daftar;
  }

  /// CREATE (external) lalu CREATE (internal): obat baru + stok awalnya.
  Future<Obat> simpanBaru({
    required String kodeKFA,
    required String nama,
    required String berat,
    required String bentuk,
    required double harga,
    required int stokAwal,
    required String idJadwal,
    required int idUser,
  }) async {
    final json = await ApiService.panggil(
      (api) => api.buatObat({
        'kodeKFA': kodeKFA,
        'namaObat': nama,
        'berat': berat,
        'bentuk': bentuk,
        'harga': harga,
        'stokAwal': stokAwal,
        'idJadwal': idJadwal,
        'idUser': idUser,
      }),
    );
    final obat = Obat(
      idObat: json['idObat']?.toString(),
      kodeKFA: kodeKFA,
      nama: nama,
      berat: berat,
      bentuk: bentuk,
      harga: harga,
      stokAwal: stokAwal,
      stokSekarang: stokAwal,
    );
    try {
      await _cache.simpanSatu(obat);
    } catch (e) {
      debugPrint('Gagal menyimpan cache obat lokal: $e');
    }
    return obat;
  }

  /// UPDATE (external): mengubah field master obat dan/atau stok akhir.
  Future<void> ubah(int idObat, Map<String, dynamic> body) async {
    await ApiService.panggil((api) => api.ubahObat(idObat, body));
  }

  /// UPDATE (external): mengaktifkan/menonaktifkan obat.
  Future<void> ubahStatusAktif(int idObat, bool aktif) async {
    await ApiService.panggil(
      (api) => api.ubahStatusAktifObat(idObat, {'statusAktif': aktif}),
    );
  }

  /// DELETE (external): menghapus obat (stoknya ikut di server).
  Future<void> hapus(int idObat) async {
    await ApiService.panggil((api) => api.hapusObat(idObat));
  }

  /// READ (internal): daftar obat dari cache SQLite (mode offline).
  Future<List<Obat>> ambilDariCache() => _cache.ambilSemua();
}
