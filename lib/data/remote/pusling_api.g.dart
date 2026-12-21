// Implementasi PuslingApi (Retrofit) dengan format yang sama seperti hasil
// retrofit_generator, ditulis manual seperti embim_api.g.dart di EMBIM
// supaya proyek bisa langsung dijalankan tanpa build_runner.

part of 'pusling_api.dart';

class _PuslingApi implements PuslingApi {
  _PuslingApi(this._dio, {this.baseUrl});

  final Dio _dio;

  String? baseUrl;

  String _url(String path) => '${baseUrl ?? _dio.options.baseUrl}$path';

  Future<Map<String, dynamic>> _objek(
    String method,
    String path, {
    Object? data,
    Map<String, dynamic>? query,
  }) async {
    query?.removeWhere((key, value) => value == null);
    final result = await _dio.request<Map<String, dynamic>>(
      _url(path),
      data: data,
      queryParameters: query,
      options: Options(method: method),
    );
    return result.data!;
  }

  Future<List<dynamic>> _daftar(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    query?.removeWhere((key, value) => value == null);
    final result = await _dio.request<List<dynamic>>(
      _url(path),
      queryParameters: query,
      options: Options(method: 'GET'),
    );
    return result.data!;
  }

  // ===== Akun =====
  @override
  Future<Map<String, dynamic>> register(Map<String, dynamic> body) =>
      _objek('POST', '/auth/register', data: body);

  @override
  Future<Map<String, dynamic>> login(Map<String, dynamic> body) =>
      _objek('POST', '/auth/login', data: body);

  @override
  Future<Map<String, dynamic>> ambilPengguna(int id) =>
      _objek('GET', '/auth/pengguna/$id');

  @override
  Future<Map<String, dynamic>> ubahPengguna(
    int id,
    Map<String, dynamic> body,
  ) => _objek('PUT', '/auth/pengguna/$id', data: body);

  // ===== Master & statistik =====
  @override
  Future<List<dynamic>> daftarLayanan() => _daftar('/layanan');

  @override
  Future<Map<String, dynamic>> buatLayanan(Map<String, dynamic> body) =>
      _objek('POST', '/layanan', data: body);

  @override
  Future<Map<String, dynamic>> ubahLayanan(
    int id,
    Map<String, dynamic> body,
  ) => _objek('PUT', '/layanan/$id', data: body);

  @override
  Future<Map<String, dynamic>> hapusLayanan(int id) =>
      _objek('DELETE', '/layanan/$id');

  @override
  Future<Map<String, dynamic>> statistik() => _objek('GET', '/statistik');

  // ===== Pasien & pendaftaran =====
  @override
  Future<List<dynamic>> daftarPasien({String? status}) =>
      _daftar('/pasien', query: {'status': status});

  @override
  Future<Map<String, dynamic>> detailPasien(String id) =>
      _objek('GET', '/pasien/$id');

  @override
  Future<Map<String, dynamic>> ambilAsesmen(String id) =>
      _objek('GET', '/pasien/$id/asesmen');

  @override
  Future<Map<String, dynamic>> ubahPasien(
    String id,
    Map<String, dynamic> body,
  ) => _objek('PUT', '/pasien/$id', data: body);

  @override
  Future<Map<String, dynamic>> buatPendaftaran(Map<String, dynamic> body) =>
      _objek('POST', '/pendaftaran', data: body);

  @override
  Future<Map<String, dynamic>> ambilPendaftaran(String idPasien) =>
      _objek('GET', '/pendaftaran', query: {'idPasien': idPasien});

  @override
  Future<Map<String, dynamic>> ubahPendaftaran(
    String id,
    Map<String, dynamic> body,
  ) => _objek('PUT', '/pendaftaran/$id', data: body);

  // ===== Obat & stok =====
  @override
  Future<List<dynamic>> daftarObat({String? aktif}) =>
      _daftar('/obat', query: {'aktif': aktif});

  @override
  Future<Map<String, dynamic>> buatObat(Map<String, dynamic> body) =>
      _objek('POST', '/obat', data: body);

  @override
  Future<Map<String, dynamic>> ubahObat(
    int id,
    Map<String, dynamic> body,
  ) => _objek('PUT', '/obat/$id', data: body);

  @override
  Future<Map<String, dynamic>> ubahStatusAktifObat(
    int id,
    Map<String, dynamic> body,
  ) => _objek('PUT', '/obat/$id/status-aktif', data: body);

  @override
  Future<Map<String, dynamic>> hapusObat(int id) =>
      _objek('DELETE', '/obat/$id');

  // ===== Jadwal =====
  @override
  Future<List<dynamic>> daftarJadwal() => _daftar('/jadwal');

  @override
  Future<Map<String, dynamic>> buatJadwal(Map<String, dynamic> body) =>
      _objek('POST', '/jadwal', data: body);

  @override
  Future<Map<String, dynamic>> ubahJadwal(
    int id,
    Map<String, dynamic> body,
  ) => _objek('PUT', '/jadwal/$id', data: body);

  @override
  Future<Map<String, dynamic>> hapusJadwal(int id) =>
      _objek('DELETE', '/jadwal/$id');

  // ===== Resep & rekam medis =====
  @override
  Future<List<dynamic>> daftarResep({String? statusResep, String? idPasien}) =>
      _daftar(
        '/resep',
        query: {'statusResep': statusResep, 'idPasien': idPasien},
      );

  @override
  Future<Map<String, dynamic>> buatResep(Map<String, dynamic> body) =>
      _objek('POST', '/resep', data: body);

  @override
  Future<Map<String, dynamic>> ubahStatusResep(
    int id,
    Map<String, dynamic> body,
  ) => _objek('PUT', '/resep/$id/status', data: body);

  @override
  Future<Map<String, dynamic>> buatRekamMedis(Map<String, dynamic> body) =>
      _objek('POST', '/resep/rekam-medis', data: body);

  @override
  Future<List<dynamic>> daftarRekamMedis(String idPasien) =>
      _daftar('/resep/rekam-medis', query: {'idPasien': idPasien});

  @override
  Future<Map<String, dynamic>> hapusRekamMedis(int id) =>
      _objek('DELETE', '/resep/rekam-medis/$id');
}
