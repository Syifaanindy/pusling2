import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:device_preview/device_preview.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Init Firebase (di web: DefaultFirebaseOptions.currentPlatform memilih config `web`).
  // Dicek dulu supaya aman kalau file ini dibuka dari main.dart yang sudah init.
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }

  runApp(
    DevicePreview(
      enabled: true,
      builder: (context) => const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      useInheritedMediaQuery: true,
      locale: DevicePreview.locale(context),
      builder: DevicePreview.appBuilder,
      title: 'Pelayanan Awal',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF007CBA)),
        useMaterial3: true,
      ),
      home: const RegistrasiScreen(),
    );
  }
}

class RegistrasiScreen extends StatefulWidget {
  const RegistrasiScreen({super.key});

  @override
  State<RegistrasiScreen> createState() => _RegistrasiScreenState();
}

class _RegistrasiScreenState extends State<RegistrasiScreen> {
  // Controller Input Data
  final TextEditingController nikController = TextEditingController();
  final TextEditingController namaController = TextEditingController();
  final TextEditingController usiaController = TextEditingController();
  final TextEditingController bbController = TextEditingController();
  final TextEditingController tbController = TextEditingController();
  final TextEditingController sistolikController = TextEditingController();
  final TextEditingController diastolikController = TextEditingController();
  final TextEditingController catatanController = TextEditingController();

  String selectedPembayaran = 'BPJS';
  String selectedKategori = 'Dewasa';
  bool isCekGulaDarah = false;

  bool isReadOnly = false;

  // True saat sedang menulis ke Firestore (cegah klik dobel -> data dobel)
  bool _isSaving = false;

  @override
  void dispose() {
    nikController.dispose();
    namaController.dispose();
    usiaController.dispose();
    bbController.dispose();
    tbController.dispose();
    sistolikController.dispose();
    diastolikController.dispose();
    catatanController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  // Error Firebase ditampilkan sebagai dialog (bukan Snackbar yang hilang
  // dalam beberapa detik) supaya kodenya selalu terbaca: permission-denied,
  // unavailable, dll.
  void _showFirebaseError(FirebaseException e) {
    final projectId = Firebase.app().options.projectId;
    debugPrint(
      '[SIMPAN-FIREBASE] GAGAL project=$projectId code=${e.code} message=${e.message}',
    );
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Gagal menyimpan'),
        content: Text(
          'Kode: ${e.code}\n'
          'Pesan: ${e.message ?? '-'}\n'
          'Project tujuan: $projectId\n\n'
          'Kalau kodenya permission-denied, biasanya penyebabnya: '
          'belum login, atau Firestore Rules belum mengizinkan '
          'tulis ke koleksi Pasien, Pendaftaran, dan AsesmenAwal.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  double? _parseDouble(String text) {
    // Terima input dengan koma desimal, contoh: "55,5"
    return double.tryParse(text.trim().replaceAll(',', '.'));
  }

  String? _validasiForm() {
    final nik = nikController.text.trim().replaceAll(' ', '');
    if (nik.isEmpty) return 'NIK wajib diisi.';
    if (!RegExp(r'^\d+$').hasMatch(nik) || nik.length != 16) {
      return 'NIK harus berupa 16 digit angka.';
    }
    if (namaController.text.trim().isEmpty) {
      return 'Nama lengkap wajib diisi.';
    }
    final umur = int.tryParse(usiaController.text.trim());
    if (umur == null || umur <= 0 || umur > 150) {
      return 'Usia wajib diisi dengan angka yang valid (1-150 tahun).';
    }
    final bb = _parseDouble(bbController.text);
    if (bb == null || bb <= 0) {
      return 'Berat badan wajib diisi dengan angka yang valid.';
    }
    final tb = _parseDouble(tbController.text);
    if (tb == null || tb <= 0) {
      return 'Tinggi badan wajib diisi dengan angka yang valid.';
    }
    final sistolik = int.tryParse(sistolikController.text.trim());
    final diastolik = int.tryParse(diastolikController.text.trim());
    if (sistolik == null || diastolik == null || sistolik <= 0 || diastolik <= 0) {
      return 'Tekanan darah (sistolik/diastolik) wajib diisi dengan angka yang valid.';
    }
    if (sistolik <= diastolik) {
      return 'Sistolik harus lebih besar dari diastolik.';
    }
    return null;
  }

  void _submitForm() {
    final error = _validasiForm();
    if (error != null) {
      _showError(error);
      return;
    }

    // Tahap 1: kunci form untuk dicek kembali. Belum menulis ke Firebase.
    setState(() {
      isReadOnly = true;
    });
  }

  /// Tahap 2: tombol "Sudah Benar, Kirim" benar-benar menyimpan ke Firestore.
  /// Pasien + Pendaftaran + AsesmenAwal ditulis dalam satu WriteBatch (atomik):
  /// kalau salah satu gagal, semuanya dibatalkan, tidak ada data setengah.
  Future<void> _simpanKeFirebase() async {
    if (_isSaving) return;

    final error = _validasiForm();
    if (error != null) {
      _showError(error);
      setState(() => isReadOnly = false);
      return;
    }

    setState(() => _isSaving = true);
    try {
      final db = FirebaseFirestore.instance;
      final projectId = Firebase.app().options.projectId;
      final platform = kIsWeb ? 'web' : defaultTargetPlatform.name;
      debugPrint(
        '[SIMPAN-FIREBASE] mulai platform=$platform project=$projectId',
      );

      // Pakai .doc() dulu supaya id-nya bisa langsung dipakai sebagai
      // field idPasien/idPendaftaran/idAsesmen sekaligus kunci relasi antar-koleksi.
      final pasienRef = db.collection('Pasien').doc();
      final pendaftaranRef = db.collection('Pendaftaran').doc();
      final asesmenRef = db.collection('AsesmenAwal').doc();

      final sistolik = int.parse(sistolikController.text.trim());
      final diastolik = int.parse(diastolikController.text.trim());

      // Nomor antrean hari ini: A-001, A-002, dst.
      // berdasarkan jumlah dokumen Pasien yang dibuat hari ini.
      final now = DateTime.now();
      final awalHari =
          Timestamp.fromDate(DateTime(now.year, now.month, now.day));
      final pasienHariIni = await db
          .collection('Pasien')
          .where('createdAt', isGreaterThanOrEqualTo: awalHari)
          .get();
      final nomorAntrean =
          'A-${(pasienHariIni.size + 1).toString().padLeft(3, '0')}';

      final batch = db.batch();

      // Koleksi Pasien
      batch.set(pasienRef, {
        'idPasien': pasienRef.id,
        'nik': nikController.text.trim().replaceAll(' ', ''),
        'nama': namaController.text.trim(),
        'statusBPJS': selectedPembayaran,
        'umur': int.parse(usiaController.text.trim()),
        'kategoriPasien': selectedKategori,
        'nomorAntrean': nomorAntrean,
        'status': 'Menunggu',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Koleksi Pendaftaran — jembatan Pasien ↔ Jadwal/Pelayanan/Biaya.
      // idPelayanan, idBiaya, idUser dikosongkan (null) dulu sesuai permintaan,
      // idJadwal juga null sampai ada pilihan jadwal di form.
      batch.set(pendaftaranRef, {
        'idPendaftaran': pendaftaranRef.id,
        'idPasien': pasienRef.id,
        'idJadwal': null,
        'idUser': null,
        'idPelayanan': null,
        'idBiaya': null,
        'waktuDaftar': FieldValue.serverTimestamp(),
      });

      // Koleksi AsesmenAwal (idPendaftaran = id dokumen Pendaftaran di atas).
      // tekananDarah disimpan sebagai string "sistolik/diastolik", mis: "120/80".
      batch.set(asesmenRef, {
        'idAsesmen': asesmenRef.id,
        'idPendaftaran': pendaftaranRef.id,
        'idPasien': pasienRef.id,
        'bb': _parseDouble(bbController.text),
        'tb': _parseDouble(tbController.text),
        'tekananDarah': '$sistolik/$diastolik',
        'catatanAwal': catatanController.text.trim(),
        'cekGulaDarah': isCekGulaDarah,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();
      debugPrint(
        '[SIMPAN-FIREBASE] commit berhasil project=$projectId '
        'idPasien=${pasienRef.id} idPendaftaran=${pendaftaranRef.id} '
        'nomorAntrean=$nomorAntrean',
      );

      // Baca balik langsung dari server: memastikan dokumen benar-benar
      // sudah ada di Firestore project ini, bukan hanya tersimpan lokal.
      String statusVerifikasi;
      try {
        final cekPasien = await pasienRef.get(
          const GetOptions(source: Source.server),
        );
        final cekDaftar = await pendaftaranRef.get(
          const GetOptions(source: Source.server),
        );
        statusVerifikasi = (cekPasien.exists && cekDaftar.exists)
            ? 'Terverifikasi di server: ADA (Pasien + Pendaftaran)'
            : 'Terverifikasi di server: TIDAK ADA';
        debugPrint('[SIMPAN-FIREBASE] $statusVerifikasi');
      } on FirebaseException catch (e) {
        statusVerifikasi =
            'Verifikasi server gagal (${e.code}), commit tetap dilaporkan berhasil';
        debugPrint('[SIMPAN-FIREBASE] verifikasi gagal: ${e.code}');
      }

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Berhasil'),
          content: Text(
            'Pasien ${namaController.text.trim()} tersimpan.\n'
            'Nomor antrean: $nomorAntrean\n'
            'idPasien: ${pasienRef.id}\n'
            'idPendaftaran: ${pendaftaranRef.id}\n'
            'Project tujuan: $projectId\n'
            'Platform: $platform\n'
            '$statusVerifikasi',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('OK'),
            ),
          ],
        ),
      );

      if (!mounted) return;
      Navigator.pop(context);
    } on FirebaseException catch (e) {
      if (!mounted) return;
      _showFirebaseError(e);
    } catch (e) {
      if (!mounted) return;
      _showError('Terjadi kesalahan saat menyimpan: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[200],
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[400],
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 12),

            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    // HEADER (TETAP SAMA SEPERTI TAMPILAN AWAL)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'PELAYANAN AWAL',
                              style: TextStyle(
                                color: Color(0xFF007CBA),
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                                letterSpacing: 0.8,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Registrasi & asesmen',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ],
                        ),
                        Material(
                          color: Colors.grey[100],
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () {
                              // Balik ke Beranda (dashboard).
                              // Karena halaman ini dibuka pakai Navigator.push
                              // dari dashboard, cukup pop saja.
                              if (Navigator.canPop(context)) {
                                Navigator.pop(context);
                              }
                            },
                            child: const Padding(
                              padding: EdgeInsets.all(8),
                              child: Icon(Icons.close,
                                  color: Colors.grey, size: 20),
                            ),
                          ),
                        )
                      ],
                    ),
                    const SizedBox(height: 20),

                    // STEPPER INDICATOR
                    Row(
                      children: [
                        _buildStepCircle('1', 'Data pasien', isActive: true),
                        _buildStepLine(),
                        _buildStepCircle('2', 'Asesmen', isActive: true),
                        _buildStepLine(),
                        _buildStepCircle('3', 'Cek darah', isActive: false),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // ================= SECTION 1: DATA PASIEN =================
                    _buildSectionHeader('1', 'Data pasien', 'Identitas dan jenis pelayanan'),
                    const SizedBox(height: 16),

                    _buildLabel('NIK', isRequired: true),
                    _buildTextField(controller: nikController, hintText: '16 digit NIK', keyboardType: TextInputType.number),

                    _buildLabel('Nama lengkap', isRequired: true),
                    _buildTextField(controller: namaController, hintText: 'Nama sesuai identitas'),

                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('Usia', isRequired: true),
                              _buildTextField(controller: usiaController, hintText: 'Tahun', keyboardType: TextInputType.number),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('Pembayaran', isRequired: false),
                              _buildDropdownField(
                                value: selectedPembayaran,
                                items: ['BPJS', 'Mandiri', 'Asuransi'],
                                onChanged: (val) => setState(() => selectedPembayaran = val!),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    _buildLabel('Kategori pasien', isRequired: false),
                    _buildDropdownField(
                      value: selectedKategori,
                      items: ['Dewasa', 'Anak-anak', 'Lansia'],
                      onChanged: (val) => setState(() => selectedKategori = val!),
                    ),

                    const SizedBox(height: 20),
                    const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    const SizedBox(height: 20),

                    // ================= SECTION 2: ASESMEN AWAL =================
                    _buildSectionHeader('2', 'Asesmen awal', 'Dilakukan oleh petugas yang sama'),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabelWithUnit('Berat badan', 'kg', isRequired: true),
                              _buildTextField(controller: bbController, hintText: 'Contoh: 55', keyboardType: const TextInputType.numberWithOptions(decimal: true)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabelWithUnit('Tinggi badan', 'cm', isRequired: true),
                              _buildTextField(controller: tbController, hintText: 'Contoh: 160', keyboardType: const TextInputType.numberWithOptions(decimal: true)),
                            ],
                          ),
                        ),
                      ],
                    ),

                    _buildLabelWithUnit('Tekanan darah', 'mmHg', isRequired: true),
                    Row(
                      children: [
                        Expanded(child: _buildTextField(controller: sistolikController, hintText: 'Sistolik', keyboardType: TextInputType.number)),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Text('/', style: TextStyle(color: Colors.grey, fontSize: 16)),
                        ),
                        Expanded(child: _buildTextField(controller: diastolikController, hintText: 'Diastolik', keyboardType: TextInputType.number)),
                      ],
                    ),

                    _buildLabel('Catatan awal', isRequired: false),
                    _buildTextField(
                      controller: catatanController,
                      hintText: 'Keluhan atau kondisi awal pasien',
                      maxLines: 3,
                    ),

                    const SizedBox(height: 20),
                    const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    const SizedBox(height: 20),

                    // ================= SECTION 3: CEK DARAH =================
                    _buildSectionHeader('3', 'Cek darah', 'Layanan tambahan, tidak wajib'),
                    const SizedBox(height: 16),

                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAFAFA),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFF1F5F9)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE6F4EA),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.show_chart, color: Color(0xFF34A853)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text('Tambahkan cek gula darah',
                                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                SizedBox(height: 2),
                                Text('Biaya layanan Rp15.000',
                                    style: TextStyle(color: Colors.grey, fontSize: 11)),
                              ],
                            ),
                          ),
                          Switch(
                            value: isCekGulaDarah,
                            activeColor: const Color(0xFF007CBA),
                            onChanged: isReadOnly
                                ? null
                                : (val) => setState(() => isCekGulaDarah = val),
                          )
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // ================= DUA MODE TOMBOL AKSI =================
                    if (!isReadOnly) ...[
                      // MODE 1: EDIT FORM (Tombol Simpan)
                      Row(
                        children: [
                          Expanded(
                            flex: 1,
                            child: OutlinedButton(
                              onPressed: () {
                                Navigator.pop(context);
                              },
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                side: const BorderSide(color: Color(0xFFE2E8F0)),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              child: const Text('Batal',
                                  style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton(
                              onPressed: _submitForm,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF007CBA),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Text(
                                    'Simpan & buat antrean',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13),
                                  ),
                                  SizedBox(width: 6),
                                  Icon(Icons.chevron_right, color: Colors.white, size: 18),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      // MODE 2: READ-ONLY (Tombol Cek Kembali & Sudah Benar)
                      Row(
                        children: [
                          Expanded(
                            flex: 1,
                            child: OutlinedButton(
                              onPressed: _isSaving
                                  ? null
                                  : () {
                                      setState(() {
                                        isReadOnly = false; // Membuka kunci form untuk diedit lagi
                                      });
                                    },
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                side: const BorderSide(color: Color(0xFFCBD5E1)),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              child: const Text(
                                'Cek Kembali',
                                style: TextStyle(
                                    color: Colors.grey, fontWeight: FontWeight.w600, fontSize: 13),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton(
                              onPressed: _isSaving ? null : _simpanKeFirebase,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF007CBA),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              child: _isSaving
                                  ? const Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        ),
                                        SizedBox(width: 8),
                                        Text(
                                          'Menyimpan...',
                                          style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13),
                                        ),
                                      ],
                                    )
                                  : const Text(
                                      'Sudah Benar, Kirim',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  
  Widget _buildLabel(String text, {required bool isRequired}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, top: 12),
      child: Row(
        children: [
          Text(text, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
          if (isRequired) ...[
            const SizedBox(width: 2),
            const Text('*', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 13)),
          ] else ...[
            const SizedBox(width: 4),
            const Text('(Opsional)', style: TextStyle(color: Colors.grey, fontSize: 11)),
          ]
        ],
      ),
    );
  }

  Widget _buildLabelWithUnit(String text, String unit, {required bool isRequired}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, top: 12),
      child: Row(
        children: [
          Text(text, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
          const SizedBox(width: 4),
          Text(unit, style: const TextStyle(color: Colors.grey, fontSize: 11)),
          if (isRequired) ...[
            const SizedBox(width: 2),
            const Text('*', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 13)),
          ] else ...[
            const SizedBox(width: 4),
            const Text('(Opsional)', style: TextStyle(color: Colors.grey, fontSize: 11)),
          ]
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String number, String title, String subtitle) {
    return Row(
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: const Color(0xFFE6F0FA),
          child: Text(
            number,
            style: const TextStyle(
              color: Color(0xFF007CBA),
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 11)),
          ],
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      enabled: !isReadOnly, // Menonaktifkan input jika isReadOnly = true
      maxLines: maxLines,
      keyboardType: keyboardType,
      style: TextStyle(
        color: isReadOnly ? Colors.black87 : Colors.black,
        fontWeight: isReadOnly ? FontWeight.bold : FontWeight.normal,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        filled: true,
        fillColor: isReadOnly ? const Color(0xFFF8FAFC) : const Color(0xFFFAFAFA),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF007CBA)),
        ),
      ),
    );
  }

  Widget _buildDropdownField({
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      onChanged: isReadOnly ? null : onChanged, // Menonaktifkan dropdown jika isReadOnly = true
      items: items.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
      decoration: InputDecoration(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        filled: true,
        fillColor: isReadOnly ? const Color(0xFFF8FAFC) : const Color(0xFFFAFAFA),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF007CBA)),
        ),
      ),
    );
  }

  Widget _buildStepCircle(String number, String title, {required bool isActive}) {
    return Row(
      children: [
        CircleAvatar(
          radius: 10,
          backgroundColor: isActive ? const Color(0xFF007CBA) : const Color(0xFFF1F5F9),
          child: Text(
            number,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: isActive ? Colors.white : Colors.grey[500],
            ),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          title,
          style: TextStyle(
            fontSize: 10,
            fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
            color: isActive ? const Color(0xFF007CBA) : Colors.grey[500],
          ),
        ),
      ],
    );
  }

  Widget _buildStepLine() {
    return Expanded(
      child: Container(
        height: 1,
        color: const Color(0xFFE2E8F0),
        margin: const EdgeInsets.symmetric(horizontal: 4),
      ),
    );
  }
}