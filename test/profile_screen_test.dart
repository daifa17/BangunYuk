import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bangunyuk/screen/profile_screen.dart';

void main() {
  testWidgets(
      'ProfileScreen menampilkan kartu profil, metrik, menu backup offline, dan semua menu bisa diklik',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ProfileScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('Sobat Pagi'), findsOneWidget);
    expect(find.text('Penyimpanan lokal · Offline'), findsOneWidget);
    expect(find.text('0 hari'), findsOneWidget);
    expect(find.text('0 kali'), findsOneWidget);
    expect(find.text('Reset data lokal'), findsNothing);

    // Uji tap Edit profil -> dialog muncul
    await tester.tap(find.text('Edit profil'));
    await tester.pumpAndSettle();
    expect(find.text('Edit nama sapaan'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    // Uji tap Privasi & cadangan data -> sheet muncul
    await tester.ensureVisible(find.text('Privasi & cadangan data'));
    await tester.tap(find.text('Privasi & cadangan data'));
    await tester.pumpAndSettle();
    expect(find.text('Cadangan & Data Lokal'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // Uji tap Bantuan -> dialog muncul
    await tester.ensureVisible(find.text('Bantuan'));
    await tester.tap(find.text('Bantuan'));
    await tester.pumpAndSettle();
    expect(find.text('Panduan BangunYuk'), findsOneWidget);
  });
}
