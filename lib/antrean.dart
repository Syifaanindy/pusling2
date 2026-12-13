import 'package:flutter/material.dart';
import 'package:device_preview/device_preview.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import 'dashboard.dart';
import 'editPendaftar.dart';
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
  final String nomor; // <- nomorAntrean di Firestore (mis: "A-001")
  String nama; // <- nama
  String umur; // <- umur (int di Firestore) ditampilkan "24 th"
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

  /// Mapping 1:1 dari dokumen Firestore koleksi `Pasien` ke model UI.
  /// Field Firestore: createdAt, idPasien, kategoriPasien, nama, nik,
  /// nomorAntrean, status, statusBPJS, umur
  factory Pasien.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final umurRaw = data['umur'];
    final umurStr = umurRaw is int
        ? '$umurRaw th'
        : umurRaw is String
            ? (umurRaw.contains('th') ? umurRaw : '$umurRaw th')
            : '-';

    return Pasien(
      docId: doc.id,
      nomor: (data['nomorAntrean'] ?? '').toString(),
      nama: (data['nama'] ?? '').toString(),
      umur: umurStr,
      keterangan: (data['kategoriPasien'] ?? '-').toString(),
      status: (data['status'] ?? '-').toString(),
    );
  }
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

  // Data asli dari Firestore koleksi `Pasien` (realtime).
  // UI di bawah TIDAK diubah — hanya sumber datanya yang diganti.
  List<Pasien> daftarPasien = [];
  bool sedangMemuat = true;
  String? pesanError;
  StreamSubscription<QuerySnapshot>? _langgananPasien;

  @override
  void initState() {
    super.initState();
    _dengarkanPasien();
  }

  /// Dengarkan koleksi `Pasien` secara realtime, urut waktu kedatangan
  /// (createdAt terbaru dulu, sama seperti dummy A-021 -> A-017).
  void _dengarkanPasien() {
    _langgananPasien = FirebaseFirestore.instance
        .collection('Pasien')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen(
      (snapshot) {
        final data = snapshot.docs
            .map((doc) => Pasien.fromFirestore(doc))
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
      // Update status di Firestore — UI otomatis refresh via stream.
      await FirebaseFirestore.instance
          .collection('Pasien')
          .doc(pasien.docId)
          .update({'status': 'Diperiksa'});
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
    // Tiga state dari Firestore: loading / error / data (filter tetap sama).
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
    required QueryDocumentSnapshot<Map<String, dynamic>> resepDoc,
    required List<dynamic> daftarObat,
    required String idJadwal,
  }) async {
    final firestore = FirebaseFirestore.instance;

    if (idJadwal.trim().isEmpty) {
      throw Exception('ID jadwal resep tidak ditemukan.');
    }

    // Menampung dokumen stok dan jumlah obat yang harus dikurangi.
    final Map<String, Map<String, dynamic>> stokPerDokumen = {};

    // Cari dokumen Obat dan StokObat untuk setiap obat resep.
    for (final item in daftarObat) {
      final obat = Map<String, dynamic>.from(item as Map);

      final kodeKFA = (obat['kodeKFA'] ?? '').toString().trim();
      final namaObat = (obat['nama'] ?? 'Obat').toString();
      final jumlah = (obat['jumlah'] as num?)?.toInt() ?? 0;

      if (kodeKFA.isEmpty || jumlah <= 0) {
        throw Exception('Data obat $namaObat tidak valid.');
      }

      // Cari obat berdasarkan kode KFA.
      final obatSnapshot = await firestore
          .collection('Obat')
          .where('kodeKFA', isEqualTo: kodeKFA)
          .limit(1)
          .get();

      if (obatSnapshot.docs.isEmpty) {
        throw Exception('Data obat $namaObat tidak ditemukan.');
      }

      final idObat = obatSnapshot.docs.first.id;

      // Cari stok berdasarkan ID obat dan ID jadwal.
      final stokSnapshot = await firestore
          .collection('StokObat')
          .where('idObat', isEqualTo: idObat)
          .where('idJadwal', isEqualTo: idJadwal)
          .limit(1)
          .get();

      if (stokSnapshot.docs.isEmpty) {
        throw Exception('Data stok $namaObat tidak ditemukan.');
      }

      final stokDoc = stokSnapshot.docs.first;

      // Jika obat yang sama muncul lebih dari sekali, jumlahnya digabung.
      if (stokPerDokumen.containsKey(stokDoc.id)) {
        stokPerDokumen[stokDoc.id]!['jumlah'] += jumlah;
      } else {
        stokPerDokumen[stokDoc.id] = {
          'ref': stokDoc.reference,
          'jumlah': jumlah,
          'nama': namaObat,
        };
      }
    }

    final resepRef = firestore.collection('Resep').doc(resepDoc.id);

    // Semua pemeriksaan dan pengurangan dilakukan secara atomik.
    await firestore.runTransaction((transaction) async {
      final resepSekarang = await transaction.get(resepRef);

      if (!resepSekarang.exists) {
        throw Exception('Data resep tidak ditemukan.');
      }

      final statusResep =
          resepSekarang.data()?['statusResep']?.toString();

      if (statusResep != 'Menunggu') {
        throw Exception('Resep sudah pernah diverifikasi.');
      }

      // Baca seluruh dokumen stok terlebih dahulu.
      final Map<String, DocumentSnapshot<Map<String, dynamic>>> dataStok = {};

      for (final entry in stokPerDokumen.entries) {
        final ref = entry.value['ref']
            as DocumentReference<Map<String, dynamic>>;

        dataStok[entry.key] = await transaction.get(ref);
      }

      // Periksa semua stok sebelum melakukan perubahan.
      for (final entry in stokPerDokumen.entries) {
        final stokDoc = dataStok[entry.key]!;

        if (!stokDoc.exists) {
          throw Exception('Dokumen stok ${entry.value['nama']} tidak ditemukan.');
        }

        final stokSekarang =
            (stokDoc.data()?['stokAkhir'] as num?)?.toInt() ?? 0;

        final jumlahDiminta = entry.value['jumlah'] as int;
        final namaObat = entry.value['nama'] as String;

        if (stokSekarang < jumlahDiminta) {
          throw Exception(
            'Stok $namaObat tidak cukup. '
            'Tersedia: $stokSekarang, dibutuhkan: $jumlahDiminta.',
          );
        }
      }

      // Jika semua stok cukup, kurangi seluruh stok.
      for (final entry in stokPerDokumen.entries) {
        final ref = entry.value['ref']
            as DocumentReference<Map<String, dynamic>>;

        final jumlah = entry.value['jumlah'] as int;

        transaction.update(ref, {
          'stokAkhir': FieldValue.increment(-jumlah),
        });
      }

      // Ubah status resep setelah semua stok berhasil diperiksa.
      transaction.update(resepRef, {
        'statusResep': 'Selesai',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
  
  Future<void> _tampilkanDetailResepApoteker(Pasien pasien) async {
    try {
      // Debug nomor antrean pasien.
      debugPrint('NOMOR ANTREAN PASIEN: ${pasien.nomor}');

      // Ambil semua dokumen resep untuk pengecekan.
      final semuaResep = await FirebaseFirestore.instance
          .collection('Resep')
          .get();

      debugPrint('JUMLAH DOKUMEN RESEP: ${semuaResep.docs.length}');

      for (var doc in semuaResep.docs) {
        debugPrint('ID RESEP: ${doc.id}');
        debugPrint('DATA RESEP: ${doc.data()}');
      }

      // Cari resep berdasarkan nomor antrean pasien.
      final snapshot = await FirebaseFirestore.instance
          .collection('Resep')
          .where('nomorAntrean', isEqualTo: pasien.nomor)
          .get();

      if (!mounted) return;

      if (snapshot.docs.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Resep ${pasien.nama} belum ditemukan.'),
          ),
        );
        return;
      }

      // Ambil resep terbaru.
      final daftarResep = snapshot.docs.toList();

      daftarResep.sort((a, b) {
        final waktuA = a.data()['createdAt'] as Timestamp?;
        final waktuB = b.data()['createdAt'] as Timestamp?;

        return (waktuB?.millisecondsSinceEpoch ?? 0)
            .compareTo(waktuA?.millisecondsSinceEpoch ?? 0);
      });

      final resepDoc = daftarResep.first;
      final resep = resepDoc.data();

      final String idDokter = (resep['idDokter'] ?? '').toString();
      String namaDokter = '-';

      // Ambil nama dokter dari Users.
      if (idDokter.isNotEmpty) {
        final dokterDoc = await FirebaseFirestore.instance
            .collection('Users')
            .doc(idDokter)
            .get();

        if (dokterDoc.exists) {
          namaDokter = (dokterDoc.data()?['nama'] ?? '-').toString();
        }
      }

      if (!mounted) return;

      final List<dynamic> daftarObat =
          (resep['obatList'] as List<dynamic>?) ?? [];

      debugPrint('========== RESEP FIRESTORE ==========');
      debugPrint('NOMOR ANTREAN: ${pasien.nomor}');
      debugPrint('ID RESEP: ${resepDoc.id}');
      debugPrint('ID JADWAL: ${resep['idJadwal']}');
      debugPrint('JUMLAH OBAT: ${daftarObat.length}');
      debugPrint('DATA OBAT: $daftarObat');
      debugPrint('=====================================');

      showDetailResepModal(
        context,
        pasien: {
          'nomorAntrean': pasien.nomor,
          'nama': pasien.nama,
          'umur': pasien.umur,
          'kategori': pasien.keterangan,
          'nomorResep': resep['idResep'] ?? resepDoc.id,
          'dokter': namaDokter,
          'diagnosis': resep['catatan'] ?? '-',
          'idJadwal': resep['idJadwal'],
          'obatList': daftarObat,
        },
        onVerifikasi: () async {
          try {
            await _verifikasiDanKurangiStok(
              resepDoc: resepDoc,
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
              SnackBar(
                content: Text('Gagal verifikasi: $e'),
              ),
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