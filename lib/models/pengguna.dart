import '../utils/format.dart';

/// Pengguna Pusling+ (class diagram) / tabel `pengguna` di MySQL.
/// Kata sandi tidak disimpan di objek ini: hash bcrypt-nya hanya ada di server.
/// Padanan `models/pengguna.dart` di EMBIM (id int dari MySQL, bukan uid Firebase).
class Pengguna {
  const Pengguna({
    required this.idPengguna,
    required this.email,
    required this.role,
    this.nama,
    this.noTelepon,
  });

  final int idPengguna;
  final String? nama;
  final String email;
  final String? noTelepon;

  /// Peran di MySQL: petugas | dokter | apoteker | puskesmas.
  final String role;

  factory Pengguna.fromJson(Map<String, dynamic> json) => Pengguna(
    idPengguna: keInt(json['id_pengguna']),
    nama: json['nama'] as String?,
    email: (json['email'] as String?) ?? '',
    noTelepon: json['no_telepon'] as String?,
    role: ((json['role'] as String?) ?? '').trim().toLowerCase(),
  );

  /// Baris SQLite `sesi_pengguna` -> Pengguna.
  factory Pengguna.fromLocal(Map<String, dynamic> row) => Pengguna(
    idPengguna: keInt(row['id_pengguna']),
    nama: row['nama'] as String?,
    email: row['email'] as String,
    noTelepon: row['no_telepon'] as String?,
    role: row['role'] as String,
  );

  Map<String, dynamic> toLocal(String loginPada) => {
    'id_pengguna': idPengguna,
    'nama': nama,
    'email': email,
    'no_telepon': noTelepon,
    'role': role,
    'login_pada': loginPada,
  };

  String get namaDepan => (nama?.trim().split(' ').firstWhere(
    (kata) => kata.isNotEmpty,
    orElse: () => email.split('@').first,
  ) ?? email.split('@').first);
}
