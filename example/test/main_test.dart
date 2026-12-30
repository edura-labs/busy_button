import 'package:busy_button_example/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('sending fails once and then works', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(find.text('No connection. Nothing was sent.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Sent to Ada Obi'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 2));
  });

  testWidgets('every kind of button works', (tester) async {
    await tester.pumpWidget(const ExampleApp(home: KindsPage()));
    for (final label in ['Create account', 'Add to basket', 'Export statement', 'Delete card']) {
      await tester.tap(find.text(label));
    }
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Exporting…'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Exporting…'), findsNothing);
  });
}
