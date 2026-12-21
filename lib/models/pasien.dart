/// Pasien = dokumen koleksi `Pasien` di Firestore (id dokumen = idPasien,
/// mis. "P00001"). Field tambahan opsional agar pemakaian lama (dummy di
/// `data_pasien.dart`, halaman resep/rekam medis) tetap kompatibel.
class Pasien {
  String idPasien;
  String nomorAntrean;
  String nama;
  int umur;
  String jenisKelamin;
  String status;
  String? keterangan;
  String? nik;
  String? kategoriPasien;
  String? statusBPJS;

  Pasien({
    required this.idPasien,
    required this.nomorAntrean,
    required this.nama,
    required this.umur,
    this.jenisKelamin = '',
    this.status = 'Menunggu',
    this.keterangan,
    this.nik,
    this.kategoriPasien,
    this.statusBPJS,
  });

  /// Dokumen Firestore -> Pasien. `umur` boleh num atau String ("24 th").
  factory Pasien.fromMap(String docId, Map<String, dynamic> map) {
    final umurMentah = map['umur'];
    final umur = umurMentah is num
        ? umurMentah.toInt()
        : int.tryParse(
                RegExp(r'\d+').firstMatch('$umurMentah')?.group(0) ?? '',
              ) ??
              0;
    return Pasien(
      idPasien: (map['idPasien'] ?? docId).toString(),
      nomorAntrean: (map['nomorAntrean'] ?? '').toString(),
      nama: (map['nama'] ?? '').toString(),
      umur: umur,
      jenisKelamin: (map['jenisKelamin'] ?? map['kategoriPasien'] ?? '')
          .toString(),
      status: (map['status'] ?? 'Menunggu').toString(),
      keterangan: map['kategoriPasien']?.toString(),
      nik: map['nik']?.toString(),
      kategoriPasien: map['kategoriPasien']?.toString(),
      statusBPJS: map['statusBPJS']?.toString(),
    );
  }

  /// Field dokumen `Pasien` untuk ditulis ke Firestore/SQLite (payload JSON).
  /// `createdAt` tidak ikut: diisi serverTimestamp oleh service saat simpan.
  Map<String, dynamic> toMap() => {
    'idPasien': idPasien,
    'nik': nik,
    'nama': nama,
    'statusBPJS': statusBPJS,
    'umur': umur,
    'kategoriPasien': kategoriPasien ?? keterangan,
    'nomorAntrean': nomorAntrean,
    'status': status,
    if (jenisKelamin.isNotEmpty) 'jenisKelamin': jenisKelamin,
  };

  /// Umur tampil "24 th" seperti halaman antrean lama.
  String get umurTampil => '$umur th';
}
