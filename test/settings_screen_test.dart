import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bangunyuk/screen/profile_screen.dart';
import 'package:bangunyuk/screen/settings_screen.dart';

void main() {
  testWidgets('SettingsScreen menampilkan seluruh komponen Pengaturan',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SettingsScreen(),
      ),
    );

    expect(find.text('Pengaturan'), findsOneWidget);
    expect(find.text('Pagi yang nyaman, sesuai caramu.'), findsOneWidget);
    expect(find.text('ALARM & SUARA'), findsOneWidget);
    expect(find.text('Nada alarm'), findsOneWidget);
    expect(find.text('Pagi ceria'), findsOneWidget);
    expect(find.text('Volume alarm'), findsOneWidget);
    expect(find.text('80%'), findsOneWidget);
    expect(find.text('Durasi snooze'), findsOneWidget);
    expect(find.text('5 menit · maksimal 3 kali'), findsOneWidget);
    expect(find.text('IZIN & PENGINGAT'), findsOneWidget);
    expect(find.text('Pengingat malam'), findsOneWidget);
    expect(find.text('Siap-siap tidur pukul 22.00 (ketuk untuk ubah)'),
        findsOneWidget);
    expect(find.text('Izin kamera'), findsOneWidget);
    expect(find.text('Diizinkan · depan & belakang'), findsOneWidget);
    expect(find.text('Izin sensor gerak'), findsOneWidget);
    expect(find.text('Diizinkan'), findsOneWidget);
    expect(find.text('Agar alarm selalu siap'), findsOneWidget);
    expect(
      find.text(
          'Aktifkan izin notifikasi dan pengecualian optimasi baterai di pengaturan perangkat.'),
      findsOneWidget,
    );
    expect(find.text('BangunYuk v1.0.0'), findsOneWidget);
    expect(find.text('Simpan pengaturan'), findsOneWidget);

    // Uji tap Nada alarm & Durasi snooze
    await tester.tap(find.text('Nada alarm'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih nada alarm'), findsOneWidget);
    await tester.tap(find.text('Mentari lembut'));
    await tester.pumpAndSettle();
    expect(find.text('Mentari lembut'), findsOneWidget);

    await tester.tap(find.text('Durasi snooze'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih durasi snooze'), findsOneWidget);
  });

  testWidgets('ProfileScreen membuka SettingsScreen saat Pengaturan diketuk',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ProfileScreen(),
        ),
      ),
    );

    final settingsMenu = find.text('Pengaturan');
    await tester.ensureVisible(settingsMenu);
    await tester.tap(settingsMenu);
    await tester.pumpAndSettle();

    expect(find.text('ALARM & SUARA'), findsOneWidget);
    expect(find.text('Simpan pengaturan'), findsOneWidget);
  });
}
