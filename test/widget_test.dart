import 'package:flutter_test/flutter_test.dart';
import 'package:bahmad_mushaf/main.dart';

void main() {
  testWidgets('تطبيق مصحف وأذان بحمد يعمل', (WidgetTester tester) async {
    await tester.pumpWidget(const BahmadApp());

    expect(find.text('الأذان'), findsOneWidget);
    expect(find.text('المصحف'), findsOneWidget);
    expect(find.text('الأذكار'), findsOneWidget);
  });
}
