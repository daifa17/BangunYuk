import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bangunyuk/screen/profile_screen.dart';

void main() {
  testWidgets('ProfileScreen menampilkan kartu profil, metrik, menu, banner, dan aksi keluar',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ProfileScreen(),
        ),
      ),
    );

    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('Naya Putri'), findsOneWidget);
    expect(find.text('naya.putri@email.com'), findsOneWidget);
    expect(find.text('7 hari'), findsOneWidget);
    expect(find.text('Streak saat ini'), findsOneWidget);
    expect(find.text('24 kali'), findsOneWidget);
    expect(find.text('Berhasil bangun'), findsOneWidget);
    expect(find.text('Edit profil'), findsOneWidget);
    expect(find.text('Nama, email, dan avatar'), findsOneWidget);
    expect(find.text('Pengaturan'), findsOneWidget);
    expect(find.text('Alarm, notifikasi, dan izin'), findsOneWidget);
    expect(find.text('Privasi & keamanan'), findsOneWidget);
    expect(find.text('Kelola data tantangan'), findsOneWidget);
    expect(find.text('Bantuan'), findsOneWidget);
    expect(find.text('Panduan & pertanyaan umum'), findsOneWidget);
    expect(find.text('Bukan sekadar bangun pagi.'), findsOneWidget);
    expect(find.text('Bangun kebiasaan yang lebih baik.'), findsOneWidget);
    expect(find.text('Keluar akun'), findsOneWidget);
  });
}
