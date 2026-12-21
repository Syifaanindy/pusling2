import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

part 'pusling_api.g.dart';

/// PENYIMPANAN EXTERNAL: daftar endpoint REST API Pusling+ (Node.js + MySQL).
/// Padanan `data/remote/embim_api.dart` di EMBIM — Flutter tidak pernah
/// connect langsung ke MySQL, semua lewat backend ini.
///
/// File `pusling_api.g.dart` ditulis manual dengan pola yang sama seperti
/// hasil retrofit_generator (seperti embim_api.g.dart), supaya proyek bisa
/// langsung jalan tanpa build_runner. Bila interface ini diubah, boleh
/// dibuat ulang dengan:
///   dart run build_runner build --delete-conflicting-outputs
@RestApi()
abstract class PuslingApi {
  factory PuslingApi(Dio dio, {String? baseUrl}) = _PuslingApi;

  // ===== Akun (tabel pengguna) =====
  @POST('/auth/register')
  Future<Map<String, dynamic>> register(@Body() Map<String, dynamic> body);

  @POST('/auth/login')
  Future<Map<String, dynamic>> login(@Body() Map<String, dynamic> body);

  @GET('/auth/pengguna/{id}')
  Future<Map<String, dynamic>> ambilPengguna(@Path('id') int id);

  @PUT('/auth/pengguna/{id}')
  Future<Map<String, dynamic>> ubahPengguna(
    @Path('id') int id,
    @Body() Map<String, dynamic> body,
  );

  // ===== Master & statistik =====
  @GET('/layanan')
  Future<List<dynamic>> daftarLayanan();

  @POST('/layanan')
  Future<Map<String, dynamic>> buatLayanan(@Body() Map<String, dynamic> body);

  @PUT('/layanan/{id}')
  Future<Map<String, dynamic>> ubahLayanan(
    @Path('id') int id,
    @Body() Map<String, dynamic> body,
  );

  @DELETE('/layanan/{id}')
  Future<Map<String, dynamic>> hapusLayanan(@Path('id') int id);

  @GET('/statistik')
  Future<Map<String, dynamic>> statistik();

  // ===== Pasien & pendaftaran =====
  @GET('/pasien')
  Future<List<dynamic>> daftarPasien({@Query('status') String? status});

  @GET('/pasien/{id}')
  Future<Map<String, dynamic>> detailPasien(@Path('id') String id);

  @GET('/pasien/{id}/asesmen')
  Future<Map<String, dynamic>> ambilAsesmen(@Path('id') String id);

  @PUT('/pasien/{id}')
  Future<Map<String, dynamic>> ubahPasien(
    @Path('id') String id,
    @Body() Map<String, dynamic> body,
  );

  @POST('/pendaftaran')
  Future<Map<String, dynamic>> buatPendaftaran(
    @Body() Map<String, dynamic> body,
  );

  @GET('/pendaftaran')
  Future<Map<String, dynamic>> ambilPendaftaran(
    @Query('idPasien') String idPasien,
  );

  @PUT('/pendaftaran/{id}')
  Future<Map<String, dynamic>> ubahPendaftaran(
    @Path('id') String id,
    @Body() Map<String, dynamic> body,
  );

  // ===== Obat & stok =====
  @GET('/obat')
  Future<List<dynamic>> daftarObat({@Query('aktif') String? aktif});

  @POST('/obat')
  Future<Map<String, dynamic>> buatObat(@Body() Map<String, dynamic> body);

  @PUT('/obat/{id}')
  Future<Map<String, dynamic>> ubahObat(
    @Path('id') int id,
    @Body() Map<String, dynamic> body,
  );

  @PUT('/obat/{id}/status-aktif')
  Future<Map<String, dynamic>> ubahStatusAktifObat(
    @Path('id') int id,
    @Body() Map<String, dynamic> body,
  );

  @DELETE('/obat/{id}')
  Future<Map<String, dynamic>> hapusObat(@Path('id') int id);

  // ===== Jadwal =====
  @GET('/jadwal')
  Future<List<dynamic>> daftarJadwal();

  @POST('/jadwal')
  Future<Map<String, dynamic>> buatJadwal(@Body() Map<String, dynamic> body);

  @PUT('/jadwal/{id}')
  Future<Map<String, dynamic>> ubahJadwal(
    @Path('id') int id,
    @Body() Map<String, dynamic> body,
  );

  @DELETE('/jadwal/{id}')
  Future<Map<String, dynamic>> hapusJadwal(@Path('id') int id);

  // ===== Resep & rekam medis =====
  @GET('/resep')
  Future<List<dynamic>> daftarResep({
    @Query('statusResep') String? statusResep,
    @Query('idPasien') String? idPasien,
  });

  @POST('/resep')
  Future<Map<String, dynamic>> buatResep(@Body() Map<String, dynamic> body);

  @PUT('/resep/{id}/status')
  Future<Map<String, dynamic>> ubahStatusResep(
    @Path('id') int id,
    @Body() Map<String, dynamic> body,
  );

  @POST('/resep/rekam-medis')
  Future<Map<String, dynamic>> buatRekamMedis(
    @Body() Map<String, dynamic> body,
  );

  @GET('/resep/rekam-medis')
  Future<List<dynamic>> daftarRekamMedis(@Query('idPasien') String idPasien);

  @DELETE('/resep/rekam-medis/{id}')
  Future<Map<String, dynamic>> hapusRekamMedis(@Path('id') int id);
}
