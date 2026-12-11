import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bangunyuk/screen/selfie_challenge_screen.dart';

void main() {
  testWidgets(
      'SelfieChallengeScreen menampilkan viewfinder kamera depan dan alur Ambil selfie ke Selesaikan tantangan',
      (WidgetTester tester) async {
    bool completedCalled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: SelfieChallengeScreen(
          onCompleted: () => completedCalled = true,
        ),
      ),
    );

    expect(find.text('TANTANGAN 1 DARI 1'), findsOneWidget);
    expect(find.text('Senyum dulu, yuk!'), findsOneWidget);
    expect(
      find.text(
          'Posisikan wajah di dalam oval. Pastikan ruangan cukup terang.'),
      findsOneWidget,
    );
    expect(find.text('KAMERA DEPAN'), findsOneWidget);
    expect(find.text('Panduan posisi wajah'), findsOneWidget);
    expect(find.text('Lepas penutup wajah'), findsOneWidget);
    expect(find.text('Lihat kamera, lalu ketuk Ambil selfie.'), findsOneWidget);
    expect(find.text('Foto hanya untuk verifikasi tantangan.'), findsOneWidget);
    expect(find.text('Ambil selfie'), findsOneWidget);

    // Tap Ambil selfie untuk simulasi bidikan lokal
    final captureBtn = find.text('Ambil selfie');
    await tester.ensureVisible(captureBtn);
    await tester.tap(captureBtn);
    await tester.pump();

    expect(find.text('Terverifikasi'), findsOneWidget);
    expect(
      find.text('Wajah terdeteksi · senyum terverifikasi'),
      findsOneWidget,
    );
    expect(find.text('Selesaikan tantangan'), findsOneWidget);

    // Tap Selesaikan tantangan untuk memanggil onCompleted
    final finishBtn = find.text('Selesaikan tantangan');
    await tester.ensureVisible(finishBtn);
    await tester.tap(finishBtn);
    await tester.pump();

    expect(completedCalled, isTrue);
  });
}
