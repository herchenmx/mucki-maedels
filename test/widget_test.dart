import 'package:flutter_test/flutter_test.dart';
import 'package:mucki_maedels/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('starts at zero and counts up', (tester) async {
    await tester.pumpWidget(const MuckiApp());
    await tester.pumpAndSettle();
    expect(find.text('Lifts logged: 0'), findsOneWidget);

    await tester.tap(find.byTooltip('Log a lift'));
    await tester.pumpAndSettle();
    expect(find.text('Lifts logged: 1'), findsOneWidget);
  });

  testWidgets('restores the saved count', (tester) async {
    SharedPreferences.setMockInitialValues({'lifts': 5});
    await tester.pumpWidget(const MuckiApp());
    await tester.pumpAndSettle();
    expect(find.text('Lifts logged: 5'), findsOneWidget);
  });
}
