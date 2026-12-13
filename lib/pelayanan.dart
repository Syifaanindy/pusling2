import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class BiayaLayananPage extends StatefulWidget {
  const BiayaLayananPage({Key? key}) : super(key: key);

  @override
  State<BiayaLayananPage> createState() => _BiayaLayananPageState();
}

class _BiayaLayananPageState extends State<BiayaLayananPage> {
  // REFERENSI COLLECTION FIRESTORE
  final CollectionReference layananRef =
      FirebaseFirestore.instance.collection('Layanan');

  // CONTROLLER FORM
  final TextEditingController namaController = TextEditingController();
  final TextEditingController hargaController = TextEditingController();

  bool _isSaving = false;

  // FORMAT HARGA RUPIAH
  String formatRupiah(num harga) {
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

  int _parseHarga(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  void _showMessage(String pesan) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(pesan)),
    );
  }

  // FORM TAMBAH DAN EDIT LAYANAN (TERHUBUNG FIRESTORE)
  void tampilkanForm({DocumentSnapshot? doc}) {
    bool sedangEdit = doc != null;

    if (sedangEdit) {
      final data = doc.data() as Map<String, dynamic>? ?? {};
      namaController.text = (data['namaLayanan'] ?? '').toString();
      hargaController.text = _parseHarga(data['hargaLayanan']).toString();
    } else {
      namaController.clear();
      hargaController.clear();
    }

    setState(() => _isSaving = false);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            Future<void> simpanKeFirestore() async {
              String nama = namaController.text.trim();
              int? harga = int.tryParse(
                hargaController.text.trim(),
              );

              // VALIDASI INPUT
              if (nama.isEmpty || harga == null || harga <= 0) {
                _showMessage(
                  'Nama dan harga layanan harus diisi dengan benar.',
                );
                return;
              }

              setDialogState(() => _isSaving = true);

              try {
                if (sedangEdit) {
                  // UPDATE DATA DI FIRESTORE
                  await doc.reference.update({
                    'namaLayanan': nama,
                    'hargaLayanan': harga,
                    'updatedAt': FieldValue.serverTimestamp(),
                  });
                } else {
                  // TAMBAH DATA KE FIRESTORE
                  await layananRef.add({
                    'namaLayanan': nama,
                    'hargaLayanan': harga,
                    'createdAt': FieldValue.serverTimestamp(),
                    'updatedAt': FieldValue.serverTimestamp(),
                  });
                }

                if (dialogContext.mounted) Navigator.pop(dialogContext);
                _showMessage(
                  sedangEdit
                      ? 'Layanan berhasil diperbarui.'
                      : 'Layanan berhasil ditambahkan.',
                );
              } catch (e) {
                _showMessage('Gagal menyimpan: $e');
                setDialogState(() => _isSaving = false);
              }
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Text(
                sedangEdit ? 'Edit Layanan' : 'Tambah Layanan',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF243447),
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // INPUT NAMA LAYANAN
                  TextField(
                    controller: namaController,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: 'Nama Layanan',
                      hintText: 'Masukkan nama layanan',
                      prefixIcon: const Icon(
                        Icons.medical_services_outlined,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // INPUT HARGA LAYANAN
                  TextField(
                    controller: hargaController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Harga Layanan',
                      hintText: 'Contoh: 25000',
                      prefixText: 'Rp ',
                      prefixIcon: const Icon(
                        Icons.payments_outlined,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                // TOMBOL BATAL
                TextButton(
                  onPressed: _isSaving
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Batal'),
                ),

                // TOMBOL SIMPAN
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF176EB0),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _isSaving ? null : simpanKeFirestore,
                  child: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          sedangEdit ? 'Simpan Perubahan' : 'Tambah',
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // KONFIRMASI HAPUS LAYANAN (DARI FIRESTORE)
  void konfirmasiHapus(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final nama = (data['namaLayanan'] ?? '-').toString();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Hapus Layanan?'),
          content: Text(
            'Apakah kamu yakin ingin menghapus $nama?',
          ),
          actions: [
            // BATAL HAPUS
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Batal'),
            ),

            // KONFIRMASI HAPUS
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                try {
                  await doc.reference.delete();
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                  _showMessage('Layanan berhasil dihapus.');
                } catch (e) {
                  _showMessage('Gagal menghapus: $e');
                }
              },
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    namaController.dispose();
    hargaController.dispose();
    super.dispose();
  }

  // TAMPILAN HALAMAN
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),

      // APP BAR
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF176EB0),
        elevation: 0,
        title: Text(
          'Layanan & Biaya',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // JUDUL DAN JUMLAH LAYANAN
            StreamBuilder<QuerySnapshot>(
              stream: layananRef.snapshots(),
              builder: (context, snapshot) {
                final jumlah = snapshot.hasData ? snapshot.data!.docs.length : 0;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Daftar Layanan',
                      style: GoogleFonts.inter(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF243447),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE7F7F1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$jumlah Layanan',
                        style: GoogleFonts.inter(
                          color: const Color(0xFF269B7B),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 6),

            Text(
              'Kelola jenis layanan dan biaya pemeriksaan Pusling.',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: const Color(0xFF7B8794),
              ),
            ),

            const SizedBox(height: 20),

            // DAFTAR LAYANAN DARI FIRESTORE (REALTIME)
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: layananRef.snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.cloud_off_outlined,
                            size: 48,
                            color: Color(0xFF7B8794),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Gagal memuat data.\n${snapshot.error}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFF7B8794),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  final docs = snapshot.data?.docs ?? [];

                  if (docs.isEmpty) {
                    return const Center(
                      child: Text(
                        'Belum ada layanan.',
                        style: TextStyle(
                          color: Color(0xFF7B8794),
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final doc = docs[index];
                      final data =
                          doc.data() as Map<String, dynamic>? ?? {};
                      final namaLayanan =
                          (data['namaLayanan'] ?? '-').toString();
                      final hargaLayanan = _parseHarga(
                        data['hargaLayanan'],
                      );

                      return Container(
                        margin: const EdgeInsets.only(
                          bottom: 12,
                        ),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            // IKON LAYANAN
                            Container(
                              width: 45,
                              height: 45,
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAF4FF),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.medical_services_outlined,
                                color: Color(0xFF3994E8),
                              ),
                            ),

                            const SizedBox(width: 12),

                            // INFORMASI LAYANAN
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    namaLayanan,
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF243447),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    formatRupiah(hargaLayanan),
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      color: const Color(0xFF1686D2),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // TOMBOL EDIT DAN DELETE
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  onPressed: () {
                                    tampilkanForm(doc: doc);
                                  },
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    color: Color(0xFF176EB0),
                                  ),
                                  tooltip: 'Edit layanan',
                                ),
                                IconButton(
                                  onPressed: () {
                                    konfirmasiHapus(doc);
                                  },
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                  tooltip: 'Hapus layanan',
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),

      // TOMBOL TAMBAH LAYANAN
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          tampilkanForm();
        },
        backgroundColor: const Color(0xFF176EB0),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Layanan'),
      ),
    );
  }
}
