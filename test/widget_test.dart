// Smoke test: halaman login bisa dibangun (pengganti template counter lama
// yang sudah tidak relevan dengan aplikasi Pusling+).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:login/login.dart';

void main() {
  testWidgets('LoginPage tampil dengan field email dan kata sandi', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginPage()));
    await tester.pump();

    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(TextField), findsWidgets);
  });
}
