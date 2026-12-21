import 'package:flutter/material.dart';

/// Konfigurasi terpusat Pusling+ (padanan `config/api_config.dart` di EMBIM).
/// Alamat API MySQL ada di `api_config.dart`; file ini untuk tema aplikasi.
class AppConfig {
  AppConfig._();

  static const String namaApp = 'Pusling+';

  // Warna tema (dulu tersebar di main.dart/halaman).
  static const Color primaryColor = Color(0xFF1689D3);
  static const Color backgroundColor = Colors.white;
  static const Color borderColor = Color(0xFFE5E7EB);
  static const Color mutedColor = Color(0xFF6A7282);
}
