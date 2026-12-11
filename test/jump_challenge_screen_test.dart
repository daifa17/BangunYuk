import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bangunyuk/screen/jump_challenge_screen.dart';

void main() {
  testWidgets(
      'JumpChallengeScreen simulasi tap menambah hitungan dan aktifkan tombol selesai',
      (WidgetTester tester) async {
    bool completedCalled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: JumpChallengeScreen(
          targetJumps: 10,
          initialCount: 9,
          onCompleted: () => completedCalled = true,
        ),
      ),
    );

    expect(find.text('TANTANGAN 1 DARI 1'), findsOneWidget);
    expect(find.text('Lompat kecil,\nenergi besar.'), findsOneWidget);
    expect(find.text('9 / 10'), findsOneWidget);
    expect(find.text('lompatan terdeteksi'), findsOneWidget);
    expect(find.text('Sensor aktif · 1 lompatan lagi'), findsOneWidget);
    expect(find.text('Ruang aman, gerak nyaman.'), findsOneWidget);
    expect(find.text('Mendeteksi lompatan...'), findsOneWidget);

    // Tap kartu kuning gradien untuk simulasi lompatan ke-10
    await tester.tap(find.text('9 / 10'));
    await tester.pump();

    expect(find.text('10 / 10'), findsOneWidget);
    expect(
      find.text('Target tercapai · siap menyelesaikan tantangan'),
      findsOneWidget,
    );
    expect(find.text('Selesaikan tantangan'), findsOneWidget);

    final finishBtn = find.text('Selesaikan tantangan');
    await tester.ensureVisible(finishBtn);
    await tester.tap(finishBtn);
    await tester.pump();

    expect(completedCalled, isTrue);
  });
}
