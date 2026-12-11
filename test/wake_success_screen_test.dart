import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bangunyuk/screen/wake_success_screen.dart';

void main() {
  testWidgets(
      'WakeSuccessScreen menampilkan ringkasan bangun, streak, dan memanggil onBackHome',
      (WidgetTester tester) async {
    bool backHomeCalled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: WakeSuccessScreen(
          onBackHome: () => backHomeCalled = true,
        ),
      ),
    );

    expect(find.text('✓ ALARM BERHENTI'), findsOneWidget);
    expect(find.text('Kamu berhasil bangun!'), findsOneWidget);
    expect(
      find.text('Satu kemenangan kecil untuk hari yang besar.'),
      findsOneWidget,
    );
    expect(find.text('06.02'), findsOneWidget);
    expect(find.text('Waktu bangun'), findsOneWidget);
    expect(find.text('02:14'), findsOneWidget);
    expect(find.text('Durasi'), findsOneWidget);
    expect(find.text('3 / 3'), findsOneWidget);
    expect(find.text('Tantangan'), findsOneWidget);
    expect(find.text('7 hari berturut-turut!'), findsOneWidget);
    expect(
      find.text('Pertahankan ritmemu. Besok kita coba lagi.'),
      findsOneWidget,
    );
    expect(find.text('Alarm berikutnya: Selasa, 06.00'), findsOneWidget);
    expect(find.text('Kembali ke Beranda'), findsOneWidget);

    final backBtn = find.text('Kembali ke Beranda');
    await tester.ensureVisible(backBtn);
    await tester.tap(backBtn);
    await tester.pump();

    expect(backHomeCalled, isTrue);
  });
}
