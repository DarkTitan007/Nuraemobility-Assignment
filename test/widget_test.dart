import 'package:flutter_test/flutter_test.dart';
import 'package:nuraemobility_assignment/main.dart';

void main() {
  testWidgets('App smoke test — home page renders',
      (WidgetTester tester) async {
    await tester.pumpWidget(const App());
    expect(find.text('WS Echo Client'), findsOneWidget);
  });
}
