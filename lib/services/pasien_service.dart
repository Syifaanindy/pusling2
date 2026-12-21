import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/local/pasien_dao.dart';
import '../data/remote/dio_client.dart' show ApiException;
import '../models/pasien.dart';
import 'api_service.dart';

/// Pasien: READ/UPDATE di MySQL lewat API (external) + cache SQLite (internal).
/// Padanan service domain EMBIM. MySQL tidak punya realtime seperti
/// Firestore, jadi stream di sini adalah polling berkala ke API.
class PasienService {
  const PasienService();

  final _cache = const PasienDao();

  /// READ (external): semua pasien, terbaru dulu. Hasilnya disimpan ke
  /// cache SQLite (internal) supaya tetap bisa dibuka offline.
  Future<List<Pasien>> daftar({String? status}) async {
    final rows = await ApiService.panggil(
      (api) => api.daftarPasien(status: status),
    );
    final daftar = rows
        .map(
          (e) => Pasien.fromMap(
            (e as Map<String, dynamic>)['idPasien'].toString(),
            e,
          ),
        )
        .toList();
    unawaited(_simpanCache(daftar));
    return daftar;
  }

  /// Stream polling: ambil terbaru sekarang, lalu ulangi tiap [interval].
  /// Pengganti snapshots() Firestore di halaman antrean.
  Stream<List<Pasien>> dengarkanPasien({
    Duration interval = const Duration(seconds: 8),
  }) async* {
    yield await daftar();
    yield* Stream.periodic(interval).asyncMap((_) => daftar());
  }

  /// UPDATE (external) lalu UPDATE (internal): mengubah status antrean.
  /// Gagal cache tidak menggagalkan update yang sudah berhasil di server.
  Future<void> ubahStatus(String idPasien, String statusBaru) async {
    await ApiService.panggil(
      (api) => api.ubahPasien(idPasien, {'status': statusBaru}),
    );
    try {
      final daftar = await _cache.ambilSemua();
      for (final pasien in daftar) {
        if (pasien.idPasien == idPasien) pasien.status = statusBaru;
      }
      await _cache.simpanSemua(daftar);
    } catch (e) {
      debugPrint('Gagal menyelaraskan cache pasien lokal: $e');
    }
  }

  /// READ (external): asesmen awal terakhir pasien; null bila belum ada.
  Future<Map<String, dynamic>?> ambilAsesmenAwal(String idPasien) async {
    try {
      return await ApiService.panggil((api) => api.ambilAsesmen(idPasien));
    } on ApiException catch (e) {
      if (e.kodeStatus == 404) return null;
      rethrow;
    }
  }

  /// READ (internal): daftar pasien dari cache SQLite (mode offline).
  Future<List<Pasien>> ambilDariCache() => _cache.ambilSemua();

  Future<void> _simpanCache(List<Pasien> daftar) async {
    try {
      await _cache.simpanSemua(daftar);
    } catch (e) {
      debugPrint('Gagal menyimpan cache pasien lokal: $e');
    }
  }
}
