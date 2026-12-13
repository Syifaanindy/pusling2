import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dashboard_puskesmas.dart';
import 'antrean_puskesmas.dart';
import 'profil_puskesmas.dart';

class JadwalPuskesmasPage extends StatefulWidget {
  const JadwalPuskesmasPage({super.key});

  @override
  State<JadwalPuskesmasPage> createState() => _JadwalPuskesmasPageState();
}

class _JadwalPuskesmasPageState extends State<JadwalPuskesmasPage> {
  static const Color primaryBlue = Color(0xFF1686D2);
  static const Color darkText = Color(0xFF1E293B);
  static const Color mutedText = Color(0xFF7B8794);
  static const Color tealGreen = Color(0xFF269B7B);

  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  bool _isSyncing = false;

  static const List<String> _namaBulan = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _namaHariSingkat = [
    'SEN',
    'SEL',
    'RAB',
    'KAM',
    'JUM',
    'SAB',
    'MIN',
  ];

  String _formatBulanTahun(DateTime date) {
    return '${_namaBulan[date.month - 1]} ${date.year}';
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  void _changeMonth(int delta) {
    setState(() {
      _selectedMonth = DateTime(
        _selectedMonth.year,
        _selectedMonth.month + delta,
      );
    });
  }

  Future<void> _sinkronkanJadwal() async {
    setState(() => _isSyncing = true);
    try {
      final col = FirebaseFirestore.instance.collection('jadwal_pusling');
      final snapshot = await col.limit(1).get();

      if (snapshot.docs.isEmpty) {
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);

        final sampleData = [
          {
            'wilayah': 'Kelurahan Sukamaju',
            'lokasi': 'Balai RW 04',
            'waktu': '08.00–12.00 WIB',
            'petugas': 'Dr. Andi, Sari (Petugas), Budi (Apoteker)',
            'tanggal': Timestamp.fromDate(today),
            'createdAt': FieldValue.serverTimestamp(),
          },
          {
            'wilayah': 'Desa Mekarsari',
            'lokasi': 'Posyandu Melati',
            'waktu': '08.00–11.30 WIB',
            'petugas': 'Dr. Rina, Dewi (Petugas), Hendra (Apoteker)',
            'tanggal': Timestamp.fromDate(today.add(const Duration(days: 3))),
            'createdAt': FieldValue.serverTimestamp(),
          },
          {
            'wilayah': 'Kelurahan Cendana',
            'lokasi': 'Aula Kelurahan',
            'waktu': '09.00–12.00 WIB',
            'petugas': 'Dr. Andi, Sari (Petugas), Budi (Apoteker)',
            'tanggal': Timestamp.fromDate(today.add(const Duration(days: 7))),
            'createdAt': FieldValue.serverTimestamp(),
          },
        ];

        for (final item in sampleData) {
          await col.add(item);
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jadwal berhasil disinkronkan dengan Firestore.'),
          backgroundColor: tealGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyinkronkan jadwal: $e'),
          backgroundColor: const Color(0xFFE11D48),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  void _showFormJadwalModal({
    String? docId,
    Map<String, dynamic>? existingData,
  }) {
    final wilayahController = TextEditingController(
      text: existingData?['wilayah']?.toString() ?? '',
    );
    final lokasiController = TextEditingController(
      text: existingData?['lokasi']?.toString() ?? '',
    );
    final waktuController = TextEditingController(
      text: existingData?['waktu']?.toString() ?? '08.00–12.00 WIB',
    );
    final petugasController = TextEditingController(
      text: existingData?['petugas']?.toString() ?? '',
    );

    DateTime pickedDate = DateTime(
      _selectedMonth.year,
      _selectedMonth.month,
      DateTime.now().day,
    );

    if (existingData != null && existingData['tanggal'] is Timestamp) {
      pickedDate = (existingData['tanggal'] as Timestamp).toDate();
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: EdgeInsets.fromLTRB(
                24,
                20,
                24,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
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
                    Text(
                      docId == null ? 'Tambah Jadwal Pusling' : 'Edit Jadwal Pusling',
                      style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: darkText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Agenda akan tersimpan ke Cloud Firestore',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: mutedText,
                      ),
                    ),
                    const SizedBox(height: 18),

                    // PILIH TANGGAL
                    Text(
                      'Tanggal Pelaksanaan',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: darkText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () async {
                        final result = await showDatePicker(
                          context: context,
                          initialDate: pickedDate,
                          firstDate: DateTime(2024),
                          lastDate: DateTime(2030),
                        );
                        if (result != null) {
                          setModalState(() => pickedDate = result);
                        }
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_today_outlined,
                              size: 18,
                              color: primaryBlue,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              '${pickedDate.day} ${_namaBulan[pickedDate.month - 1]} ${pickedDate.year}',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: darkText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    _buildModalField(
                      label: 'Wilayah / Kelurahan',
                      hint: 'Contoh: Kelurahan Sukamaju',
                      controller: wilayahController,
                    ),
                    const SizedBox(height: 14),

                    _buildModalField(
                      label: 'Lokasi Tempat',
                      hint: 'Contoh: Balai RW 04',
                      controller: lokasiController,
                    ),
                    const SizedBox(height: 14),

                    _buildModalField(
                      label: 'Waktu Operasional',
                      hint: 'Contoh: 08.00–12.00 WIB',
                      controller: waktuController,
                    ),
                    const SizedBox(height: 14),

                    _buildModalField(
                      label: 'Petugas Bertugas',
                      hint: 'Contoh: Dr. Andi, Sari, Budi',
                      controller: petugasController,
                    ),
                    const SizedBox(height: 22),

                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () async {
                          final wilayah = wilayahController.text.trim();
                          final lokasi = lokasiController.text.trim();
                          final waktu = waktuController.text.trim();
                          final petugas = petugasController.text.trim();

                          if (wilayah.isEmpty || lokasi.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Wilayah dan lokasi wajib diisi.'),
                              ),
                            );
                            return;
                          }

                          final payload = {
                            'wilayah': wilayah,
                            'lokasi': lokasi,
                            'waktu': waktu.isEmpty ? '08.00–12.00 WIB' : waktu,
                            'petugas': petugas.isEmpty
                                ? 'Tim Pusling Puskesmas'
                                : petugas,
                            'tanggal': Timestamp.fromDate(
                              DateTime(
                                pickedDate.year,
                                pickedDate.month,
                                pickedDate.day,
                              ),
                            ),
                            'updatedAt': FieldValue.serverTimestamp(),
                          };

                          final col = FirebaseFirestore.instance
                              .collection('jadwal_pusling');

                          if (docId == null) {
                            payload['createdAt'] = FieldValue.serverTimestamp();
                            await col.add(payload);
                          } else {
                            await col.doc(docId).update(payload);
                          }

                          if (!context.mounted) return;
                          Navigator.pop(context);
                          setState(() {
                            _selectedMonth = DateTime(
                              pickedDate.year,
                              pickedDate.month,
                            );
                          });
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryBlue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          docId == null ? 'Simpan Jadwal' : 'Simpan Perubahan',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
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
      },
    );
  }

  Widget _buildModalField({
    required String label,
    required String hint,
    required TextEditingController controller,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: darkText,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(14),
          ),
          child: TextField(
            controller: controller,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: darkText,
              fontWeight: FontWeight.w500,
            ),
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: hint,
              hintStyle: GoogleFonts.inter(
                fontSize: 12,
                color: mutedText,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 13,
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showDetailJadwalModal(
    String docId,
    Map<String, dynamic> data,
    DateTime tanggal,
  ) {
    final wilayah = data['wilayah']?.toString() ?? '-';
    final lokasi = data['lokasi']?.toString() ?? '-';
    final waktu = data['waktu']?.toString() ?? '-';
    final petugas = data['petugas']?.toString() ?? 'Tim Pusling Puskesmas';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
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
              Text(
                wilayah,
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: darkText,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${tanggal.day} ${_namaBulan[tanggal.month - 1]} ${tanggal.year}',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: primaryBlue,
                ),
              ),
              const SizedBox(height: 18),
              _buildDetailRow(Icons.access_time_rounded, 'Waktu', waktu),
              const SizedBox(height: 12),
              _buildDetailRow(Icons.location_on_outlined, 'Lokasi', lokasi),
              const SizedBox(height: 12),
              _buildDetailRow(Icons.groups_outlined, 'Petugas', petugas),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _showFormJadwalModal(docId: docId, existingData: data);
                      },
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: primaryBlue,
                        side: const BorderSide(color: primaryBlue),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        await FirebaseFirestore.instance
                            .collection('jadwal_pusling')
                            .doc(docId)
                            .delete();
                        if (!context.mounted) return;
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Jadwal berhasil dihapus.'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Hapus'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE11D48),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: mutedText),
        const SizedBox(width: 10),
        Expanded(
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
              const SizedBox(height: 2),
              Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: darkText,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final startOfMonth = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
    final endOfMonth = DateTime(
      _selectedMonth.year,
      _selectedMonth.month + 1,
      0,
      23,
      59,
      59,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('jadwal_pusling')
              .where(
                'tanggal',
                isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth),
              )
              .where(
                'tanggal',
                isLessThanOrEqualTo: Timestamp.fromDate(endOfMonth),
              )
              .orderBy('tanggal', descending: false)
              .snapshots(),
          builder: (context, snapshot) {
            final docs = snapshot.data?.docs ?? [];

            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // TOP BAR (LOGO PUSLING+, LONCENG, AVATAR PK)
                  _buildTopBar(),
                  const SizedBox(height: 24),

                  // HEADER AGENDA KEGIATAN
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AGENDA KEGIATAN',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                              color: primaryBlue,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Jadwal Pusling',
                            style: GoogleFonts.inter(
                              fontSize: 26,
                              fontWeight: FontWeight.w500,
                              color: darkText,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Jadwal, lokasi, dan petugas',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: mutedText,
                            ),
                          ),
                        ],
                      ),
                      InkWell(
                        onTap: () => _showFormJadwalModal(),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: primaryBlue,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.add_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Tambah',
                                style: GoogleFonts.inter(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // SELECTOR BULAN (< Juni 2025 >)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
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
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildMonthArrowButton(
                          icon: Icons.chevron_left_rounded,
                          onTap: () => _changeMonth(-1),
                        ),
                        Row(
                          children: [
                            const Icon(
                              Icons.calendar_today_outlined,
                              size: 18,
                              color: darkText,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _formatBulanTahun(_selectedMonth),
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: darkText,
                              ),
                            ),
                          ],
                        ),
                        _buildMonthArrowButton(
                          icon: Icons.chevron_right_rounded,
                          onTap: () => _changeMonth(1),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // SUBHEADER KEGIATAN TERJADWAL + BADGE X AGENDA
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kegiatan terjadwal',
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: darkText,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _formatBulanTahun(_selectedMonth),
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: mutedText,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE4F7EF),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          '${docs.length} AGENDA',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: tealGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // DAFTAR KARTU JADWAL
                  if (snapshot.connectionState == ConnectionState.waiting)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: CircularProgressIndicator(color: primaryBlue),
                      ),
                    )
                  else if (docs.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.event_busy_outlined,
                            size: 36,
                            color: Color(0xFF94A3B8),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Belum ada agenda di ${_formatBulanTahun(_selectedMonth)}',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: darkText,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Klik "Tambah" atau "Sinkronkan jadwal" untuk memuat agenda.',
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
                      children: docs.map((doc) {
                        final data = doc.data() as Map<String, dynamic>;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _buildScheduleCard(doc.id, data),
                        );
                      }).toList(),
                    ),

                  const SizedBox(height: 10),

                  // TOMBOL SINKRONKAN JADWAL
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: OutlinedButton(
                      onPressed: _isSyncing ? null : _sinkronkanJadwal,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: darkText,
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: _isSyncing
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: primaryBlue,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.monitor_heart_outlined,
                                  size: 20,
                                  color: darkText,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Sinkronkan jadwal',
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: darkText,
                                  ),
                                ),
                              ],
                            ),
                    ),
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
        Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: const Icon(
                    Icons.notifications_none_rounded,
                    color: darkText,
                    size: 22,
                  ),
                ),
                Positioned(
                  right: -3,
                  top: -3,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE11D48),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '3',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 10),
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
        ),
      ],
    );
  }

  Widget _buildMonthArrowButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: const Color(0xFFF4F7FB),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(icon, color: primaryBlue, size: 20),
      ),
    );
  }

  Widget _buildScheduleCard(String docId, Map<String, dynamic> data) {
    final DateTime tanggal = data['tanggal'] is Timestamp
        ? (data['tanggal'] as Timestamp).toDate()
        : DateTime.now();

    final now = DateTime.now();
    final isToday = _isSameDay(tanggal, now);
    final isPast = tanggal.isBefore(DateTime(now.year, now.month, now.day));

    String statusLabel = 'AKAN DATANG';
    Color statusColor = const Color(0xFF64748B);
    if (isToday) {
      statusLabel = 'HARI INI';
      statusColor = tealGreen;
    } else if (isPast) {
      statusLabel = 'SELESAI';
      statusColor = const Color(0xFF94A3B8);
    }

    final wilayah = data['wilayah']?.toString() ?? '-';
    final waktu = data['waktu']?.toString() ?? '-';
    final lokasi = data['lokasi']?.toString() ?? '-';
    final hariSingkat = _namaHariSingkat[tanggal.weekday - 1];

    return InkWell(
      onTap: () => _showDetailJadwalModal(docId, data, tanggal),
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: darkText.withOpacity(0.03),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // KOTAK TANGGAL & HARI
            Container(
              width: 58,
              height: 68,
              decoration: BoxDecoration(
                color: const Color(0xFFEAF4FF),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${tanggal.day}',
                    style: GoogleFonts.inter(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: primaryBlue,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hariSingkat,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: primaryBlue,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),

            // DETAIL KEGIATAN
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    statusLabel,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: statusColor,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    wilayah,
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: darkText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.access_time_rounded,
                        size: 13,
                        color: mutedText,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        waktu,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: mutedText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 13,
                        color: mutedText,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          lokasi,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: mutedText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFF94A3B8),
              size: 22,
            ),
          ],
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
                isActive: false,
                onTap: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AntreanPuskesmasPage(),
                    ),
                  );
                },
              ),
              _buildNavItem(
                icon: Icons.calendar_month_outlined,
                label: 'Jadwal',
                isActive: true,
                onTap: () {},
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