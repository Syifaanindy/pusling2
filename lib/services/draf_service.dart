import '../data/local/draf_dao.dart';

/// Draf pendaftaran di SQLite (internal). Padanan `services/draf_service.dart`
/// EMBIM: form disimpan sebagai draf lokal dulu, dikirim ke Firestore oleh
/// halaman pendaftaran, lalu draf dihapus (`hapus` dipanggil setelah
/// transaksi Firestore berhasil — saat halaman pendaftaran dimigrasi).
class DrafService {
  const DrafService();

  final _draf = const DrafDao();

  /// CREATE (internal): menyimpan draf form pendaftaran.
  Future<Map<String, dynamic>> simpan(Map<String, dynamic> payload) =>
      _draf.buat(payload);

  /// UPDATE (internal): mengganti payload draf aktif.
  Future<Map<String, dynamic>> ubah(Map<String, dynamic> payload) =>
      _draf.ubah(payload);

  /// READ (internal): draf aktif, atau null bila tidak ada.
  Future<Map<String, dynamic>?> ambilAktif() => _draf.ambilAktif();

  /// DELETE (internal): menghapus draf (dibatalkan / sudah terkirim).
  Future<void> hapus() => _draf.hapus();
}
