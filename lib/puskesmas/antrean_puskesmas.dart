import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../login.dart';
import 'dashboard_puskesmas.dart';
import 'profil_puskesmas.dart';

typedef PasienMap = Map;

class AntreanPuskesmasPage extends StatefulWidget {
  const AntreanPuskesmasPage({super.key});

  @override
  State<AntreanPuskesmasPage> createState() => _AntreanPuskesmasPageState();
}

class _AntreanPuskesmasPageState extends State<AntreanPuskesmasPage> {
  static const Color primaryBlue = Color(0xFF1686D2);
  static const Color darkText = Color(0xFF243447);
  static const Color mutedText = Color(0xFF7B8794);
  static const Color lightBlue = Color(0xFFEAF4FF);

  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'Semua';

  final List _daftarAntrean = [
    {
      'nomor': 'A-021',
      'nama': 'Siti Aminah',
      'umur': '62 th',
      'kategori': 'Lansia',
      'lokasi': 'Balai RW 04',
      'layanan': 'Pemeriksaan umum',
      'pembayaran': 'BPJS',
      'tensi': '138/88 mmHg',
      'waktu': '10.18 WIB',
      'keluhan': 'Demam dan nyeri sendi ringan',
      'status': 'Menunggu',
      'tahap': 2,
    },
    {
      'nomor': 'A-020',
      'nama': 'Budi Santoso',
      'umur': '45 th',
      'kategori': 'Dewasa',
      'lokasi': 'Balai RW 04',
      'layanan': 'Pemeriksaan umum',
      'pembayaran': 'Umum',
      'tensi': '126/82 mmHg',
      'waktu': '10.12 WIB',
      'keluhan': 'Batuk berdahak dan tenggorokan nyeri',
      'status': 'Asesmen selesai',
      'tahap': 2,
    },
    {
      'nomor': 'A-019',
      'nama': 'Nadia Putri',
      'umur': '28 th',
      'kategori': 'Ibu hamil',
      'lokasi': 'Posyandu Melati RW 07',
      'layanan': 'Pemeriksaan KIA',
      'pembayaran': 'BPJS',
      'tensi': '115/75 mmHg',
      'waktu': '09.55 WIB',
      'keluhan': 'Kontrol kehamilan rutin trimester 2',
      'status': 'Diperiksa',
      'tahap': 3,
    },
    {
      'nomor': 'A-018',
      'nama': 'Rafi Pratama',
      'umur': '8 th',
      'kategori': 'Anak',
      'lokasi': 'Balai RW 04',
      'layanan': 'Poli Anak',
      'pembayaran': 'BPJS',
      'tensi': '100/70 mmHg',
      'waktu': '09.40 WIB',
      'keluhan': 'Pilek dan demam sejak kemarin sore',
      'status': 'Selesai',
      'tahap': 4,
    },
    {
      'nomor': 'A-017',
      'nama': 'Kartini',
      'umur': '71 th',
      'kategori': 'Lansia',
      'lokasi': 'Posyandu Melati RW 07',
      'layanan': 'Cek Hipertensi',
      'pembayaran': 'BPJS',
      'tensi': '145/90 mmHg',
      'waktu': '09.25 WIB',
      'keluhan': 'Kontrol tekanan darah rutin',
      'status': 'Selesai',
      'tahap': 4,
    },
  ];

  List get _filteredAntrean {
    final query = _searchController.text.toLowerCase().trim();
    return _daftarAntrean.where((item) {
      final matchesQuery = query.isEmpty ||
          item['nama'].toString().toLowerCase().contains(query) ||
          item['nomor'].toString().toLowerCase().contains(query);

      if (!matchesQuery) return false;

      if (_selectedFilter == 'Menunggu') {
        return item['status'] != 'Selesai';
      } else if (_selectedFilter == 'Selesai') {
        return item['status'] == 'Selesai';
      }
      return true;
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final listTampil = _filteredAntrean;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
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
                  MaterialPageRoute(builder: (context) => const LoginPage()),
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
                  'PK',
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
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'PELAYANAN HARI INI • PUSKESMAS',
              style: GoogleFonts.inter(
                color: primaryBlue,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Antrean pasien',
              style: GoogleFonts.inter(
                color: darkText,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${listTampil.length} data ditampilkan dari seluruh pos Pusling',
              style: GoogleFonts.inter(
                color: mutedText,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 18),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: darkText.withOpacity(0.03),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Cari nama atau nomor antrean',
                  hintStyle: GoogleFonts.inter(
                    color: const Color(0xFF94A3B8),
                    fontSize: 13,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: Color(0xFF94A3B8),
                    size: 20,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: ['Semua', 'Menunggu', 'Selesai'].map((label) {
                final isSelected = _selectedFilter == label;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _selectedFilter = label;
                      });
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected ? lightBlue : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected
                              ? primaryBlue
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Text(
                        label,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.w500,
                          color: isSelected ? primaryBlue : mutedText,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF176EB0), Color(0xFF128B9E)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.monitor_heart_outlined,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Monitoring antrean aktif',
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Antrean berikutnya A-021 • Balai RW 04',
                          style: GoogleFonts.inter(
                            color: Colors.white.withOpacity(0.85),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(18),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Daftar antrean',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: darkText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Urut berdasarkan waktu kedatangan',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: mutedText,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (listTampil.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: Text(
                          'Tidak ada data antrean yang sesuai.',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: mutedText,
                          ),
                        ),
                      ),
                    )
                  else
                    ...List.generate(listTampil.length, (index) {
                      final pasien = listTampil[index] as Map;
                      return Column(
                        children: [
                          _buildAntreanItem(pasien),
                          if (index < listTampil.length - 1)
                            const Divider(
                              color: Color(0xFFF1F5F9),
                              height: 18,
                              thickness: 1.5,
                            ),
                        ],
                      );
                    }),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigation(context),
    );
  }

  Widget _buildAntreanItem(Map pasien) {
    final String status = pasien['status'].toString();
    Color badgeText;
    Color badgeBg;

    if (status == 'Selesai' || status == 'Asesmen selesai') {
      badgeText = const Color(0xFF269B7B);
      badgeBg = const Color(0xFFE4F7EF);
    } else if (status == 'Diperiksa') {
      badgeText = const Color(0xFF3478D4);
      badgeBg = const Color(0xFFE8F1FF);
    } else {
      badgeText = const Color(0xFFD99424);
      badgeBg = const Color(0xFFFFF3D9);
    }

    return InkWell(
      onTap: () => _showDetailAntreanModal(pasien),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: lightBlue,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                pasien['nomor'].toString(),
                style: GoogleFonts.inter(
                  color: primaryBlue,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pasien['nama'].toString(),
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: darkText,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${pasien['umur']} • ${pasien['kategori']} • ${pasien['lokasi']}',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: mutedText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                status,
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: badgeText,
                ),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              color: mutedText,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  void _showDetailAntreanModal(Map pasien) {
    final int tahap = (pasien['tahap'] as int?) ?? 1;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'DETAIL ANTREAN',
                            style: GoogleFonts.inter(
                              color: primaryBlue,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            pasien['nama'].toString(),
                            style: GoogleFonts.inter(
                              color: darkText,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${pasien['nomor']} • ${pasien['umur']} • ${pasien['kategori']}',
                            style: GoogleFonts.inter(
                              color: mutedText,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () => Navigator.pop(context),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          color: Color(0xFF475569),
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F8FB),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: lightBlue,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          pasien['nomor'].toString(),
                          style: GoogleFonts.inter(
                            color: primaryBlue,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Status pelayanan',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                color: mutedText,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              pasien['status'].toString(),
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: darkText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE4F7EF),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          pasien['waktu'].toString(),
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF269B7B),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildInfoBox(
                        'Jenis layanan',
                        pasien['layanan'].toString(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildInfoBox(
                        'Pembayaran',
                        pasien['pembayaran'].toString(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _buildInfoBox(
                        'Tekanan darah',
                        pasien['tensi'].toString(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildInfoBox(
                        'Titik lokasi',
                        pasien['lokasi'].toString(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F8FB),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Keluhan utama',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: mutedText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        pasien['keluhan'].toString(),
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: darkText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildStepItem('Registrasi', tahap >= 1),
                    _buildStepItem('Asesmen', tahap >= 2),
                    _buildStepItem('Pemeriksaan', tahap >= 3),
                    _buildStepItem('Farmasi', tahap >= 4),
                  ],
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'Tutup detail',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: darkText,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoBox(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11,
              color: mutedText,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: darkText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepItem(String label, bool isDone) {
    return Column(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: isDone ? const Color(0xFF1E9E7A) : const Color(0xFFF1F5F9),
            shape: BoxShape.circle,
          ),
          child: Icon(
            isDone ? Icons.check_rounded : Icons.access_time_rounded,
            size: 16,
            color: isDone ? Colors.white : mutedText,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 10,
            fontWeight: isDone ? FontWeight.bold : FontWeight.w500,
            color: isDone ? const Color(0xFF1E9E7A) : mutedText,
          ),
        ),
      ],
    );
  }

  Widget _buildBottomNavigation(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                      builder: (context) => const DashboardPuskesmas(),
                    ),
                  );
                },
              ),
              _buildNavItem(
                icon: Icons.people_alt_rounded,
                label: 'Antrean',
                isActive: true,
                onTap: () {},
              ),
              _buildNavItem(
                icon: Icons.calendar_month_outlined,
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
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    const Color activeColor = Color(0xFF176EB0);
    const Color inactiveColor = Color(0xFF9AA6B2);

    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: isActive ? activeColor : inactiveColor,
                size: 24,
              ),
              const SizedBox(height: 5),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                  color: isActive ? activeColor : inactiveColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}