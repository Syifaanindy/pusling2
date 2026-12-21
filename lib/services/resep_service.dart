import 'api_service.dart';

/// Resep & rekam medis: simpan/baca lewat API (external).
/// Pembuatan resep di server sekaligus mengurangi stok obat dan mengubah
/// status pasien — sama seperti batch lama di resep_page.dart.
class ResepService {
  const ResepService();

  /// CREATE: resep baru (obatList berisi idObat, namaObat, jumlah, aturan).
  Future<Map<String, dynamic>> buat(Map<String, dynamic> payload) async {
    return ApiService.panggil((api) => api.buatResep(payload));
  }

  /// READ: daftar resep, boleh difilter statusResep dan/atau idPasien.
  Future<List<Map<String, dynamic>>> daftar({
    String? statusResep,
    String? idPasien,
  }) async {
    final rows = await ApiService.panggil(
      (api) => api.daftarResep(statusResep: statusResep, idPasien: idPasien),
    );
    return rows.map((e) => e as Map<String, dynamic>).toList();
  }

  /// UPDATE: mengubah status resep (mis. menunggu -> selesai).
  Future<Map<String, dynamic>> ubahStatus(int idResep, String status) async {
    return ApiService.panggil(
      (api) => api.ubahStatusResep(idResep, {'statusResep': status}),
    );
  }

  /// CREATE: menyimpan rekam medis pasien (payload form apa adanya).
  Future<Map<String, dynamic>> buatRekamMedis(
    Map<String, dynamic> payload,
  ) async {
    return ApiService.panggil((api) => api.buatRekamMedis(payload));
  }

  /// DELETE: menghapus satu rekam medis.
  Future<Map<String, dynamic>> hapusRekamMedis(int idRekamMedis) async {
    return ApiService.panggil((api) => api.hapusRekamMedis(idRekamMedis));
  }

  /// READ: riwayat rekam medis satu pasien.
  Future<List<Map<String, dynamic>>> daftarRekamMedis(String idPasien) async {
    final rows = await ApiService.panggil(
      (api) => api.daftarRekamMedis(idPasien),
    );
    return rows.map((e) => e as Map<String, dynamic>).toList();
  }
}
