import 'package:flutter/material.dart';

/// Tampilan saat data sedang dimuat.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.pesan = 'Memuat data...'});

  final String pesan;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          const SizedBox(height: 12),
          Text(
            pesan,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }
}

/// Tampilan saat terjadi error, dengan tombol "Coba Lagi".
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.pesan, this.onCobaLagi});

  final String pesan;
  final VoidCallback? onCobaLagi;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_outlined, size: 40, color: Color(0xFFB91C1C)),
          const SizedBox(height: 10),
          Text(
            pesan,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: Color(0xFF475569), height: 1.4),
          ),
          if (onCobaLagi != null) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onCobaLagi,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Coba Lagi'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Tampilan saat data kosong.
class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.pesan,
    this.icon = Icons.inbox_outlined,
    this.aksi,
    this.labelAksi,
  });

  final String pesan;
  final IconData icon;
  final VoidCallback? aksi;
  final String? labelAksi;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: const Color(0xFF94A3B8)),
          const SizedBox(height: 10),
          Text(
            pesan,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
          ),
          if (aksi != null && labelAksi != null) ...[
            const SizedBox(height: 12),
            FilledButton(onPressed: aksi, child: Text(labelAksi!)),
          ],
        ],
      ),
    );
  }
}

/// Menampilkan SnackBar: hijau untuk berhasil, merah untuk gagal.
void tampilkanPesan(BuildContext context, String pesan, {bool berhasil = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(pesan), backgroundColor: berhasil ? Colors.green : null),
  );
}
