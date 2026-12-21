// Fungsi format yang dipakai di banyak halaman (padanan EMBIM).

/// 750000 -> "Rp 750.000"
String formatRupiah(int nilai) {
  final angka = nilai.toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]}.',
  );
  return 'Rp $angka';
}

const _bulan = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

const _bulanPanjang = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

const _hari = [
  'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu',
];

/// DateTime -> "13 Mei 2026"
String formatTanggal(DateTime t) => '${t.day} ${_bulan[t.month - 1]} ${t.year}';

/// DateTime -> "13 Mei 2026" dengan nama bulan lengkap
String formatTanggalPanjang(DateTime t) =>
    '${t.day.toString().padLeft(2, '0')} ${_bulanPanjang[t.month - 1]} ${t.year}';

/// DateTime -> "Rabu, 13 Mei"
String formatHariTanggal(DateTime t) =>
    '${_hari[t.weekday - 1]}, ${t.day} ${_bulan[t.month - 1]}';

/// Rentang tanggal -> "13 Mei — 15 Mei 2026"
String formatRentang(DateTime awal, DateTime akhir) =>
    '${awal.day} ${_bulan[awal.month - 1]} — ${formatTanggal(akhir)}';

/// DateTime -> "2026-05-13" (format kolom DATE di SQLite)
String tanggalSql(DateTime t) =>
    '${t.year.toString().padLeft(4, '0')}-'
    '${t.month.toString().padLeft(2, '0')}-'
    '${t.day.toString().padLeft(2, '0')}';

/// "2026-05-13" atau "2026-05-13 07:00:00" -> DateTime
DateTime parseTanggal(String teks) => DateTime.parse(teks.replaceFirst(' ', 'T'));

/// "07:00:00" atau "07:00" -> "07.00"
String jamPendek(String jam) {
  final bagian = jam.split(':');
  if (bagian.length < 2) return jam;
  return '${bagian[0].padLeft(2, '0')}.${bagian[1].padLeft(2, '0')}';
}

/// "07:00:00" -> jumlah menit sejak 00:00 (420)
int menitDariJam(String jam) {
  final bagian = jam.split(':');
  return int.parse(bagian[0]) * 60 + int.parse(bagian[1]);
}

/// Mengambil angka dari Firestore/SQLite (kadang angka datang sebagai teks).
int keInt(Object? nilai, [int bawaan = 0]) {
  if (nilai == null) return bawaan;
  if (nilai is num) return nilai.toInt();
  return int.tryParse(nilai.toString()) ?? bawaan;
}

/// Nilai bool / 1 / '1' -> bool
bool keBool(Object? nilai) => nilai == true || nilai == 1 || nilai == '1';
