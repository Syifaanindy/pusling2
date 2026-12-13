import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/pasien.dart';

class RekamMedisPage extends StatefulWidget {
  final Pasien pasien;

  const RekamMedisPage({
    super.key,
    required this.pasien,
  });

  @override
  State<RekamMedisPage> createState() => _RekamMedisPageState();
}

class _RekamMedisPageState extends State<RekamMedisPage> {
  final TextEditingController searchController = TextEditingController();
  final TextEditingController keluhanController = TextEditingController();
  final TextEditingController diagnosisController = TextEditingController();
  final TextEditingController terapiController = TextEditingController();
  final TextEditingController catatanController = TextEditingController();

  final CollectionReference _rekamMedisRef =
      FirebaseFirestore.instance.collection('RekamMedis');
  final CollectionReference _pasienRef =
      FirebaseFirestore.instance.collection('Pasien');

  String? _existingDocId;
  bool _isLoading = true;
  bool _isSaving = false;

  final List<String> daftarGejala = [
    'Demam',
    'Batuk',
    'Pilek',
    'Sakit kepala',
    'Mual',
    'Muntah',
    'Pusing',
    'Nyeri perut',
    'Diare',
    'Sesak napas',
    'Nyeri dada',
    'Lemas',
    'Sakit tenggorokan',
    'Nyeri otot',
    'Ruam kulit',
  ];

  final List<String> gejalaDipilih = [];

  final Color primaryColor = const Color(0xFF1689D3);
  final Color backgroundColor = const Color(0xFFF7F9FC);
  final Color textColor = const Color(0xFF243447);
  final Color secondaryColor = const Color(0xFF7B8794);

  @override
  void initState() {
    super.initState();
    _muatRekamMedis();
  }

  // READ: Muat data rekam medis pasien jika sudah pernah dibuat
  Future<void> _muatRekamMedis() async {
    try {
      final snap = await _rekamMedisRef
          .where('idPasien', isEqualTo: widget.pasien.idPasien)
          .limit(1)
          .get();

      if (!mounted) return;
      if (snap.docs.isNotEmpty) {
        final doc = snap.docs.first;
        final data = doc.data() as Map<String, dynamic>? ?? {};
        final gejalaRaw = data['gejala'];

        setState(() {
          _existingDocId = doc.id;
          keluhanController.text = (data['keluhan'] ?? '').toString();
          diagnosisController.text = (data['diagnosis'] ?? '').toString();
          terapiController.text = (data['terapi'] ?? '').toString();
          catatanController.text = (data['catatan'] ?? '').toString();
          gejalaDipilih.clear();
          if (gejalaRaw is List) {
            gejalaDipilih.addAll(gejalaRaw.map((e) => e.toString()));
          }
        });
      }
    } catch (e) {
      tampilkanPesan('Gagal memuat rekam medis lama: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // CREATE / UPDATE ke Firestore
  Future<void> _simpanKeFirestore(Map<String, dynamic> dataRekamMedis) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      final batch = FirebaseFirestore.instance.batch();

      final payload = {
        'idPasien': widget.pasien.idPasien,
        'nomorAntrean': widget.pasien.nomorAntrean,
        'namaPasien': widget.pasien.nama,
        'idDokter': uid,
        'gejala': List<String>.from(gejalaDipilih),
        'keluhan': keluhanController.text.trim(),
        'diagnosis': diagnosisController.text.trim(),
        'terapi': terapiController.text.trim(),
        'catatan': catatanController.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (_existingDocId != null) {
        batch.update(_rekamMedisRef.doc(_existingDocId), payload);
      } else {
        final newDoc = _rekamMedisRef.doc();
        batch.set(newDoc, {
          ...payload,
          'idRekamMedis': newDoc.id,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      batch.update(_pasienRef.doc(widget.pasien.idPasien), {
        'status': 'Selesai',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      if (!mounted) return;
      Navigator.pop(context, dataRekamMedis);
      tampilkanPesan('Rekam medis berhasil disimpan ke Firebase.');
    } on FirebaseException catch (e) {
      tampilkanPesan('Gagal menyimpan (${e.code}): ${e.message ?? '-'}');
    } catch (e) {
      tampilkanPesan('Terjadi kesalahan saat menyimpan: $e');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  // DELETE rekam medis jika sudah tersimpan
  Future<void> _hapusRekamMedis() async {
    if (_existingDocId == null || _isSaving) return;
    setState(() => _isSaving = true);

    try {
      await _rekamMedisRef.doc(_existingDocId).delete();
      if (!mounted) return;
      setState(() {
        _existingDocId = null;
        gejalaDipilih.clear();
        keluhanController.clear();
        diagnosisController.clear();
        terapiController.clear();
        catatanController.clear();
      });
      tampilkanPesan('Rekam medis berhasil dihapus.');
    } catch (e) {
      tampilkanPesan('Gagal menghapus rekam medis: $e');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  InputDecoration dekorasiInput({
    required String label,
    String? hint,
    Widget? prefixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: prefixIcon,
      filled: true,
      fillColor: Colors.white,
      labelStyle: TextStyle(color: secondaryColor, fontSize: 13),
      hintStyle: TextStyle(color: secondaryColor.withOpacity(0.7), fontSize: 13),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE3EAF0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE3EAF0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: primaryColor, width: 1.5),
      ),
    );
  }

  Widget judulBagian(String judul, {String? keterangan}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          judul,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor),
        ),
        if (keterangan != null) ...[
          const SizedBox(height: 4),
          Text(keterangan, style: TextStyle(fontSize: 12, color: secondaryColor)),
        ],
      ],
    );
  }

  BoxDecoration dekorasiCard() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE9EEF3)),
    );
  }

  void tampilkanPesan(String pesan) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(pesan),
        behavior: SnackBarBehavior.floating,
        backgroundColor: textColor,
      ),
    );
  }

  Widget informasiPasien() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: dekorasiCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          judulBagian('Informasi Pasien', keterangan: 'Pasien yang akan diperiksa.'),
          const SizedBox(height: 16),
          Row(
            children: [
              CircleAvatar(
                radius: 25,
                backgroundColor: const Color(0xFFE8F4FC),
                child: Icon(Icons.person, color: primaryColor, size: 28),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.pasien.nama,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: textColor),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'ID Pasien: ${widget.pasien.idPasien}',
                      style: TextStyle(fontSize: 12, color: secondaryColor),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Nomor Antrean: ${widget.pasien.nomorAntrean}',
                      style: TextStyle(fontSize: 12, color: secondaryColor),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 25),
          Row(
            children: [
              Expanded(child: detailPasien('Umur', '${widget.pasien.umur} tahun')),
              Expanded(child: detailPasien('Jenis Kelamin', widget.pasien.jenisKelamin)),
            ],
          ),
        ],
      ),
    );
  }

  Widget detailPasien(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: secondaryColor)),
        const SizedBox(height: 5),
        Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textColor)),
      ],
    );
  }

  Widget formGejala() {
    final hasilPencarian = searchController.text.trim().length < 2
        ? <String>[]
        : daftarGejala.where((gejala) {
            return gejala.toLowerCase().contains(searchController.text.toLowerCase().trim());
          }).toList();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: dekorasiCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          judulBagian(
            'Gejala yang Dialami',
            keterangan: 'Cari dan pilih gejala yang dialami pasien.',
          ),
          const SizedBox(height: 18),
          TextField(
            controller: searchController,
            onChanged: (_) => setState(() {}),
            decoration: dekorasiInput(
              label: 'Cari Gejala',
              hint: 'Masukkan nama gejala...',
              prefixIcon: Icon(Icons.search, color: primaryColor),
            ),
          ),
          const SizedBox(height: 14),
          if (searchController.text.trim().length < 2)
            Text(
              'Ketik minimal 2 huruf untuk mencari gejala.',
              style: TextStyle(color: secondaryColor, fontSize: 12),
            ),
          if (searchController.text.trim().length >= 2 && hasilPencarian.isEmpty)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                'Gejala tidak ditemukan.',
                style: TextStyle(color: secondaryColor, fontSize: 12),
              ),
            ),
          ...hasilPencarian.map((gejala) {
            return CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              activeColor: primaryColor,
              title: Text(gejala, style: TextStyle(color: textColor, fontSize: 13)),
              value: gejalaDipilih.contains(gejala),
              onChanged: (value) {
                setState(() {
                  if (value == true) {
                    if (!gejalaDipilih.contains(gejala)) gejalaDipilih.add(gejala);
                  } else {
                    gejalaDipilih.remove(gejala);
                  }
                });
              },
            );
          }),
          if (gejalaDipilih.isNotEmpty) ...[
            const Divider(height: 25),
            judulBagian('Gejala Dipilih'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: gejalaDipilih.map((gejala) {
                return Chip(
                  backgroundColor: const Color(0xFFE8F4FC),
                  label: Text(gejala, style: TextStyle(color: primaryColor, fontSize: 12)),
                  onDeleted: () => setState(() => gejalaDipilih.remove(gejala)),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget formKeluhan() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: dekorasiCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          judulBagian('Keluhan Utama', keterangan: 'Tuliskan keluhan yang disampaikan pasien.'),
          const SizedBox(height: 14),
          TextField(
            controller: keluhanController,
            maxLines: 3,
            decoration: dekorasiInput(
              label: 'Keluhan Utama',
              hint: 'Contoh: Demam sejak dua hari lalu...',
              prefixIcon: const Icon(Icons.edit_note),
            ).copyWith(alignLabelWithHint: true),
          ),
        ],
      ),
    );
  }

  Widget formDiagnosis() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: dekorasiCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          judulBagian('Diagnosis', keterangan: 'Masukkan hasil diagnosis pasien.'),
          const SizedBox(height: 14),
          TextField(
            controller: diagnosisController,
            maxLines: 2,
            decoration: dekorasiInput(
              label: 'Diagnosis / Kode ICD-10',
              hint: 'Masukkan diagnosis pasien...',
              prefixIcon: const Icon(Icons.medical_information_outlined),
            ),
          ),
        ],
      ),
    );
  }

  Widget formTerapi() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: dekorasiCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          judulBagian('Terapi', keterangan: 'Tuliskan tindakan atau terapi yang diberikan.'),
          const SizedBox(height: 14),
          TextField(
            controller: terapiController,
            maxLines: 4,
            decoration: dekorasiInput(
              label: 'Terapi',
              hint: 'Tuliskan tindakan atau terapi...',
              prefixIcon: const Icon(Icons.healing_outlined),
            ).copyWith(alignLabelWithHint: true),
          ),
        ],
      ),
    );
  }

  Widget catatanDokter() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: dekorasiCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          judulBagian('Catatan Dokter', keterangan: 'Tambahkan catatan tambahan jika diperlukan.'),
          const SizedBox(height: 14),
          TextField(
            controller: catatanController,
            maxLines: 4,
            decoration: dekorasiInput(
              label: 'Catatan',
              hint: 'Tuliskan catatan tambahan...',
              prefixIcon: const Icon(Icons.notes),
            ).copyWith(alignLabelWithHint: true),
          ),
        ],
      ),
    );
  }

  void simpanData() {
    if (gejalaDipilih.isEmpty) {
      tampilkanPesan('Pilih minimal satu gejala pasien.');
      return;
    }
    if (keluhanController.text.trim().isEmpty) {
      tampilkanPesan('Keluhan utama harus diisi.');
      return;
    }

    final dataRekamMedis = {
      'pasien': {
        'nama': widget.pasien.nama,
        'umur': widget.pasien.umur,
        'id': widget.pasien.idPasien,
        'nomor': widget.pasien.nomorAntrean,
        'jenisKelamin': widget.pasien.jenisKelamin,
        'keterangan': widget.pasien.keterangan ?? widget.pasien.jenisKelamin,
      },
      'gejala': List<String>.from(gejalaDipilih),
      'keluhan': keluhanController.text.trim(),
      'diagnosis': diagnosisController.text.trim(),
      'terapi': terapiController.text.trim(),
      'catatan': catatanController.text.trim(),
    };

    konfirmasiRekamMedis(dataRekamMedis);
  }

  void konfirmasiRekamMedis(Map<String, dynamic> dataRekamMedis) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            'Konfirmasi Rekam Medis',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Data Pasien', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('Nama: ${widget.pasien.nama}'),
                  Text('ID: ${widget.pasien.idPasien}'),
                  Text('Umur: ${widget.pasien.umur} tahun'),
                  Text('Jenis Kelamin: ${widget.pasien.jenisKelamin}'),
                  const SizedBox(height: 16),
                  const Text('Gejala Pasien', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  ...gejalaDipilih.asMap().entries.map(
                        (entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Text('${entry.key + 1}. ${entry.value}'),
                        ),
                      ),
                  const SizedBox(height: 16),
                  const Text('Keluhan Utama', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(keluhanController.text.trim()),
                  const SizedBox(height: 16),
                  const Text('Diagnosis', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(
                    diagnosisController.text.trim().isEmpty
                        ? '-'
                        : diagnosisController.text.trim(),
                  ),
                  const SizedBox(height: 16),
                  const Text('Terapi', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(
                    terapiController.text.trim().isEmpty ? '-' : terapiController.text.trim(),
                  ),
                  if (catatanController.text.trim().isNotEmpty) ...[
                    const Divider(height: 25),
                    const Text('Catatan Dokter', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text(catatanController.text.trim()),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Periksa Lagi'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
              ),
              onPressed: _isSaving
                  ? null
                  : () async {
                      Navigator.pop(dialogContext);
                      await _simpanKeFirestore(dataRekamMedis);
                    },
              child: Text(_isSaving ? 'Menyimpan...' : 'Konfirmasi'),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    searchController.dispose();
    keluhanController.dispose();
    diagnosisController.dispose();
    terapiController.dispose();
    catatanController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: textColor,
        elevation: 0,
        title: const Text(
          'Rekam Medis',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          if (_existingDocId != null)
            IconButton(
              onPressed: _isSaving ? null : _hapusRekamMedis,
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              tooltip: 'Hapus rekam medis',
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  informasiPasien(),
                  const SizedBox(height: 20),
                  formGejala(),
                  const SizedBox(height: 20),
                  formKeluhan(),
                  const SizedBox(height: 20),
                  formDiagnosis(),
                  const SizedBox(height: 20),
                  formTerapi(),
                  const SizedBox(height: 20),
                  catatanDokter(),
                  const SizedBox(height: 25),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _isSaving ? null : simpanData,
                      icon: const Icon(Icons.save_outlined),
                      label: Text(
                        _isSaving ? 'Menyimpan...' : 'Simpan Rekam Medis',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }
}