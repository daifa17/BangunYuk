import 'package:flutter_test/flutter_test.dart';
import 'package:bangunyuk/main.dart';

void main() {
  testWidgets('BangunYukApp menampilkan navigasi utama',
      (WidgetTester tester) async {
    await tester.pumpWidget(const BangunYukApp());
    await tester.pump();

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Statistik'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
  });
}
