import 'package:flutter/foundation.dart';

/// Alamat server API Pusling+ (Node.js + MySQL/XAMPP) yang berjalan di laptop.
///
/// Pola sama seperti `config/api_config.dart` di EMBIM:
/// - Chrome (Flutter Web)      : http://localhost:3000/api
/// - Emulator Android          : http://10.0.2.2:3000/api
///   (10.0.2.2 adalah alamat laptop jika dilihat dari dalam emulator)
/// - HP Android asli (satu WiFi dengan laptop): isi [alamatLaptop] dengan
///   IP laptop, misalnya '192.168.1.5'. Cek IP lewat `ipconfig`.
///
/// Alamat juga bisa diganti tanpa mengubah kode:
/// flutter run --dart-define=API_URL=http://192.168.1.5:3000/api
class ApiConfig {
  ApiConfig._();

  static const int port = 3000;

  /// Kosongkan jika memakai Chrome atau emulator.
  static const String alamatLaptop = '';

  static const String _dariDartDefine = String.fromEnvironment('API_URL');

  /// Alamat dasar seluruh endpoint, contoh: http://localhost:3000/api
  static String get baseUrl {
    if (_dariDartDefine.isNotEmpty) return _dariDartDefine;
    if (alamatLaptop.isNotEmpty) return 'http://$alamatLaptop:$port/api';
    if (kIsWeb) return 'http://localhost:$port/api';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:$port/api';
    }
    return 'http://localhost:$port/api';
  }
}
