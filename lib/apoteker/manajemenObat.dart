import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'dashboard_apoteker.dart';
import 'tambahObat.dart';
import 'editObat.dart';
import '../login.dart';
import 'obatNonaktif.dart';

class ManajemenObatPage extends StatefulWidget {
  final String? idJadwal;

  const ManajemenObatPage({
    super.key,
    this.idJadwal,
  });

  @override
  State<ManajemenObatPage> createState() => _ManajemenObatPageState();
}

class _ManajemenObatPageState extends State<ManajemenObatPage> {
  static const Color primaryBlue = Color(0xFF1686D2);
  static const Color backgroundColor = Color(0xFFF7FAFC);
  static const Color darkText = Color(0xFF0F172A);
  static const Color mutedText = Color(0xFF64748B);
  static const Color lightBlue = Color(0xFFEBF3FB);

  bool _isKelolaAktif = false;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // EDIT OBAT
  Future<void> _editObat(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) async {
    final data = doc.data();

    final hasil = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (context) => EditObatPage(
          obat: {
            'kodeKFA': data['kodeKFA'] ?? '',
            'nama': data['namaObat'] ?? '',
            'berat': data['berat'] ?? '',
            'bentuk': data['bentuk'] ?? '',
            'harga': data['harga'] ?? 0,
          },
        ),
      ),
    );

    if (hasil == null) return;

    try {
      await _firestore.collection('Obat').doc(doc.id).update({
        'kodeKFA': hasil['kodeKFA'],
        'namaObat': hasil['nama'],
        'berat': hasil['berat'],
        'bentuk': hasil['bentuk'],
        'harga': hasil['harga'],
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data obat berhasil diperbarui!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memperbarui obat: $e')),
      );
    }
  }

  // HAPUS OBAT
  
Future<void> _hapusObat(String idObat, String namaObat) async {
  final konfirmasi = await showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Hapus Obat'),
        content: Text('Yakin ingin menghapus $namaObat?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      );
    },
  );

  if (konfirmasi != true) return;

  try {
    // Periksa riwayat stok obat.
    final stok = await _firestore
        .collection('StokObat')
        .where('idObat', isEqualTo: idObat)
        .limit(1)
        .get();

    if (stok.docs.isNotEmpty) {
      // Jika memiliki riwayat stok, nonaktifkan obat.
      await _firestore.collection('Obat').doc(idObat).update({
        'statusAktif': false,
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$namaObat berhasil dinonaktifkan.'),
        ),
      );
    } else {
      // Jika belum memiliki riwayat stok, hapus permanen.
      await _firestore.collection('Obat').doc(idObat).delete();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$namaObat berhasil dihapus.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Gagal menghapus obat: $e')),
    );
  }
}

//NON AKTIF
Future<void> _nonaktifkanObat(String idObat, String namaObat) async {
  final konfirmasi = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Nonaktifkan Obat'),
      content: Text(
        'Apakah kamu yakin ingin menonaktifkan obat $namaObat?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Nonaktifkan'),
        ),
      ],
    ),
  );

  if (konfirmasi != true) return;

  try {
    await _firestore.collection('Obat').doc(idObat).update({
      'statusAktif': false,
    });

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$namaObat berhasil dinonaktifkan.')),
    );
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Gagal menonaktifkan obat: $e')),
    );
  }
}
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: 20,
        title: Row(
          children: [
            const Icon(
              Icons.favorite_border_rounded,
              color: primaryBlue,
              size: 26,
            ),
            const SizedBox(width: 8),
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: 'Pusling',
                    style: GoogleFonts.inter(
                      color: primaryBlue,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextSpan(
                    text: '+',
                    style: GoogleFonts.inter(
                      color: const Color(0xFF57E1C4),
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFF0F4F8),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(
                  Icons.notifications_none_rounded,
                  color: Color(0xFF334155),
                  size: 22,
                ),
                Positioned(
                  top: 10,
                  right: 11,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE11D48),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: InkWell(
              onTap: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const LoginPage(),
                  ),
                  (route) => false,
                );
              },
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [primaryBlue, Color(0xFF0D91B9)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  'AP',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // TOMBOL KEMBALI
            InkWell(
              onTap: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const DashboardApoteker(),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: lightBlue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.chevron_left_rounded,
                      color: primaryBlue,
                      size: 20,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Kembali',
                      style: GoogleFonts.inter(
                        color: primaryBlue,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // HEADER APOTEKER
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: lightBlue,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.inventory_2_outlined,
                    color: primaryBlue,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'APOTEKER',
                        style: GoogleFonts.inter(
                          color: primaryBlue,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Daftar obat tersedia',
                        style: GoogleFonts.inter(
                          color: darkText,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Kelola dan perbarui informasi persediaan obat.',
                        style: GoogleFonts.inter(
                          color: mutedText,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // TOMBOL OBAT NONAKTIF
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ObatNonaktifPage(),
                      ),
                    );
                  },
                  icon: const Icon(
                    Icons.inventory_2_outlined,
                    size: 17,
                  ),
                  label: Text(
                    'Obat Nonaktif',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primaryBlue,
                    side: const BorderSide(color: primaryBlue),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // KARTU DAFTAR OBAT
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: darkText.withOpacity(0.03),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _firestore
                    .collection('Obat')
                    .where('statusAktif', isEqualTo: true)
                    .orderBy('namaObat')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return const Text('Gagal memuat data obat.');
                  }

                  final docs = snapshot.data?.docs ?? [];

                  if (docs.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          'Belum ada data obat.',
                          style: GoogleFonts.inter(
                            color: mutedText,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    );
                  }

                  return Column(
                    children: List.generate(docs.length, (index) {
                      return _buildMedicineRow(
                        docs[index],
                        index,
                        docs.length,
                      );
                    }),
                  );
                },
              ),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),

      // TOMBOL MELAYANG
      floatingActionButton: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton(
            heroTag: 'kelolaObat',
            onPressed: () {
              setState(() {
                _isKelolaAktif = !_isKelolaAktif;
              });
            },
            backgroundColor: primaryBlue,
            tooltip: 'Kelola Obat',
            child: Icon(
              _isKelolaAktif ? Icons.close : Icons.edit,
              color: Colors.white,
            ),
          ),

          const SizedBox(width: 12),

          FloatingActionButton(
            heroTag: 'tambahObat',
            onPressed: () async {
              if (widget.idJadwal == null ||
                  widget.idJadwal!.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Jadwal Pusling aktif belum ditemukan.',
                    ),
                  ),
                );
                return;
              }

              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => TambahObatPage(
                    idJadwal: widget.idJadwal,
                  ),
                ),
              );
            },
            backgroundColor: primaryBlue,
            tooltip: 'Tambah Obat',
            child: const Icon(
              Icons.add,
              color: Colors.white,
            ),
          ),
        ],
      ),

      // BOTTOM NAVIGATION BAR
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            child: Row(
              children: [
                _buildNavItem(
                  icon: Icons.home_outlined,
                  label: 'Beranda',
                  isActive: false,
                  onTap: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const DashboardApoteker(),
                      ),
                    );
                  },
                ),
                _buildNavItem(
                  icon: Icons.assignment_outlined,
                  label: 'Resep',
                  isActive: false,
                  onTap: () {},
                ),
                _buildNavItem(
                  icon: Icons.calendar_today_outlined,
                  label: 'Jadwal',
                  isActive: false,
                  onTap: () {},
                ),
                _buildNavItem(
                  icon: Icons.person_outline_rounded,
                  label: 'Profil',
                  isActive: false,
                  onTap: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ITEM DAFTAR OBAT
  Widget _buildMedicineRow(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
    int index,
    int total,
  ) {
    final obat = doc.data();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // INFORMASI OBAT DI SEBELAH KIRI
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // KODE KFA
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: lightBlue,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${obat['kodeKFA'] ?? '-'}',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: primaryBlue,
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    // NAMA OBAT
                    Text(
                      '${obat['namaObat'] ?? '-'}',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: darkText,
                      ),
                    ),

                    const SizedBox(height: 5),

                    // BERAT DAN BENTUK
                    Row(
                      children: [
                        Text(
                          '${obat['berat'] ?? '-'}',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: mutedText,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${obat['bentuk'] ?? '-'}',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: primaryBlue,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 6),

                    // HARGA OBAT
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F8EF),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Rp ${obat['harga'] ?? 0}',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF16A34A),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 5),

              // DATA STOK DARI FIRESTORE
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: widget.idJadwal == null
                    ? null
                    : _firestore
                        .collection('StokObat')
                        .where('idObat', isEqualTo: doc.id)
                        .where('idJadwal', isEqualTo: widget.idJadwal)
                        .limit(1)
                        .snapshots(),
                builder: (context, stokSnapshot) {
                  final stokData =
                      stokSnapshot.data?.docs.isNotEmpty == true
                          ? stokSnapshot.data!.docs.first.data()
                          : null;

                  final stokAwal = stokData?['stokAwal'] ?? '-';
                  final stokAkhir = stokData?['stokAkhir'] ?? '-';

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // STOK AWAL
                      SizedBox(
                        width: 50,
                        child: Column(
                          children: [
                            Text(
                              'Stok awal',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                color: mutedText,
                              ),
                            ),
                            const SizedBox(height: 13),
                            Text(
                              '$stokAwal',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: darkText,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(width: 8),

                      // STOK SEKARANG
                      SizedBox(
                        width: 75,
                        child: Column(
                          children: [
                            Text(
                              'Stok sekarang',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                color: primaryBlue,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 13),
                            Text(
                              '$stokAkhir',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: primaryBlue,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),

        // TOMBOL EDIT DAN HAPUS
        if (_isKelolaAktif)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () => _editObat(doc),
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 16,
                  ),
                  label: const Text('Edit'),
                  style: TextButton.styleFrom(
                    foregroundColor: primaryBlue,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _hapusObat(
                    doc.id,
                    obat['namaObat'] ?? 'Obat',
                  ),
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 16,
                  ),
                  label: const Text('Hapus'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _nonaktifkanObat(
                    doc.id,
                    obat['namaObat'] ?? 'Obat',
                  ),
                  icon: const Icon(
                    Icons.archive_outlined,
                    size: 16,
                  ),
                  label: const Text('Nonaktifkan'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.orange,
                  ),
                ),
              ],
            ),
          ),

        if (index < total - 1)
          const Divider(
            color: Color(0xFFF1F5F9),
            height: 16,
            thickness: 2,
          ),
      ],
    );
  }

  // BOTTOM NAVIGATION ITEM
  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: isActive
                    ? primaryBlue
                    : const Color(0xFF94A3B8),
                size: 22,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight:
                      isActive ? FontWeight.bold : FontWeight.w500,
                  color: isActive
                      ? primaryBlue
                      : const Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
