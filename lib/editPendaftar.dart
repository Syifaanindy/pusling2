import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Halaman edit dengan form yang SAMA PERSIS field-nya seperti
/// `lib/pendaftaran.dart` (RegistrasiScreen):
/// Section 1 Data pasien: NIK, Nama, Usia, Pembayaran, Kategori.
/// Section 2 Asesmen awal: BB, TB, Tekanan darah, Catatan awal.
/// Section 3 Layanan: checkbox multi-pilih dari koleksi Layanan
/// (disimpan ke Pendaftaran.idPelayanan sebagai array + Transaksi dihitung ulang).
///
/// Dibuka dari tombol "Edit Data" di antrean. Saat dibuka, data lama
/// (Pasien + AsesmenAwal) dimuat dulu lalu bisa diubah dan disimpan
/// kembali ke dokumen yang sama (update, bukan tambah baru).
class EditPasienPage extends StatefulWidget {
  final String pasienDocId;
  final String nomorAntrean;

  const EditPasienPage({
    super.key,
    required this.pasienDocId,
    required this.nomorAntrean,
  });

  @override
  State<EditPasienPage> createState() => _EditPasienPageState();
}

class _EditPasienPageState extends State<EditPasienPage> {
  final nikController = TextEditingController();
  final namaController = TextEditingController();
  final usiaController = TextEditingController();
  final bbController = TextEditingController();
  final tbController = TextEditingController();
  final sistolikController = TextEditingController();
  final diastolikController = TextEditingController();
  final catatanController = TextEditingController();

  String selectedPembayaran = 'BPJS';
  String selectedKategori = 'Dewasa';

  // Tahap 3: sama seperti pendaftaran — array id dokumen Layanan.
  Set<String> selectedLayananIds = {};

  bool _loading = true;
  bool _isSaving = false;
  String? _pendaftaranDocId;
  String? _asesmenDocId;
  String? _transaksiDocId;
  String _statusPasien = 'Menunggu';

  static const _daftarPembayaran = ['BPJS', 'Mandiri', 'Asuransi'];
  static const _daftarKategori = ['Dewasa', 'Anak-anak', 'Lansia'];

  @override
  void initState() {
    super.initState();
    _muatData();
  }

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

  double? _parseDouble(String text) {
    return double.tryParse(text.trim().replaceAll(',', '.'));
  }

  int _parseHarga(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  String _formatRupiah(num harga) {
    String angka = harga.toInt().toString();
    String hasil = '';
    int hitung = 0;
    for (int i = angka.length - 1; i >= 0; i--) {
      hasil = angka[i] + hasil;
      hitung++;
      if (hitung % 3 == 0 && i != 0) {
        hasil = '.$hasil';
      }
    }
    return 'Rp$hasil';
  }

  Future<void> _muatData() async {
    try {
      final db = FirebaseFirestore.instance;

      // 1. Dokumen Pasien (wajib ada).
      final pasienDoc =
          await db.collection('Pasien').doc(widget.pasienDocId).get();
      final pasien = pasienDoc.data() ?? {};

      // 2. Pendaftaran terkait (opsional, untuk relasi + layanan).
      String? pendaftaranId;
      List<String> layananTerpilih = [];
      try {
        final daftar = await db
            .collection('Pendaftaran')
            .where('idPasien', isEqualTo: widget.pasienDocId)
            .limit(1)
            .get();
        QueryDocumentSnapshot? daftarDoc;
        if (daftar.docs.isNotEmpty) {
          daftarDoc = daftar.docs.first;
        } else {
          // Fallback: idPasien kadang disimpan sebagai idPasien field,
          // kadang docId == idPasien. Coba cari by idPasien field juga.
          final byField = await db
              .collection('Pendaftaran')
              .where('idPasien',
                  isEqualTo: (pasien['idPasien'] ?? widget.pasienDocId))
              .limit(1)
              .get();
          if (byField.docs.isNotEmpty) {
            daftarDoc = byField.docs.first;
          }
        }
        if (daftarDoc != null) {
          pendaftaranId = daftarDoc.id;
          final rawLayanan =
              (daftarDoc.data() as Map<String, dynamic>?)?['idPelayanan'];
          if (rawLayanan is List) {
            layananTerpilih =
                rawLayanan.map((e) => e.toString()).toList();
          }
        }
      } catch (_) {}

      // 2b. Transaksi terkait (opsional, untuk update totalBiaya nanti).
      String? transaksiId;
      try {
        if (pendaftaranId != null) {
          final trx = await db
              .collection('Transaksi')
              .where('idPendaftaran', isEqualTo: pendaftaranId)
              .limit(1)
              .get();
          if (trx.docs.isNotEmpty) {
            transaksiId = trx.docs.first.id;
          }
        }
      } catch (_) {}

      // 3. AsesmenAwal terkait (opsional — kalau belum ada, form dikosongkan).
      Map<String, dynamic>? asesmen;
      String? asesmenId;
      try {
        QuerySnapshot q;
        if (pendaftaranId != null) {
          q = await db
              .collection('AsesmenAwal')
              .where('idPendaftaran', isEqualTo: pendaftaranId)
              .limit(1)
              .get();
          if (q.docs.isEmpty) {
            q = await db
                .collection('AsesmenAwal')
                .where('idPasien', isEqualTo: widget.pasienDocId)
                .limit(1)
                .get();
          }
        } else {
          q = await db
              .collection('AsesmenAwal')
              .where('idPasien', isEqualTo: widget.pasienDocId)
              .limit(1)
              .get();
        }
        if (q.docs.isNotEmpty) {
          asesmenId = q.docs.first.id;
          asesmen = q.docs.first.data() as Map<String, dynamic>?;
        }
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        nikController.text = (pasien['nik'] ?? '').toString();
        namaController.text = (pasien['nama'] ?? '').toString();
        usiaController.text = (pasien['umur'] ?? '').toString();

        final bpjs = (pasien['statusBPJS'] ?? 'BPJS').toString();
        selectedPembayaran =
            _daftarPembayaran.contains(bpjs) ? bpjs : _daftarPembayaran.first;

        final kat = (pasien['kategoriPasien'] ?? 'Dewasa').toString();
        selectedKategori =
            _daftarKategori.contains(kat) ? kat : _daftarKategori.first;

        _statusPasien = (pasien['status'] ?? 'Menunggu').toString();
        _pendaftaranDocId = pendaftaranId;
        _asesmenDocId = asesmenId;
        _transaksiDocId = transaksiId;
        selectedLayananIds = layananTerpilih.toSet();

        if (asesmen != null) {
          bbController.text = (asesmen['bb'] ?? '').toString();
          tbController.text = (asesmen['tb'] ?? '').toString();
          final td = (asesmen['tekananDarah'] ?? '').toString();
          if (td.contains('/')) {
            final parts = td.split('/');
            sistolikController.text = parts[0].trim();
            if (parts.length > 1) diastolikController.text = parts[1].trim();
          } else {
            sistolikController.text = td;
          }
          catatanController.text = (asesmen['catatanAwal'] ?? '').toString();
        }
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat data pasien: $e')),
      );
    }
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
    if (sistolik == null ||
        diastolik == null ||
        sistolik <= 0 ||
        diastolik <= 0) {
      return 'Tekanan darah (sistolik/diastolik) wajib diisi dengan angka yang valid.';
    }
    if (sistolik <= diastolik) {
      return 'Sistolik harus lebih besar dari diastolik.';
    }
    return null;
  }

  Future<void> _simpan() async {
    if (_isSaving) return;
    final error = _validasiForm();
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.red),
      );
      return;
    }
    setState(() => _isSaving = true);
    try {
      final db = FirebaseFirestore.instance;
      final idUserLogin = FirebaseAuth.instance.currentUser?.uid;
      final batch = db.batch();

      final sistolik = int.parse(sistolikController.text.trim());
      final diastolik = int.parse(diastolikController.text.trim());

      // totalBiaya dihitung ulang dari server sesuai layanan yang dicentang.
      int totalBiaya = 0;
      for (final id in selectedLayananIds) {
        final snap = await db.collection('Layanan').doc(id).get();
        final data = snap.data();
        if (data != null) {
          totalBiaya += _parseHarga(data['hargaLayanan']);
        }
      }

      // Update dokumen Pasien yang SAMA (tidak buat baru).
      final pasienRef = db.collection('Pasien').doc(widget.pasienDocId);
      batch.update(pasienRef, {
        'nik': nikController.text.trim().replaceAll(' ', ''),
        'nama': namaController.text.trim(),
        'umur': int.parse(usiaController.text.trim()),
        'statusBPJS': selectedPembayaran,
        'kategoriPasien': selectedKategori,
      });

      // Update Pendaftaran: idPelayanan = array layanan yang dipilih.
      if (_pendaftaranDocId != null) {
        batch.update(
          db.collection('Pendaftaran').doc(_pendaftaranDocId),
          {
            'idPelayanan': selectedLayananIds.toList(),
          },
        );
      }

      // Update / buat Transaksi terkait: totalBiaya baru + idUser login.
      if (_pendaftaranDocId != null) {
        final trxData = {
          'idPendaftaran': _pendaftaranDocId,
          'idUser': idUserLogin,
          'totalBiaya': totalBiaya,
          'updatedAt': FieldValue.serverTimestamp(),
        };
        if (_transaksiDocId != null) {
          batch.update(
            db.collection('Transaksi').doc(_transaksiDocId),
            trxData,
          );
        } else {
          final baru = db.collection('Transaksi').doc();
          batch.set(baru, {
            ...trxData,
            'idTransaksi': baru.id,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }

      // Update / buat AsesmenAwal terkait (tanpa cekGulaDarah lagi).
      final asesmenData = {
        'idPasien': widget.pasienDocId,
        'idPendaftaran':
            _pendaftaranDocId ?? widget.pasienDocId, // fallback aman
        'bb': _parseDouble(bbController.text),
        'tb': _parseDouble(tbController.text),
        'tekananDarah': '$sistolik/$diastolik',
        'catatanAwal': catatanController.text.trim(),
      };
      if (_asesmenDocId != null) {
        batch.update(
            db.collection('AsesmenAwal').doc(_asesmenDocId), asesmenData);
      } else {
        final baru = db.collection('AsesmenAwal').doc();
        batch.set(baru, {
          ...asesmenData,
          'idAsesmen': baru.id,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Data pasien berhasil diperbarui.')),
      );
      Navigator.pop(context);
    } on FirebaseException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan (${e.code}): ${e.message}'),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Terjadi kesalahan saat menyimpan: $e'),
          backgroundColor: Colors.red,
        ),
      );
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
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'EDIT DATA PASIEN',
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
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F8FD),
                              borderRadius: BorderRadius.circular(12),
                              border: const Border.fromBorderSide(
                                  BorderSide(color: Color(0xFFE2E8F0))),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.confirmation_number_outlined,
                                    size: 18, color: Color(0xFF007CBA)),
                                const SizedBox(width: 8),
                                Text(
                                  'Antrean ${widget.nomorAntrean} • Status: $_statusPasien',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              _buildStepCircle('1', 'Data pasien',
                                  isActive: true),
                              _buildStepLine(),
                              _buildStepCircle('2', 'Asesmen',
                                  isActive: true),
                              _buildStepLine(),
                              _buildStepCircle('3', 'Layanan',
                                  isActive: false),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // ===== SECTION 1: DATA PASIEN (sama kayak pendaftaran) =====
                          _buildSectionHeader('1', 'Data pasien',
                              'Identitas dan jenis pelayanan'),
                          const SizedBox(height: 16),
                          _buildLabel('NIK', isRequired: true),
                          _buildTextField(
                              controller: nikController,
                              hintText: '16 digit NIK',
                              keyboardType: TextInputType.number),
                          _buildLabel('Nama lengkap', isRequired: true),
                          _buildTextField(
                              controller: namaController,
                              hintText: 'Nama sesuai identitas'),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    _buildLabel('Usia', isRequired: true),
                                    _buildTextField(
                                        controller: usiaController,
                                        hintText: 'Tahun',
                                        keyboardType: TextInputType.number),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    _buildLabel('Pembayaran',
                                        isRequired: false),
                                    _buildDropdownField(
                                      value: selectedPembayaran,
                                      items: _daftarPembayaran,
                                      onChanged: (val) => setState(() =>
                                          selectedPembayaran = val!),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          _buildLabel('Kategori pasien',
                              isRequired: false),
                          _buildDropdownField(
                            value: selectedKategori,
                            items: _daftarKategori,
                            onChanged: (val) => setState(
                                () => selectedKategori = val!),
                          ),
                          const SizedBox(height: 20),
                          const Divider(
                              height: 1, color: Color(0xFFF1F5F9)),
                          const SizedBox(height: 20),

                          // ===== SECTION 2: ASESMEN AWAL =====
                          _buildSectionHeader('2', 'Asesmen awal',
                              'Dilakukan oleh petugas yang sama'),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    _buildLabelWithUnit(
                                        'Berat badan', 'kg',
                                        isRequired: true),
                                    _buildTextField(
                                        controller: bbController,
                                        hintText: 'Contoh: 55',
                                        keyboardType: const TextInputType
                                            .numberWithOptions(
                                            decimal: true)),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    _buildLabelWithUnit(
                                        'Tinggi badan', 'cm',
                                        isRequired: true),
                                    _buildTextField(
                                        controller: tbController,
                                        hintText: 'Contoh: 160',
                                        keyboardType: const TextInputType
                                            .numberWithOptions(
                                            decimal: true)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          _buildLabelWithUnit(
                              'Tekanan darah', 'mmHg',
                              isRequired: true),
                          Row(
                            children: [
                              Expanded(
                                  child: _buildTextField(
                                      controller: sistolikController,
                                      hintText: 'Sistolik',
                                      keyboardType:
                                          TextInputType.number)),
                              const Padding(
                                padding:
                                    EdgeInsets.symmetric(horizontal: 12),
                                child: Text('/',
                                    style: TextStyle(
                                        color: Colors.grey,
                                        fontSize: 16)),
                              ),
                              Expanded(
                                  child: _buildTextField(
                                      controller: diastolikController,
                                      hintText: 'Diastolik',
                                      keyboardType:
                                          TextInputType.number)),
                            ],
                          ),
                          _buildLabel('Catatan awal',
                              isRequired: false),
                          _buildTextField(
                            controller: catatanController,
                            hintText:
                                'Keluhan atau kondisi awal pasien',
                            maxLines: 3,
                          ),
                          const SizedBox(height: 20),
                          const Divider(
                              height: 1, color: Color(0xFFF1F5F9)),
                          const SizedBox(height: 20),

                          // ===== SECTION 3: LAYANAN (sama kayak pendaftaran) =====
                          _buildSectionHeader('3', 'Layanan',
                              'Pilih layanan tambahan, boleh lebih dari satu'),
                          const SizedBox(height: 16),
                          StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('Layanan')
                                .snapshots(),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(16),
                                    child:
                                        CircularProgressIndicator(),
                                  ),
                                );
                              }
                              if (snapshot.hasError) {
                                return Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEF2F2),
                                    borderRadius:
                                        BorderRadius.circular(16),
                                    border: Border.all(
                                        color:
                                            const Color(0xFFFECACA)),
                                  ),
                                  child: Text(
                                    'Gagal memuat layanan: ${snapshot.error}',
                                    style: const TextStyle(
                                        color: Colors.red,
                                        fontSize: 12),
                                  ),
                                );
                              }
                              final docs =
                                  snapshot.data?.docs ?? [];
                              if (docs.isEmpty) {
                                return Container(
                                  padding:
                                      const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color:
                                        const Color(0xFFFAFAFA),
                                    borderRadius:
                                        BorderRadius.circular(16),
                                    border: Border.all(
                                        color: const Color(
                                            0xFFF1F5F9)),
                                  ),
                                  child: const Text(
                                    'Belum ada layanan. Tambahkan dulu di menu Layanan & Biaya.',
                                    style: TextStyle(
                                        color: Colors.grey,
                                        fontSize: 12),
                                  ),
                                );
                              }

                              int totalHarga = 0;
                              for (final d in docs) {
                                if (selectedLayananIds
                                    .contains(d.id)) {
                                  final data = d.data()
                                          as Map<String,
                                              dynamic>? ??
                                      {};
                                  totalHarga += _parseHarga(
                                      data['hargaLayanan']);
                                }
                              }

                              return Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    decoration: BoxDecoration(
                                      color:
                                          const Color(0xFFFAFAFA),
                                      borderRadius:
                                          BorderRadius.circular(
                                              16),
                                      border: Border.all(
                                          color: const Color(
                                              0xFFF1F5F9)),
                                    ),
                                    child:
                                        ListView.separated(
                                      shrinkWrap: true,
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      itemCount: docs.length,
                                      separatorBuilder:
                                          (_, __) =>
                                              const Divider(
                                        height: 1,
                                        color:
                                            Color(0xFFF1F5F9),
                                      ),
                                      itemBuilder:
                                          (context, index) {
                                        final doc =
                                            docs[index];
                                        final data = doc.data()
                                                as Map<String,
                                                    dynamic>? ??
                                            {};
                                        final nama =
                                            (data['namaLayanan'] ??
                                                    '-')
                                                .toString();
                                        final harga =
                                            _parseHarga(data[
                                                'hargaLayanan']);
                                        final checked =
                                            selectedLayananIds
                                                .contains(
                                                    doc.id);
                                        return CheckboxListTile(
                                          value: checked,
                                          onChanged: (val) =>
                                              setState(() {
                                            if (val ==
                                                true) {
                                              selectedLayananIds
                                                  .add(doc
                                                      .id);
                                            } else {
                                              selectedLayananIds
                                                  .remove(
                                                      doc.id);
                                            }
                                          }),
                                          controlAffinity:
                                              ListTileControlAffinity
                                                  .leading,
                                          activeColor:
                                              const Color(
                                                  0xFF007CBA),
                                          contentPadding:
                                              const EdgeInsets
                                                  .symmetric(
                                                  horizontal:
                                                      8),
                                          title: Text(
                                            nama,
                                            style:
                                                const TextStyle(
                                              fontWeight:
                                                  FontWeight
                                                      .w600,
                                              fontSize:
                                                  13,
                                            ),
                                          ),
                                          subtitle: Text(
                                            _formatRupiah(
                                                harga),
                                            style:
                                                const TextStyle(
                                              color: Color(
                                                  0xFF007CBA),
                                              fontWeight:
                                                  FontWeight
                                                      .bold,
                                              fontSize:
                                                  11,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    selectedLayananIds
                                            .isEmpty
                                        ? 'Belum ada layanan dipilih (opsional).'
                                        : '${selectedLayananIds.length} layanan dipilih • Total ${_formatRupiah(totalHarga)}',
                                    style: TextStyle(
                                      color: selectedLayananIds
                                              .isEmpty
                                          ? Colors.grey
                                          : const Color(
                                              0xFF007CBA),
                                      fontSize: 11,
                                      fontWeight:
                                          FontWeight.w600,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 24),

                          Row(
                            children: [
                              Expanded(
                                flex: 1,
                                child: OutlinedButton(
                                  onPressed: _isSaving
                                      ? null
                                      : () =>
                                          Navigator.pop(context),
                                  style:
                                      OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 14),
                                    side: const BorderSide(
                                        color:
                                            Color(0xFFE2E8F0)),
                                    shape:
                                        RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(
                                              24),
                                    ),
                                  ),
                                  child: const Text('Batal',
                                      style: TextStyle(
                                          color: Colors.black87,
                                          fontWeight:
                                              FontWeight.w600)),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 2,
                                child: ElevatedButton(
                                  onPressed:
                                      _isSaving ? null : _simpan,
                                  style:
                                      ElevatedButton.styleFrom(
                                    backgroundColor:
                                        const Color(0xFF007CBA),
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 14),
                                    elevation: 0,
                                    shape:
                                        RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(
                                              24),
                                    ),
                                  ),
                                  child: _isSaving
                                      ? const Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment
                                                  .center,
                                          children: [
                                            SizedBox(
                                              width: 16,
                                              height: 16,
                                              child:
                                                  CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            ),
                                            SizedBox(width: 8),
                                            Text(
                                              'Menyimpan...',
                                              style: TextStyle(
                                                  color: Colors
                                                      .white,
                                                  fontWeight:
                                                      FontWeight
                                                          .bold,
                                                  fontSize:
                                                      13),
                                            ),
                                          ],
                                        )
                                      : const Text(
                                          'Simpan Perubahan',
                                          style: TextStyle(
                                              color: Colors.white,
                                              fontWeight:
                                                  FontWeight.bold,
                                              fontSize: 13),
                                        ),
                                ),
                              ),
                            ],
                          ),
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
          Text(text,
              style: const TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 12)),
          if (isRequired) ...[
            const SizedBox(width: 2),
            const Text('*',
                style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                    fontSize: 13)),
          ] else ...[
            const SizedBox(width: 4),
            const Text('(Opsional)',
                style: TextStyle(
                    color: Colors.grey, fontSize: 11)),
          ]
        ],
      ),
    );
  }

  Widget _buildLabelWithUnit(String text, String unit,
      {required bool isRequired}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, top: 12),
      child: Row(
        children: [
          Text(text,
              style: const TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 12)),
          const SizedBox(width: 4),
          Text(unit,
              style:
                  const TextStyle(color: Colors.grey, fontSize: 11)),
          if (isRequired) ...[
            const SizedBox(width: 2),
            const Text('*',
                style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                    fontSize: 13)),
          ]
        ],
      ),
    );
  }

  Widget _buildSectionHeader(
      String number, String title, String subtitle) {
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
            Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 15)),
            Text(subtitle,
                style:
                    const TextStyle(color: Colors.grey, fontSize: 11)),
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
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle:
            const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        filled: true,
        fillColor: const Color(0xFFFAFAFA),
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
      onChanged: onChanged,
      items: items
          .map((item) =>
              DropdownMenuItem(value: item, child: Text(item)))
          .toList(),
      decoration: InputDecoration(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        filled: true,
        fillColor: const Color(0xFFFAFAFA),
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

  Widget _buildStepCircle(String number, String title,
      {required bool isActive}) {
    return Row(
      children: [
        CircleAvatar(
          radius: 10,
          backgroundColor: isActive
              ? const Color(0xFF007CBA)
              : const Color(0xFFF1F5F9),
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
            fontWeight:
                isActive ? FontWeight.w600 : FontWeight.normal,
            color: isActive
                ? const Color(0xFF007CBA)
                : Colors.grey[500],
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
