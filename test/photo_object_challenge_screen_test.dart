import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bangunyuk/screen/photo_object_challenge_screen.dart';

void main() {
  testWidgets(
      'PhotoObjectChallengeScreen menampilkan viewfinder dan alur Ambil foto ke Selesaikan tantangan',
      (WidgetTester tester) async {
    bool completedCalled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: PhotoObjectChallengeScreen(
          onCompleted: () => completedCalled = true,
        ),
      ),
    );

    expect(find.text('TANTANGAN 1 DARI 1'), findsOneWidget);
    expect(find.text('Cari gelas di sekitarmu.'), findsOneWidget);
    expect(
      find.text(
          'Arahkan kamera belakang ke gelas. Seluruh objek harus terlihat.'),
      findsOneWidget,
    );
    expect(find.text('KAMERA BELAKANG'), findsOneWidget);
    expect(find.text('Panduan objek: gelas'), findsOneWidget);
    expect(find.text('Benda nyata, bukan foto layar'), findsOneWidget);
    expect(
      find.text('Ambil foto saat gelas berada di dalam bingkai.'),
      findsOneWidget,
    );
    expect(find.text('Foto hanya untuk verifikasi tantangan.'), findsOneWidget);
    expect(find.text('Ambil foto'), findsOneWidget);

    // Tap Ambil foto untuk simulasi bidikan lokal
    final captureBtn = find.text('Ambil foto');
    await tester.ensureVisible(captureBtn);
    await tester.tap(captureBtn);
    await tester.pump();

    expect(find.text('Terverifikasi'), findsOneWidget);
    expect(find.text('Objek terdeteksi: gelas'), findsOneWidget);
    expect(find.text('Selesaikan tantangan'), findsOneWidget);

    // Tap Selesaikan tantangan untuk memanggil onCompleted
    final finishBtn = find.text('Selesaikan tantangan');
    await tester.ensureVisible(finishBtn);
    await tester.tap(finishBtn);
    await tester.pump();

    expect(completedCalled, isTrue);
  });
}
