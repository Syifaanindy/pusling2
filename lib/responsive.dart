import 'dart:math' as math;

import 'package:flutter/material.dart';

// ===== Pengaturan tata letak adaptif (padanan `responsive.dart` EMBIM) =====
//
// Dipakai bersama oleh semua halaman agar tampilan menyesuaikan ukuran
// layar di Device Preview:
//   - lebar < 600      : ponsel (1 kolom)
//   - lebar 600–1023   : tablet (2 kolom)
//   - lebar >= 1024    : tablet besar / layar lebar (hingga 3 kolom)

class Responsif {
  Responsif._();

  static const double batasTablet = 600;
  static const double batasLebar = 1024;

  static double lebarLayar(BuildContext context) =>
      MediaQuery.sizeOf(context).width;

  static bool isTablet(BuildContext context) =>
      lebarLayar(context) >= batasTablet;

  /// Padding isi halaman agar konten selebar [maxWidth] berada di tengah.
  static EdgeInsets paddingTengah(
    BuildContext context, {
    double maxWidth = 680,
    double vertical = 16,
    double minHorizontal = 16,
  }) {
    final sisi = math.max(minHorizontal, (lebarLayar(context) - maxWidth) / 2);
    return EdgeInsets.symmetric(horizontal: sisi, vertical: vertical);
  }
}

/// Membatasi lebar [child] dan menaruhnya di tengah secara horizontal.
class KontenTengah extends StatelessWidget {
  const KontenTengah({super.key, required this.child, this.maxWidth = 680});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Menyusun kartu dalam beberapa kolom sesuai lebar yang tersedia.
class GridResponsif extends StatelessWidget {
  const GridResponsif({
    super.key,
    required this.children,
    this.lebarMinKartu = 300,
    this.kolomMaks = 3,
    this.jarak = 16,
  });

  final List<Widget> children;
  final double lebarMinKartu;
  final int kolomMaks;
  final double jarak;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final lebar = constraints.maxWidth;
        final int kolom = lebar.isFinite
            ? ((lebar + jarak) / (lebarMinKartu + jarak))
                  .floor()
                  .clamp(1, kolomMaks)
                  .toInt()
            : 1;

        if (kolom == 1) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) SizedBox(height: jarak),
                children[i],
              ],
            ],
          );
        }

        final lebarKartu = ((lebar - jarak * (kolom - 1)) / kolom).floorToDouble();
        return Wrap(
          spacing: jarak,
          runSpacing: jarak,
          children: [
            for (final anak in children)
              SizedBox(width: lebarKartu, child: anak),
          ],
        );
      },
    );
  }
}
