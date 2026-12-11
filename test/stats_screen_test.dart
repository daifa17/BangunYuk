import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bangunyuk/screen/stats_screen.dart';

void main() {
  testWidgets('StatsScreen menampilkan ringkasan, grafik, dan kalender November 2026',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: StatsScreen(),
        ),
      ),
    );

    expect(find.text('Statistik'), findsOneWidget);
    expect(find.text('November 2026'), findsNWidgets(2));
    expect(find.text('24'), findsWidgets);
    expect(find.text('Total sukses'), findsOneWidget);
    expect(find.text('7 hari'), findsOneWidget);
    expect(find.text('Streak kini'), findsOneWidget);
    expect(find.text('12 hari'), findsOneWidget);
    expect(find.text('Streak terpanjang'), findsOneWidget);
    expect(find.text('06.08'), findsOneWidget);
    expect(find.text('Rata-rata bangun'), findsOneWidget);
    expect(find.text('Durasi tantangan · menit'), findsOneWidget);
    expect(find.text('10–16 Nov'), findsOneWidget);
    expect(find.text('Tren waktu bangun'), findsOneWidget);
    expect(find.text('↓ 16 mnt'), findsOneWidget);
    expect(find.text('06.24 · 4 minggu lalu'), findsOneWidget);
    expect(find.text('06.08 · minggu ini'), findsOneWidget);
    expect(find.text('Sukses'), findsOneWidget);
    expect(find.text('30'), findsOneWidget);
  });
}
