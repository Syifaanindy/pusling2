import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../config/api_config.dart';

/// Konfigurasi Dio (HTTP client) yang dipakai PuslingApi.
/// Sama seperti `data/remote/dio_client.dart` di EMBIM.
class DioClient {
  DioClient._();

  static Dio buat() {
    final dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
      ),
    );
    // Menampilkan log request/response di Debug Console saat mode debug.
    if (kDebugMode) {
      dio.interceptors.add(
        LogInterceptor(
          requestBody: false,
          responseBody: false,
          logPrint: (pesan) => debugPrint('[API] $pesan'),
        ),
      );
    }
    return dio;
  }
}

/// Error yang sudah diterjemahkan menjadi pesan berbahasa Indonesia.
/// Membaca field `pesan` dari JSON error backend (format EMBIM).
class ApiException implements Exception {
  const ApiException(this.pesan, {this.kodeStatus});

  final String pesan;
  final int? kodeStatus;

  factory ApiException.dari(Object error) {
    if (error is ApiException) return error;
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['pesan'] is String) {
        return ApiException(
          data['pesan'] as String,
          kodeStatus: error.response?.statusCode,
        );
      }
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.sendTimeout:
          return const ApiException('Server terlalu lama merespons. Coba lagi.');
        case DioExceptionType.connectionError:
          return ApiException(
            'Tidak bisa terhubung ke server API (${ApiConfig.baseUrl}). '
            'Pastikan XAMPP (MySQL) dan "npm start" di folder backend sudah berjalan.',
          );
        default:
          return ApiException(
            'Terjadi kesalahan jaringan (${error.response?.statusCode ?? '-'}).',
            kodeStatus: error.response?.statusCode,
          );
      }
    }
    return ApiException('Terjadi kesalahan: $error');
  }

  @override
  String toString() => pesan;
}
