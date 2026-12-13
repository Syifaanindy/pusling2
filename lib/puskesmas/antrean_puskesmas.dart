import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dashboard_puskesmas.dart';
import 'jadwal_puskesmas.dart';
import 'profil_puskesmas.dart';

class AntreanPuskesmasPage extends StatefulWidget {
  const AntreanPuskesmasPage({super.key});

  @override
  State<AntreanPuskesmasPage> createState() => _AntreanPuskesmasPageState();
}

class _AntreanPuskesmasPageState extends State<AntreanPuskesmasPage> {
  static const Color primaryBlue = Color(0xFF1686D2);
  static const Color darkText = Color(0xFF1E293B);
  static const Color mutedText = Color(0xFF7B8794);
  static const Color tealGreen = Color(0xFF269B7B);

  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'Semua';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _updateStatusPasien(String docId, String statusBaru) async {
    try {
      await FirebaseFirestore.instance
          .collection('Pasien')
          .doc(docId)
          .update({'status': statusBaru});

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status pasien diperbarui menjadi "$statusBaru".'),
          backgroundColor: tealGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memperbarui status: $e'),
          backgroundColor: const Color(0xFFE11D48),
        ),
      );
    }
  }

  void _showDetailPasienModal(String docId, Map<String, dynamic> data) {
    final nama = (data['nama'] ?? '-').toString();
    final nomor = (data['nomorAntrean'] ?? '-').toString();
    final nik = (data['nik'] ?? '-').toString();
    final umur = data['umur'] != null ? '${data['umur']} th' : '-';
    final kategori = (data['kategoriPasien'] ?? '-').toString();
    final pembayaran = (data['statusBPJS'] ?? '-').toString();
    final statusSaatIni = (data['status'] ?? 'Menunggu').toString();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD9DEE7),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nomor,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: primaryBlue,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          nama,
                          style: GoogleFonts.inter(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: darkText,
                          ),
                        ),
                      ],
                    ),
                    _buildStatusBadge(statusSaatIni),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                const SizedBox(height: 16),

                _buildDetailRow('NIK', nik),
                _buildDetailRow('Usia & Kategori', '$umur • $kategori'),
                _buildDetailRow('Jenis Pembayaran', pembayaran),
                const SizedBox(height: 8),

                // DATA ASESMEN AWAL DARI KOLEKSI AsesmenAwal
                FutureBuilder<QuerySnapshot>(
                  future: FirebaseFirestore.instance
                      .collection('AsesmenAwal')
                      .where('idPasien', isEqualTo: docId)
                      .limit(1)
                      .get(),
                  builder: (context, asesmenSnap) {
                    if (asesmenSnap.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'Memuat hasil asesmen awal...',
                          style: TextStyle(fontSize: 12, color: mutedText),
                        ),
                      );
                    }

                    final docs = asesmenSnap.data?.docs ?? [];
                    if (docs.isEmpty) {
                      return const SizedBox.shrink();
                    }

                    final asesmen =
                        docs.first.data() as Map<String, dynamic>? ?? {};
                    final bb = asesmen['bb'] ?? '-';
                    final tb = asesmen['tb'] ?? '-';
                    final td = asesmen['tekananDarah'] ?? '-';
                    final catatan = (asesmen['catatanAwal'] ?? '').toString();

                    return Container(
                      margin: const EdgeInsets.only(top: 6),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hasil Asesmen Awal',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: darkText,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'BB: $bb kg  •  TB: $tb cm  •  TD: $td mmHg',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: primaryBlue,
                            ),
                          ),
                          if (catatan.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Catatan: $catatan',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: mutedText,
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),

                const SizedBox(height: 20),
                Text(
                  'Ubah Status Pelayanan',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: darkText,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _buildStatusActionButton(
                        label: 'Menunggu',
                        isCurrent: statusSaatIni == 'Menunggu',
                        activeColor: const Color(0xFFD97706),
                        onTap: () {
                          Navigator.pop(context);
                          _updateStatusPasien(docId, 'Menunggu');
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildStatusActionButton(
                        label: 'Diperiksa',
                        isCurrent: statusSaatIni == 'Diperiksa',
                        activeColor: primaryBlue,
                        onTap: () {
                          Navigator.pop(context);
                          _updateStatusPasien(docId, 'Diperiksa');
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildStatusActionButton(
                        label: 'Selesai',
                        isCurrent: statusSaatIni == 'Selesai',
                        activeColor: tealGreen,
                        onTap: () {
                          Navigator.pop(context);
                          _updateStatusPasien(docId, 'Selesai');
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(fontSize: 12, color: mutedText),
          ),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: darkText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusActionButton({
    required String label,
    required bool isCurrent,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: isCurrent ? null : onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: isCurrent ? activeColor : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: isCurrent ? Colors.white : darkText,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('Pasien')
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            final allDocs = snapshot.data?.docs ?? [];

            int totalMenunggu = 0;
            int totalDiperiksa = 0;
            int totalSelesai = 0;

            for (final doc in allDocs) {
              final data = doc.data() as Map<String, dynamic>? ?? {};
              final st = (data['status'] ?? '').toString();
              if (st == 'Menunggu') {
                totalMenunggu++;
              } else if (st == 'Diperiksa') {
                totalDiperiksa++;
              } else if (st == 'Selesai') {
                totalSelesai++;
              }
            }

            final query = _searchController.text.trim().toLowerCase();
            final filteredDocs = allDocs.where((doc) {
              final data = doc.data() as Map<String, dynamic>? ?? {};
              final nama = (data['nama'] ?? '').toString().toLowerCase();
              final nomor =
                  (data['nomorAntrean'] ?? '').toString().toLowerCase();
              final status = (data['status'] ?? '').toString();

              final matchSearch =
                  query.isEmpty || nama.contains(query) || nomor.contains(query);
              final matchFilter =
                  _selectedFilter == 'Semua' || status == _selectedFilter;

              return matchSearch && matchFilter;
            }).toList();

            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTopBar(),
                  const SizedBox(height: 22),

                  Text(
                    'MONITORING ANTREAN',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: primaryBlue,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Antrean Pusling',
                    style: GoogleFonts.inter(
                      fontSize: 26,
                      fontWeight: FontWeight.w500,
                      color: darkText,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pantau status pelayanan pasien secara real-time',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: mutedText,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // KARTU STATISTIK RINGKAS
                  Row(
                    children: [
                      _buildMiniStatCard(
                        label: 'Menunggu',
                        count: '$totalMenunggu',
                        color: const Color(0xFFD97706),
                        bgColor: const Color(0xFFFFF7E6),
                      ),
                      const SizedBox(width: 10),
                      _buildMiniStatCard(
                        label: 'Diperiksa',
                        count: '$totalDiperiksa',
                        color: primaryBlue,
                        bgColor: const Color(0xFFEAF4FF),
                      ),
                      const SizedBox(width: 10),
                      _buildMiniStatCard(
                        label: 'Selesai',
                        count: '$totalSelesai',
                        color: tealGreen,
                        bgColor: const Color(0xFFE4F7EF),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // SEARCH BAR
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: darkText.withOpacity(0.03),
                          blurRadius: 12,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      style: GoogleFonts.inter(fontSize: 13, color: darkText),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Cari nama pasien atau nomor antrean...',
                        hintStyle: GoogleFonts.inter(
                          fontSize: 12,
                          color: mutedText,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: mutedText,
                          size: 20,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // FILTER CHIPS
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: ['Semua', 'Menunggu', 'Diperiksa', 'Selesai']
                          .map((filter) {
                        final isSelected = _selectedFilter == filter;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: InkWell(
                            onTap: () =>
                                setState(() => _selectedFilter = filter),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected ? primaryBlue : Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isSelected
                                      ? primaryBlue
                                      : const Color(0xFFE2E8F0),
                                ),
                              ),
                              child: Text(
                                filter,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color:
                                      isSelected ? Colors.white : mutedText,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // DAFTAR ANTREAN PASIEN
                  if (snapshot.connectionState == ConnectionState.waiting)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: CircularProgressIndicator(color: primaryBlue),
                      ),
                    )
                  else if (snapshot.hasError)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Gagal memuat data pasien: ${snapshot.error}',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: const Color(0xFFE11D48),
                        ),
                      ),
                    )
                  else if (filteredDocs.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.people_outline_rounded,
                            size: 38,
                            color: Color(0xFF94A3B8),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Belum ada data antrean pasien',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: darkText,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Pasien yang didaftarkan petugas akan otomatis muncul di sini.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: mutedText,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Column(
                      children: filteredDocs.map((doc) {
                        final data = doc.data() as Map<String, dynamic>? ?? {};
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _buildPasienCard(doc.id, data),
                        );
                      }).toList(),
                    ),

                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: _buildBottomNavigation(context),
    );
  }

  Widget _buildTopBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            const Icon(
              Icons.favorite_border_rounded,
              color: primaryBlue,
              size: 24,
            ),
            const SizedBox(width: 8),
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: 'Pusling',
                    style: GoogleFonts.inter(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: primaryBlue,
                    ),
                  ),
                  TextSpan(
                    text: '+',
                    style: GoogleFonts.inter(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: tealGreen,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        InkWell(
          onTap: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const ProfilPuskesmasPage(),
              ),
            );
          },
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1686D2), Color(0xFF12989C)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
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
      ],
    );
  }

  Widget _buildMiniStatCard({
    required String label,
    required String count,
    required Color color,
    required Color bgColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: darkText.withOpacity(0.03),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                count,
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: mutedText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPasienCard(String docId, Map<String, dynamic> data) {
    final nomor = (data['nomorAntrean'] ?? '-').toString();
    final nama = (data['nama'] ?? '-').toString();
    final umur = data['umur'] != null ? '${data['umur']} th' : '-';
    final kategori = (data['kategoriPasien'] ?? '-').toString();
    final pembayaran = (data['statusBPJS'] ?? '-').toString();
    final status = (data['status'] ?? 'Menunggu').toString();

    return InkWell(
      onTap: () => _showDetailPasienModal(docId, data),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: darkText.withOpacity(0.03),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: const Color(0xFFEAF4FF),
                borderRadius: BorderRadius.circular(15),
              ),
              alignment: Alignment.center,
              child: Text(
                nomor,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: primaryBlue,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: darkText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$umur • $kategori • $pembayaran',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: mutedText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _buildStatusBadge(status),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bg = const Color(0xFFF1F5F9);
    Color text = mutedText;

    if (status == 'Menunggu') {
      bg = const Color(0xFFFFF3D5);
      text = const Color(0xFFAE8629);
    } else if (status == 'Diperiksa') {
      bg = const Color(0xFFE1F3FA);
      text = const Color(0xFF1686D2);
    } else if (status == 'Selesai') {
      bg = const Color(0xFFE4F7EF);
      text = tealGreen;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status,
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: text,
        ),
      ),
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
                icon: Icons.person_add_alt_1_outlined,
                label: 'Antrean',
                isActive: true,
                onTap: () {},
              ),
              _buildNavItem(
                icon: Icons.calendar_month_outlined,
                label: 'Jadwal',
                isActive: false,
                onTap: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const JadwalPuskesmasPage(),
                    ),
                  );
                },
              ),
              _buildNavItem(
                icon: Icons.person_outline_rounded,
                label: 'Profil',
                isActive: false,
                onTap: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ProfilPuskesmasPage(),
                    ),
                  );
                },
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