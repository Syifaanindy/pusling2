import '../utils/format.dart';

/// Obat = dokumen master koleksi `Obat` di Firestore, stoknya di dokumen
/// terpisah `StokObat` (`stokSekarang` dipetakan dari `stokAkhir`).
/// Field tambahan opsional agar pemakaian lama (dummy `data_obat.dart`)
/// tetap kompatibel.
class Obat {
  String kodeKFA;
  String nama;
  String berat;
  String bentuk;
  int stokAwal;
  int stokSekarang;
  String? idObat;
  double? harga;
  bool statusAktif;

  Obat({
    required this.kodeKFA,
    required this.nama,
    required this.berat,
    required this.bentuk,
    required this.stokAwal,
    required this.stokSekarang,
    this.idObat,
    this.harga,
    this.statusAktif = true,
  });

  /// Dokumen `Obat` (+ field stok bila digabung dari `StokObat`) -> Obat.
  /// Nama obat di Firestore adalah `namaObat`.
  factory Obat.fromMap(String docId, Map<String, dynamic> map) => Obat(
    idObat: (map['idObat'] ?? docId).toString(),
    kodeKFA: (map['kodeKFA'] ?? '').toString(),
    nama: (map['namaObat'] ?? map['nama'] ?? '').toString(),
    berat: (map['berat'] ?? '').toString(),
    bentuk: (map['bentuk'] ?? '').toString(),
    harga: map['harga'] is num ? (map['harga'] as num).toDouble() : null,
    statusAktif: keBool(map['statusAktif'] ?? true),
    stokAwal: keInt(map['stokAwal']),
    stokSekarang: keInt(map['stokAkhir'] ?? map['stokSekarang']),
  );

  /// Field dokumen master `Obat` untuk ditulis ke Firestore/SQLite (payload).
  Map<String, dynamic> toMapObat() => {
    'idObat': idObat,
    'kodeKFA': kodeKFA,
    'namaObat': nama,
    'harga': harga,
    'berat': berat,
    'bentuk': bentuk,
    'statusAktif': statusAktif,
  };

  /// Payload gabungan untuk cache SQLite (master + stok).
  Map<String, dynamic> toMap() => {
    ...toMapObat(),
    'stokAwal': stokAwal,
    'stokAkhir': stokSekarang,
  };
}
