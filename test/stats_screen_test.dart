import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bangunyuk/screen/stats_screen.dart';

void main() {
  testWidgets('StatsScreen menampilkan ringkasan, grafik, dan kalender dinamis',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: StatsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Statistik'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    expect(find.text('Total sukses'), findsOneWidget);
    expect(find.text('0 hari'), findsNWidgets(2));
    expect(find.text('Streak kini'), findsOneWidget);
    expect(find.text('Streak terpanjang'), findsOneWidget);
    expect(find.text('--.--'), findsOneWidget);
    expect(find.text('Rata-rata bangun'), findsOneWidget);
    expect(find.text('Durasi tantangan · menit'), findsOneWidget);
    expect(find.text('Tren waktu bangun'), findsOneWidget);
    expect(find.text('Belum ada data'), findsOneWidget);
    expect(find.text('Sukses'), findsOneWidget);
  });
}
