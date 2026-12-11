import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bangunyuk/screen/snooze_screen.dart';

void main() {
  testWidgets(
      'SnoozeScreen menampilkan countdown, status pil snooze, dan memanggil onWakeNow',
      (WidgetTester tester) async {
    bool wakeNowCalled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: SnoozeScreen(
          autoStartTimer: false,
          onWakeNow: () => wakeNowCalled = true,
        ),
      ),
    );

    expect(find.text('Snooze aktif'), findsOneWidget);
    expect(find.text('TARIK NAPAS SEBENTAR'), findsOneWidget);
    expect(find.text('04:59'), findsOneWidget);
    expect(find.text('Alarm kembali pukul 06.15'), findsOneWidget);
    expect(find.text('Snooze 3 dari 3 terpakai'), findsOneWidget);
    expect(find.text('Ini snooze terakhir, ya.'), findsOneWidget);
    expect(
      find.text(
          'Setelah waktu habis, selesaikan tantangan agar alarm berhenti.'),
      findsOneWidget,
    );
    expect(find.text('✓ Snooze 1'), findsOneWidget);
    expect(find.text('✓ Snooze 2'), findsOneWidget);
    expect(find.text('3 · Aktif'), findsOneWidget);
    expect(find.text('Snooze lagi · batas tercapai'), findsOneWidget);
    expect(
      find.text('Tantangan tidak dilewati saat snooze.'),
      findsOneWidget,
    );
    expect(find.text('Bangun sekarang'), findsOneWidget);

    final wakeBtn = find.text('Bangun sekarang');
    await tester.ensureVisible(wakeBtn);
    await tester.tap(wakeBtn);
    await tester.pump();

    expect(wakeNowCalled, isTrue);
  });
}
