import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_kasrt/main.dart';

void main() {
  testWidgets('KasRtApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const KasRtApp());
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();
    expect(find.byType(KasRtApp), findsOneWidget);
  });
}
