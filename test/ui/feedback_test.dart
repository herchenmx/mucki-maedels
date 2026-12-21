import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mucki_maedels/data/app_store.dart';
import 'package:mucki_maedels/feedback/feedback_address.dart';
import 'package:mucki_maedels/main.dart';
import 'package:mucki_maedels/ui/app_sheet.dart';
import 'package:mucki_maedels/ui/feedback_button.dart';
import 'package:mucki_maedels/platform/platform.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fake_platform.dart';

Future<FakePlatform> pump(WidgetTester tester) async {
  final fake = FakePlatform();
  platform = fake;
  openSheets.value = 0;
  SharedPreferences.setMockInitialValues({
    'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":80,"baseKg":20}}',
    'plates_available_v1': ['5.0', '10.0'],
  });
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MuckiApp(store: await AppStore.load()));
  await tester.pumpAndSettle();
  return fake;
}

void main() {
  testWidgets('a speech bubble floats top right on every screen', (tester) async {
    await pump(tester);
    Finder bubble() => find.byKey(feedbackBubbleKey);
    expect(bubble(), findsOneWidget);
    final screen = tester.view.physicalSize.width;
    expect(tester.getCenter(bubble()).dx, greaterThan(screen - 80));
    expect(tester.getCenter(bubble()).dy, lessThan(80));

    await tester.enterText(find.byType(TextField).first, 'squat');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Olympic barbell').first);
    await tester.pumpAndSettle();
    expect(find.text('Your max'), findsOneWidget); // on the exercise page now
    expect(bubble(), findsOneWidget);
  });

  testWidgets('the sheet needs text, then opens the mail app with it', (tester) async {
    final fake = await pump(tester);
    await tester.tap(find.byKey(feedbackBubbleKey));
    await tester.pumpAndSettle();
    expect(find.text('Send feedback'), findsWidgets);
    expect(find.byKey(feedbackBubbleKey), findsNothing); // bubble hides under the sheet

    // Nothing to send yet.
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Send with my email app')).onPressed, isNull);

    await tester.enterText(find.widgetWithText(TextField, 'Your feedback'), 'Love it & the export works!\nSecond line');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send with my email app'));
    await tester.pumpAndSettle();

    final url = Uri.parse(fake.opened.single);
    expect(url.scheme, 'mailto');
    expect(url.path, feedbackAddress());
    expect(url.queryParameters['subject'], 'Mucki Mädels feedback');
    final body = url.queryParameters['body']!;
    expect(body, startsWith('Love it & the export works!\nSecond line'));
    expect(body, contains('TestBrowser/1.0')); // the device line the sheet announces
    expect(fake.opened.single, isNot(contains('+'))); // spaces are %20, mail apps show '+' literally
  });

  testWidgets('other ways to send: Gmail in the browser, or copy the message', (tester) async {
    final fake = await pump(tester);
    await tester.tap(find.byKey(feedbackBubbleKey));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Your feedback'), 'Hello');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Gmail in browser'));
    await tester.pumpAndSettle();
    final gmail = Uri.parse(fake.opened.single);
    expect(gmail.host, 'mail.google.com');
    expect(gmail.queryParameters['to'], feedbackAddress());
    expect(gmail.queryParameters['body'], startsWith('Hello'));

    await tester.tap(find.text('Copy message'));
    await tester.pumpAndSettle();
    expect(fake.copied, contains('To: ${feedbackAddress()}'));
    expect(fake.copied, contains('Hello'));
    expect(find.text('Copied. Paste it into any email app.'), findsOneWidget);

    fake.copyWorks = false;
    await tester.tap(find.text('Copy message'));
    await tester.pumpAndSettle();
    expect(find.textContaining("didn't allow copying"), findsOneWidget);
  });

  test('the address is not written out in the code', () {
    final a = feedbackAddress();
    expect(a, matches(RegExp(r'^[a-z]+@proton\.me$')));
  });
}
