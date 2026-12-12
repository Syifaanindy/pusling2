import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:device_preview/device_preview.dart';
import 'login.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    DevicePreview(
      enabled: true,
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
        scaffoldBackgroundColor: Colors.white,
        textTheme: GoogleFonts.interTextTheme(),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1689D3),
        ),
      ),
      home: const LoginPage(),
    );
  }
}
