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
    expect(find.text('0 hari'), findsNWidgets(3));
    expect(find.text('Hari sukses bangun'), findsOneWidget);
    expect(find.text('Streak sekarang'), findsOneWidget);
    expect(find.text('Rekor beruntun'), findsOneWidget);
    expect(find.text('--:--'), findsOneWidget);
    expect(find.text('Jam rata-rata bangun'), findsOneWidget);
    expect(find.text('Durasi matikan alarm'), findsOneWidget);
    expect(find.text('Tren jam bangun'), findsOneWidget);
    expect(find.text('Belum ada data'), findsOneWidget);
    expect(find.text('Sukses'), findsOneWidget);
  });
}
