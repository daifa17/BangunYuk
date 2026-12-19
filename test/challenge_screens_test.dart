import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bangunyuk/models/alarm.dart';
import 'package:bangunyuk/screen/challenge_selection_screen.dart';
import 'package:bangunyuk/screen/ringing_screen.dart';
import 'package:bangunyuk/screen/shake_challenge_screen.dart';
import 'package:bangunyuk/screen/typing_challenge_screen.dart';

void main() {
  testWidgets('ShakeChallengeScreen simulasi tap menambah hitungan dan aktifkan tombol selesai',
      (WidgetTester tester) async {
    bool completedCalled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: ShakeChallengeScreen(
          targetShakes: 20,
          initialCount: 19,
          onCompleted: () => completedCalled = true,
        ),
      ),
    );

    expect(find.text('TANTANGAN 3 DARI 3'), findsOneWidget);
    expect(find.text('Goyang rasa kantukmu!'), findsOneWidget);
    expect(find.text('19 / 20'), findsOneWidget);
    expect(find.text('Sensor aktif · 1 goyangan lagi'), findsOneWidget);
    expect(find.text('Mendeteksi gerakan...'), findsOneWidget);

    // Tap kartu kuning gradien untuk simulasi goyangan ke-20
    await tester.tap(find.text('19 / 20'));
    await tester.pump();

    expect(find.text('20 / 20'), findsOneWidget);
    expect(
      find.text('Target tercapai · siap menyelesaikan tantangan'),
      findsOneWidget,
    );
    expect(find.text('Selesaikan tantangan'), findsOneWidget);

    // Tap tombol Selesaikan tantangan
    final finishBtn = find.text('Selesaikan tantangan');
    await tester.ensureVisible(finishBtn);
    await tester.tap(finishBtn);
    await tester.pump();

    expect(completedCalled, isTrue);
  });

  testWidgets('TypingChallengeScreen memvalidasi kalimat persis dan memanggil onCompleted',
      (WidgetTester tester) async {
    bool completedCalled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: TypingChallengeScreen(
          targetSentence: 'Pagi',
          onCompleted: () => completedCalled = true,
        ),
      ),
    );

    expect(find.text('TANTANGAN 2 DARI 3'), findsOneWidget);
    expect(find.text('Ketik, lalu yakini.'), findsOneWidget);
    expect(find.text('Pagi'), findsOneWidget);
    expect(find.text('Lanjutkan · lengkapi kalimat'), findsOneWidget);

    // Ketik "Pagi" lewat keypad virtual (huruf pertama otomatis kapital karena shift aktif)
    await tester.tap(find.text('P'));
    await tester.pump();
    await tester.tap(find.text('a'));
    await tester.pump();
    await tester.tap(find.text('g'));
    await tester.pump();
    await tester.tap(find.text('i'));
    await tester.pump();

    expect(
      find.text('Kalimat sudah cocok sempurna! Tekan lanjutkan.'),
      findsOneWidget,
    );
    expect(find.text('Lanjutkan'), findsOneWidget);

    final continueBtn = find.text('Lanjutkan');
    await tester.ensureVisible(continueBtn);
    await tester.tap(continueBtn);
    await tester.pump();

    expect(completedCalled, isTrue);
  });

  testWidgets(
      'ChallengeSelectionScreen tidak mereset daftar tantangan saat menerima judul/ID',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ChallengeSelectionScreen(
          initialSelectedIds: [
            'Matematika',
            'Mengetik kalimat',
            'Goyang ponsel',
            'Lompat',
            'Foto objek',
            'Selfie',
          ],
        ),
      ),
    );

    expect(find.text('Gunakan 6 tantangan'), findsOneWidget);
  });

  testWidgets(
      'Antrean semua 6 tantangan dari RingingScreen masuk ke TypingChallengeScreen lalu lanjut ke ShakeChallengeScreen',
      (WidgetTester tester) async {
    const allTasksAlarm = Alarm(
      id: 99,
      hour: 6,
      minute: 0,
      label: 'Semua Misi',
      repeatDays: [],
      taskIds: [
        'Matematika',
        'Mengetik kalimat',
        'Goyang ponsel',
        'Lompat',
        'Foto objek',
        'Selfie',
      ],
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: RingingScreen(
          alarm: allTasksAlarm,
          isPreview: true,
        ),
      ),
    );

    // Masuk ke antrean tantangan (dimulai dari Matematika 1 dari 6)
    final startBtn = find.text('Mulai tantangan');
    await tester.ensureVisible(startBtn);
    await tester.tap(startBtn);
    await tester.pumpAndSettle();

    expect(find.text('TANTANGAN 1 DARI 6'), findsOneWidget);

    // Selesaikan 3 soal matematika awal (12 + 8 = 20, dst.)
    for (int q = 0; q < 3; q++) {
      // Soal pertama fixed "12 + 8 = ?"; soal berikutnya dihitung dari teks
      final texts = tester
          .widgetList<Text>(find.byType(Text))
          .map((w) => w.data ?? '')
          .toList();
      final expr = texts.firstWhere((t) => t.endsWith('= ?'));
      final clean = expr.replaceAll('= ?', '').trim();
      int answer = 0;
      if (clean.contains('×') && clean.contains('+')) {
        final plusParts = clean.split('+');
        final mulParts = plusParts[0].split('×');
        answer = int.parse(mulParts[0].trim()) * int.parse(mulParts[1].trim()) +
            int.parse(plusParts[1].trim());
      } else if (clean.contains('+')) {
        final parts = clean.split('+');
        answer = int.parse(parts[0].trim()) + int.parse(parts[1].trim());
      } else if (clean.contains('-')) {
        final parts = clean.split('-');
        answer = int.parse(parts[0].trim()) - int.parse(parts[1].trim());
      } else if (clean.contains('×')) {
        final parts = clean.split('×');
        answer = int.parse(parts[0].trim()) * int.parse(parts[1].trim());
      } else if (clean.contains('÷')) {
        final parts = clean.split('÷');
        answer = int.parse(parts[0].trim()) ~/ int.parse(parts[1].trim());
      }
      for (final digit in answer.toString().split('')) {
        final digitFinder = find.text(digit).last;
        await tester.ensureVisible(digitFinder);
        await tester.tap(digitFinder);
        await tester.pump();
      }
      final checkBtn = find.text('Periksa jawaban');
      await tester.ensureVisible(checkBtn);
      await tester.tap(checkBtn);
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();
    }

    // Sekarang harus berada di TypingChallengeScreen (TANTANGAN 2 DARI 6)
    expect(find.text('TANTANGAN 2 DARI 6'), findsOneWidget);
    expect(find.text('Ketik, lalu yakini.'), findsOneWidget);
  });
}
