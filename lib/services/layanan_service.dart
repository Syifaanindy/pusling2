import 'api_service.dart';

/// Layanan: CRUD di MySQL lewat API (external).
class LayananService {
  const LayananService();

  /// READ: semua layanan.
  Future<List<Map<String, dynamic>>> daftar() async {
    final rows = await ApiService.panggil((api) => api.daftarLayanan());
    return rows.map((e) => e as Map<String, dynamic>).toList();
  }

  /// CREATE: layanan baru {namaLayanan, hargaLayanan, kategori}.
  Future<Map<String, dynamic>> buat(Map<String, dynamic> payload) async {
    return ApiService.panggil((api) => api.buatLayanan(payload));
  }

  /// UPDATE: mengubah layanan.
  Future<Map<String, dynamic>> ubah(
    int idLayanan,
    Map<String, dynamic> payload,
  ) async {
    return ApiService.panggil((api) => api.ubahLayanan(idLayanan, payload));
  }

  /// DELETE: menghapus layanan.
  Future<Map<String, dynamic>> hapus(int idLayanan) async {
    return ApiService.panggil((api) => api.hapusLayanan(idLayanan));
  }
}
