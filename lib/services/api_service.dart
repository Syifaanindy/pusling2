import '../data/remote/dio_client.dart';
import '../data/remote/pusling_api.dart';

/// Satu objek PuslingApi untuk seluruh aplikasi (dibuat sekali saja).
/// Sama seperti `services/api_service.dart` di EMBIM.
class ApiService {
  ApiService._();

  static final PuslingApi api = PuslingApi(DioClient.buat());

  /// Menjalankan pemanggilan API dan menerjemahkan error Dio menjadi
  /// ApiException dengan pesan berbahasa Indonesia.
  static Future<T> panggil<T>(Future<T> Function(PuslingApi api) aksi) async {
    try {
      return await aksi(api);
    } catch (e) {
      throw ApiException.dari(e);
    }
  }
}
