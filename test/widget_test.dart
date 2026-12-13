import 'package:flutter_test/flutter_test.dart';

import 'package:buna_3004/main.dart';

void main() {
  testWidgets('Menampilkan identitas awal aplikasi Buna', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const BunaApp());

    expect(find.text('Buna'), findsOneWidget);
    expect(find.text('"Find Your Perfect Sip"'), findsOneWidget);
  });
}
