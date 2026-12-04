import 'package:flutter_test/flutter_test.dart';
import 'package:selangkah/main.dart';

void main() {
  testWidgets('SelangkahApp renders', (WidgetTester tester) async {
    await tester.pumpWidget(const SelangkahApp());
    expect(find.byType(SelangkahApp), findsOneWidget);
  });
}
