import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bangunyuk/models/alarm.dart';
import 'package:bangunyuk/screen/ringing_screen.dart';

void main() {
  testWidgets('RingingScreen menampilkan layout 06 Alarm berbunyi dengan lengkap',
      (WidgetTester tester) async {
    const sampleAlarm = Alarm(
      id: 1,
      hour: 6,
      minute: 0,
      label: 'Bangun Pagi',
      repeatDays: [1, 2, 3, 4, 5],
      taskIds: ['math', 'typing', 'shake'],
      isActive: true,
      snoozeEnabled: true,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: RingingScreen(alarm: sampleAlarm),
      ),
    );

    expect(find.text('BangunYuk'), findsOneWidget);
    expect(find.text('ALARM AKTIF'), findsOneWidget);
    expect(find.text('06.00'), findsOneWidget);
    expect(find.text('Waktunya jadi versi pagimu.'), findsOneWidget);
    expect(find.text('3 soal matematika'), findsOneWidget);
    expect(find.text('Ketik kalimat positif'), findsOneWidget);
    expect(find.text('Goyang ponsel 20×'), findsOneWidget);
    expect(find.text('Alarm belum bisa dimatikan.'), findsOneWidget);
    expect(find.text('Mulai tantangan'), findsOneWidget);
    expect(
      find.text('Snooze 5 menit · 3 kesempatan tersisa'),
      findsOneWidget,
    );

    // Uji interaksi snooze mengurangi sisa kesempatan
    await tester.tap(find.text('Snooze 5 menit · 3 kesempatan tersisa'));
    await tester.pump();

    expect(
      find.text('Snooze 5 menit · 2 kesempatan tersisa'),
      findsOneWidget,
    );
  });
}
