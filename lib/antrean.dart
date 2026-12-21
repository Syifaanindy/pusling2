import 'package:flutter/material.dart';
import 'package:device_preview/device_preview.dart';
import 'dart:async';
import 'dashboard.dart';
import 'editPendaftar.dart';
import 'services/api_service.dart';
import 'services/obat_service.dart';
import 'services/pasien_service.dart';
import 'services/resep_service.dart';
import 'apoteker/dashboard_apoteker.dart';
import 'apoteker/detail_resep_sheet.dart';

class PuslingApp extends StatelessWidget {
  const PuslingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Pusling+',
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: const Color(0xFFF3F7FA),
      ),
      home: const AntreanPasienPage(),
    );
  }
}

class Pasien {
  final String docId; // document ID di koleksi Pasien (untuk update status/edit)
  final String nomor; // <- nomorAntrean di MySQL (mis: "A-001")
  String nama; // <- nama
  String umur; // <- umur (int di MySQL) ditampilkan "24 th"
  String keterangan; // <- kategoriPasien ("Dewasa", "Lansia", ...)
  String status; // <- status ("Menunggu", "Diperiksa", "Selesai", ...)

  Pasien({
    required this.docId,
    required this.nomor,
    required this.nama,
    required this.umur,
    required this.keterangan,
    required this.status,
  });


}

class AntreanPasienPage extends StatefulWidget {
  final Function(Pasien pasien)? onPilihPasien;
  final bool isApoteker;

  const AntreanPasienPage({
    super.key,
    this.onPilihPasien,
    this.isApoteker = false,
  });

  @override
  State<AntreanPasienPage> createState() => _AntreanPasienPageState();
}

class _AntreanPasienPageState extends State<AntreanPasienPage> {
  static const Color biru = Color(0xFF168CC4);
  static const Color biruTua = Color(0xFF147EA6);
  static const Color latar = Color(0xFFF3F7FA);
  static const Color abu = Color(0xFF8997A1);
  static const Color garis = Color(0xFFEAF0F4);

  final TextEditingController pencarianController = TextEditingController();

  String filterAktif = 'Semua';
  int halamanAktif = 1;
  int nomorAntreanBerikutnya = 1;

  // Data asli dari API MySQL tabel `pasien` (polling).
  // UI di bawah TIDAK diubah — hanya sumber datanya yang diganti.
  List<Pasien> daftarPasien = [];
  bool sedangMemuat = true;
  String? pesanError;
  StreamSubscription<dynamic>? _langgananPasien;
  final PasienService _pasienService = const PasienService();

  @override
  void initState() {
    super.initState();
    _dengarkanPasien();
  }

  /// Dengarkan koleksi `Pasien` secara realtime, urut waktu kedatangan
  /// (createdAt terbaru dulu, sama seperti dummy A-021 -> A-017).
  void _dengarkanPasien() {
    // Stream dari PasienService (polling API + cache SQLite).
    // Model di sini kelas Pasien lokal (UI), dipetakan dari model service.
    _langgananPasien = _pasienService.dengarkanPasien().listen(
      (daftarModel) {
        final data = daftarModel
            .map(
              (p) => Pasien(
                docId: p.idPasien,
                nomor: p.nomorAntrean,
                nama: p.nama,
                umur: p.umurTampil,
                keterangan: p.kategoriPasien ?? '-',
                status: p.status,
              ),
            )
            .where((p) => p.nomor.isNotEmpty)
            .toList();
        if (!mounted) return;
        setState(() {
          daftarPasien = data;
          sedangMemuat = false;
          pesanError = null;
          nomorAntreanBerikutnya = _hitungNomorBerikutnya(data);
        });
      },
      onError: (e) {
        if (!mounted) return;
        setState(() {
          sedangMemuat = false;
          pesanError = 'Gagal memuat antrean: $e';
        });
      },
    );
  }

  /// Nomor berikutnya = nomor terbesar yang ada + 1 (A-001 -> 2, dst).
  int _hitungNomorBerikutnya(List<Pasien> data) {
    int terbesar = 0;
    for (final p in data) {
      final angka = int.tryParse(p.nomor.split('-').last);
      if (angka != null && angka > terbesar) terbesar = angka;
    }
    return terbesar + 1;
  }

  List<Pasien> get pasienTerfilter {
    final kataKunci = pencarianController.text.toLowerCase();

    return daftarPasien.where((pasien) {
      final cocokPencarian =
          pasien.nama.toLowerCase().contains(kataKunci) ||
          pasien.nomor.toLowerCase().contains(kataKunci);

      bool cocokStatus;

      if (filterAktif == 'Semua') {
        cocokStatus = true;
      } else if (filterAktif == 'Menunggu') {
        cocokStatus = pasien.status == 'Menunggu';
      } else {
        cocokStatus = pasien.status == 'Selesai';
      }

      return cocokPencarian && cocokStatus;
    }).toList();
  }

  @override
  void dispose() {
    _langgananPasien?.cancel();
    pencarianController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: latar,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
                children: [
                  _buildJudul(),
                  const SizedBox(height: 20),
                  _buildPencarian(),
                  const SizedBox(height: 10),
                  _buildFilter(),
                  if (!widget.isApoteker) ...[
                    const SizedBox(height: 14),
                    _buildPanggilAntrean(),
                  ],
                  const SizedBox(height: 18),
                  _buildDaftarAntrean(),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  Widget _buildHeader() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 13,
      ),
      child: Row(
        children: [
          const Icon(
            Icons.favorite_border,
            color: biruTua,
            size: 23,
          ),
          const SizedBox(width: 6),
          const Text(
            'Pusling+',
            style: TextStyle(
              color: biruTua,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFF2F6F8),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(
                  Icons.notifications_none,
                  color: Color(0xFF46535C),
                  size: 23,
                ),
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Colors.pinkAccent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [biru, biruTua],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              widget.isApoteker ? 'AP' : 'PE',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJudul() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.isApoteker ? 'APOTEKER • HARI INI' : 'PELAYANAN HARI INI',
          style: const TextStyle(
            color: biruTua,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          widget.isApoteker ? 'Antrean resep obat' : 'Antrean pasien',
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w500,
            color: Color(0xFF273540),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${pasienTerfilter.length} data ditampilkan',
          style: const TextStyle(
            fontSize: 11,
            color: abu,
          ),
        ),
      ],
    );
  }

  Widget _buildPencarian() {
    return Container(
      height: 43,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: TextField(
        controller: pencarianController,
        onChanged: (_) => setState(() {}),
        style: const TextStyle(fontSize: 12),
        decoration: const InputDecoration(
          hintText: 'Cari nama atau nomor antrean',
          hintStyle: TextStyle(
            fontSize: 11,
            color: Color(0xFFA4AFB7),
          ),
          prefixIcon: Icon(
            Icons.search,
            size: 19,
            color: Color(0xFFA4AFB7),
          ),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }

  Widget _buildFilter() {
    final pilihan = ['Semua', 'Menunggu', 'Selesai'];

    return Row(
      children: pilihan.map((pilihanFilter) {
        final aktif = filterAktif == pilihanFilter;

        return Padding(
          padding: const EdgeInsets.only(right: 7),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              setState(() {
                filterAktif = pilihanFilter;
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 13,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                color: aktif ? const Color(0xFFE5F4FB) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: aktif ? const Color(0xFFB4D9E8) : garis,
                  width: aktif ? 1.4 : 1,
                ),
              ),
              child: Text(
                pilihanFilter,
                style: TextStyle(
                  fontSize: 10,
                  color: aktif ? biruTua : abu,
                  fontWeight: aktif ? FontWeight.w700 : FontWeight.normal,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPanggilAntrean() {
    return InkWell(
      borderRadius: BorderRadius.circular(15),
      onTap: _panggilBerikutnya,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 13,
          vertical: 13,
        ),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFF1685D0),
              Color(0xFF1396A5),
            ],
          ),
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: biru.withOpacity(0.12),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.17),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.notifications_none,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Panggil antrean berikutnya',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Antrean berikutnya A-${nomorAntreanBerikutnya.toString().padLeft(3, '0')}',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: Colors.white,
              size: 21,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _panggilBerikutnya() async {
    final indeks = daftarPasien.indexWhere(
      (pasien) => pasien.status == 'Menunggu',
    );

    if (indeks == -1) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak ada pasien dengan status Menunggu.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final pasien = daftarPasien[indeks];
    try {
      // Update status di MySQL via API — UI refresh via polling stream.
      await _pasienService.ubahStatus(pasien.docId, 'Diperiksa');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${pasien.nomor} - ${pasien.nama} dipanggil.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memanggil antrean: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildDaftarAntrean() {
    // Tiga state dari stream: loading / error / data (filter tetap sama).
    if (sedangMemuat) {
      return Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: const Color(0xFFF0F3F5)),
        ),
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    if (pesanError != null) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: const Color(0xFFF0F3F5)),
        ),
        child: Center(
          child: Column(
            children: [
              Text(
                pesanError!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: abu, fontSize: 12),
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    sedangMemuat = true;
                    pesanError = null;
                  });
                  _langgananPasien?.cancel();
                  _dengarkanPasien();
                },
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final data = pasienTerfilter;

    return Container(
      padding: const EdgeInsets.only(top: 13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFF0F3F5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'Daftar antrean',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Color(0xFF34414A),
              ),
            ),
          ),
          const SizedBox(height: 5),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'Urut berdasarkan waktu kedatangan',
              style: TextStyle(
                fontSize: 10,
                color: abu,
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (data.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(
                child: Text(
                  'Data antrean tidak ditemukan.',
                  style: TextStyle(
                    color: abu,
                    fontSize: 12,
                  ),
                ),
              ),
            )
          else
            ...data.map(_buildItemPasien),
        ],
      ),
    );
  }

  Widget _buildItemPasien(Pasien pasien) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFF0F3F5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // INFORMASI PASIEN
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              if (widget.onPilihPasien != null) {
                widget.onPilihPasien!(pasien);
              } else if (widget.isApoteker) {
                _tampilkanDetailResepApoteker(pasien);
              } else {
                _tampilkanDetailBiasa(pasien);
              }
            },
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F3FC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.person_outline,
                    color: biru,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pasien.nomor,
                        style: const TextStyle(
                          color: abu,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        pasien.nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF35414A),
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${pasien.umur} · ${pasien.keterangan}',
                        style: const TextStyle(
                          color: abu,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                _labelStatus(pasien.status),
              ],
            ),
          ),
          const SizedBox(height: 13),
          const Divider(height: 1, color: garis),
          const SizedBox(height: 11),

          // AKSI PASIEN
          const Text(
            'Aksi Pasien',
            style: TextStyle(
              color: Color(0xFF34414A),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 9),
          if (!widget.isApoteker)
            SizedBox(
              width: double.infinity,
              height: 39,
              child: OutlinedButton.icon(
                onPressed: () => _editDataPasien(pasien),
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text(
                  'Edit Data',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: biru,
                  side: const BorderSide(color: biru),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            )
          else
            const Text(
              'Tidak ada aksi pengubahan data untuk akun apoteker.',
              style: TextStyle(color: abu, fontSize: 10),
            ),
        ],
      ),
    );
  }

  void _editDataPasien(Pasien pasien) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditPasienPage(
          pasienDocId: pasien.docId,
          nomorAntrean: pasien.nomor,
        ),
      ),
    );
  }

  Widget _labelStatus(String status) {
    Color warna;
    Color teks;

    switch (status) {
      case 'Menunggu':
        warna = const Color(0xFFFFF3D5);
        teks = const Color(0xFFAE8629);
        break;
      case 'Asesmen selesai':
        warna = const Color(0xFFE3F7F2);
        teks = const Color(0xFF319D8A);
        break;
      case 'Diperiksa':
        warna = const Color(0xFFE1F3FA);
        teks = const Color(0xFF3186A5);
        break;
      case 'Selesai':
        warna = const Color(0xFFE1F5ED);
        teks = const Color(0xFF39977B);
        break;
      default:
        warna = const Color(0xFFF0F0F0);
        teks = abu;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 7,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: warna,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        status,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: teks,
          fontSize: 8,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  void _tampilkanDetailBiasa(Pasien pasien) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Detail Antrean Pasien',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 18),
              _barisDetail('Nomor antrean', pasien.nomor),
              _barisDetail('Nama pasien', pasien.nama),
              _barisDetail('Umur', pasien.umur),
              _barisDetail('Keterangan', pasien.keterangan),
              _barisDetail('Status', pasien.status),
              const SizedBox(height: 15),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: biru,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Tutup'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _barisDetail(String judul, String isi) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              judul,
              style: const TextStyle(color: abu, fontSize: 12),
            ),
          ),
          Text(
            isi,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Future<void> _verifikasiDanKurangiStok({
    required Map<String, dynamic> resep,
    required List<dynamic> daftarObat,
    required String idJadwal,
  }) async {
    if (idJadwal.trim().isEmpty) {
      throw Exception('ID jadwal resep tidak ditemukan.');
    }

    final idResep = int.tryParse((resep['idResep'] ?? '').toString());
    if (idResep == null) {
      throw Exception('Data resep tidak ditemukan.');
    }
    final statusResep = (resep['statusResep'] ?? '').toString();
    if (statusResep.toLowerCase() != 'menunggu') {
      throw Exception('Resep sudah pernah diverifikasi.');
    }

    // Cari obat (id + stok tersedia) berdasarkan kode KFA lewat API.
    final semuaObat = await const ObatService().daftar();
    final obatPerKode = {
      for (final o in semuaObat) o.kodeKFA: o,
    };

    // Gabungkan jumlah per obat, periksa semua stok sebelum mengubah apa pun.
    final jumlahPerObat = <String, int>{};
    for (final item in daftarObat) {
      final obat = Map<String, dynamic>.from(item as Map);
      final kodeKFA = (obat['kodeKFA'] ?? '').toString().trim();
      final namaObat = (obat['nama'] ?? 'Obat').toString();
      final jumlah = (obat['jumlah'] as num?)?.toInt() ?? 0;
      if (kodeKFA.isEmpty || jumlah <= 0) {
        throw Exception('Data obat $namaObat tidak valid.');
      }
      final ditemukan = obatPerKode[kodeKFA];
      if (ditemukan == null) {
        throw Exception('Data obat $namaObat tidak ditemukan.');
      }
      jumlahPerObat[kodeKFA] = (jumlahPerObat[kodeKFA] ?? 0) + jumlah;
    }

    for (final entry in jumlahPerObat.entries) {
      final obat = obatPerKode[entry.key]!;
      if (obat.stokSekarang < entry.value) {
        throw Exception(
          'Stok ${obat.nama} tidak cukup. '
          'Tersedia: ${obat.stokSekarang}, dibutuhkan: ${entry.value}.',
        );
      }
    }

    // Semua stok cukup: kurangi stok lewat API, lalu selesaikan resep.
    for (final entry in jumlahPerObat.entries) {
      final obat = obatPerKode[entry.key]!;
      await const ObatService().ubah(int.parse(obat.idObat!), {
        'stokAkhir': obat.stokSekarang - entry.value,
      });
    }
    await const ResepService().ubahStatus(idResep, 'Selesai');
  }

  Future<void> _tampilkanDetailResepApoteker(Pasien pasien) async {
    try {
      debugPrint('NOMOR ANTREAN PASIEN: ${pasien.nomor}');

      // Resep untuk nomor antrean pasien ini (terbaru dulu dari server).
      final semuaResep = await const ResepService().daftar();
      final daftarResep = semuaResep
          .where((r) => (r['nomorAntrean'] ?? '').toString() == pasien.nomor)
          .toList();

      if (!mounted) return;

      if (daftarResep.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Resep ${pasien.nama} belum ditemukan.')),
        );
        return;
      }

      final resep = daftarResep.first;

      final idDokter = int.tryParse((resep['idDokter'] ?? '').toString());
      String namaDokter = '-';
      if (idDokter != null) {
        try {
          final dokterJson = await ApiService.panggil(
            (api) => api.ambilPengguna(idDokter),
          );
          namaDokter = (dokterJson['nama'] ?? '-').toString();
        } catch (e) {
          debugPrint('Gagal mengambil nama dokter: $e');
        }
      }

      if (!mounted) return;

      final List<dynamic> daftarObat =
          (resep['obatList'] as List<dynamic>?) ?? [];

      showDetailResepModal(
        context,
        pasien: {
          'nomorAntrean': pasien.nomor,
          'nama': pasien.nama,
          'umur': pasien.umur,
          'kategori': pasien.keterangan,
          'nomorResep': resep['idResep'],
          'dokter': namaDokter,
          'diagnosis': resep['catatan'] ?? '-',
          'idJadwal': resep['idJadwal'],
          'obatList': daftarObat,
        },
        onVerifikasi: () async {
          try {
            await _verifikasiDanKurangiStok(
              resep: resep,
              daftarObat: daftarObat,
              idJadwal: (resep['idJadwal'] ?? '').toString(),
            );

            if (!mounted) return;

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Resep ${pasien.nama} berhasil diverifikasi!'),
              ),
            );
          } catch (e) {
            if (!mounted) return;

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Gagal verifikasi: $e')),
            );
          }
        },
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil resep: $e')),
      );
    }
  }

  Widget _buildBottomNavigation() {
    final menu = [
      [Icons.home_outlined, 'Beranda'],
      [
        widget.isApoteker
            ? Icons.assignment_outlined
            : Icons.person_add_alt_1_outlined,
        widget.isApoteker ? 'Resep' : 'Antrean',
      ],
      [Icons.calendar_month_outlined, 'Jadwal'],
      [Icons.person_outline, 'Profil'],
    ];

    return Container(
      padding: const EdgeInsets.only(top: 8, bottom: 7),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFEAF0F4)),
        ),
      ),
      child: Row(
        children: List.generate(menu.length, (index) {
          final aktif = halamanAktif == index;

          return Expanded(
            child: InkWell(
              onTap: () {
                if (index == 0) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => widget.isApoteker
                          ? const DashboardApoteker()
                          : const Main(),
                    ),
                  );
                } else if (index == 1) {
                  setState(() {
                    halamanAktif = 1;
                  });
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '${menu[index][1]} belum dihubungkan.',
                      ),
                      duration: const Duration(seconds: 1),
                    ),
                  );
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      menu[index][0] as IconData,
                      size: 21,
                      color: aktif ? biruTua : abu,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      menu[index][1] as String,
                      style: TextStyle(
                        fontSize: 9,
                        color: aktif ? biruTua : abu,
                        fontWeight: aktif ? FontWeight.w800 : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}