import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:device_preview/device_preview.dart';
import 'config/app_config.dart';
import 'login.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // READ penyimpanan internal: memuat sesi dari SQLite sebelum aplikasi
  // tampil (pola sama seperti embim_apps), supaya pengguna tetap masuk
  // saat aplikasi dibuka lagi.
  await AuthService.instance.muatSesi();

  runApp(
    DevicePreview(
      enabled: !kReleaseMode,
      builder: (context) => const PuslingPlusApp(),
    ),
  );
}

class PuslingPlusApp extends StatelessWidget {
  const PuslingPlusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Pusling+',
      locale: DevicePreview.locale(context),
      builder: (context, child) {
        return DevicePreview.appBuilder(
          context,
          Builder(
            builder: (context) {
              final mediaQuery = MediaQuery.of(context);
              final width = mediaQuery.size.width;

              final scale = width >= 900
                  ? 1.30
                  : width >= 600
                      ? 1.20
                      : 1.0;

              return MediaQuery(
                data: mediaQuery.copyWith(
                  textScaler: TextScaler.linear(scale),
                ),
                child: child ?? const SizedBox.shrink(),
              );
            },
          ),
        );
      },
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppConfig.backgroundColor,
        textTheme: GoogleFonts.interTextTheme(),
        colorScheme: ColorScheme.fromSeed(seedColor: AppConfig.primaryColor),
      ),
      home: const LoginPage(),
    );
  }
}