import 'api_service.dart';

/// Pendaftaran pasien: satu transaksi di server MySQL (counter idPasien,
/// nomor antrean, total biaya, Pasien+Pendaftaran+Transaksi+AsesmenAwal).
/// Padanan transaksi Firestore lama di pendaftaran.dart.
class PendaftaranService {
  const PendaftaranService();

  /// CREATE (external): mendaftarkan pasien baru.
  /// Payload mengikuti field form pendaftaran (lihat pendaftaran.dart).
  Future<Map<String, dynamic>> buat(Map<String, dynamic> payload) async {
    return ApiService.panggil((api) => api.buatPendaftaran(payload));
  }

  /// READ (external): pendaftaran terakhir milik pasien (untuk edit).
  Future<Map<String, dynamic>> ambil(String idPasien) async {
    return ApiService.panggil((api) => api.ambilPendaftaran(idPasien));
  }

  /// UPDATE (external): mengubah data pasien + asesmen awalnya.
  Future<Map<String, dynamic>> ubah(
    String idPasien,
    Map<String, dynamic> payload,
  ) async {
    return ApiService.panggil((api) => api.ubahPendaftaran(idPasien, payload));
  }
}
