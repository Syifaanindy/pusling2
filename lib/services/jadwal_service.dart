import 'api_service.dart';

/// Jadwal Pusling: CRUD di MySQL lewat API (external).
class JadwalService {
  const JadwalService();

  /// READ: semua jadwal, tanggal terbaru dulu.
  Future<List<Map<String, dynamic>>> daftar() async {
    final rows = await ApiService.panggil((api) => api.daftarJadwal());
    return rows.map((e) => e as Map<String, dynamic>).toList();
  }

  /// CREATE: jadwal baru. Payload: lokasi, petugas, tanggal, waktu, wilayah.
  Future<Map<String, dynamic>> buat(Map<String, dynamic> payload) async {
    return ApiService.panggil((api) => api.buatJadwal(payload));
  }

  /// UPDATE: mengubah jadwal.
  Future<Map<String, dynamic>> ubah(
    int idJadwal,
    Map<String, dynamic> payload,
  ) async {
    return ApiService.panggil((api) => api.ubahJadwal(idJadwal, payload));
  }

  /// DELETE: menghapus jadwal.
  Future<Map<String, dynamic>> hapus(int idJadwal) async {
    return ApiService.panggil((api) => api.hapusJadwal(idJadwal));
  }
}
