import 'package:flutter/foundation.dart';

import '../data/local/sesi_dao.dart';
import '../models/pengguna.dart';
import 'api_service.dart';

/// Mengatur akun: Login ke API MySQL (external), lalu menyimpan sesi di
/// SQLite (internal) supaya pengguna tetap masuk saat aplikasi dibuka
/// kembali. Sama seperti `services/auth_service.dart` di EMBIM.
///
/// Pengecekan role sekarang dilakukan di server (backend membandingkan
/// role yang dipilih di layar login dengan role akun di MySQL), sama
/// seperti perilaku lama saat masih memakai Firebase.
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final _sesi = const SesiDao();

  /// Pengguna yang sedang login. Widget bisa "mendengarkan" perubahan ini.
  final ValueNotifier<Pengguna?> penggunaAktif = ValueNotifier(null);

  Pengguna? get pengguna => penggunaAktif.value;
  bool get sudahLogin => penggunaAktif.value != null;

  /// READ (internal): dipanggil sekali di main() saat aplikasi dibuka.
  Future<void> muatSesi() async {
    try {
      final row = await _sesi.ambil();
      if (row != null) penggunaAktif.value = Pengguna.fromLocal(row);
    } catch (e) {
      debugPrint('Gagal membaca sesi lokal: $e');
    }
  }

  /// READ (external) lalu CREATE (internal): login dan simpan sesi.
  /// Mengembalikan Pengguna; error sudah berbahasa Indonesia (ApiException).
  Future<Pengguna> login(
    String email,
    String kataSandi, {
    required String roleDipilih,
  }) async {
    final json = await ApiService.panggil(
      (api) => api.login({
        'email': email,
        'kata_sandi': kataSandi,
        'role': roleDipilih,
      }),
    );
    final akun = Pengguna.fromJson(json);
    await _sesi.simpan(akun.toLocal(DateTime.now().toIso8601String()));
    penggunaAktif.value = akun;
    return akun;
  }

  /// UPDATE (external) lalu UPDATE (internal): mengubah profil pengguna.
  Future<Pengguna> ubahProfil({
    required String nama,
    String? noTelepon,
  }) async {
    final id = penggunaAktif.value!.idPengguna;
    final json = await ApiService.panggil(
      (api) => api.ubahPengguna(id, {'nama': nama, 'no_telepon': noTelepon}),
    );
    final akun = Pengguna.fromJson(json);
    await _sesi.hapus();
    await _sesi.simpan(akun.toLocal(DateTime.now().toIso8601String()));
    penggunaAktif.value = akun;
    return akun;
  }

  /// DELETE (internal): keluar dari akun.
  Future<void> logout() async {
    await _sesi.hapus();
    penggunaAktif.value = null;
  }
}
