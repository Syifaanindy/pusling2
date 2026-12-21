import 'api_service.dart';

/// Angka dashboard semua peran dari satu endpoint (external).
class StatistikService {
  const StatistikService();

  /// READ: {totalPasien, pasienHariIni, pasienMenunggu, pasienDiperiksa,
  /// pasienSelesai, resepMenunggu, obatAktif, obatNonaktif, totalJadwal,
  /// totalLayanan} — dihitung di server MySQL.
  Future<Map<String, dynamic>> ambil() async {
    return ApiService.panggil((api) => api.statistik());
  }
}
