import 'package:flutter_test/flutter_test.dart';
import 'package:mucki_maedels/data/app_store.dart';
import 'package:mucki_maedels/main.dart';
import 'package:mucki_maedels/platform/platform.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fake_platform.dart';

Future<FakePlatform> pump(WidgetTester tester, void Function(FakePlatform) setup) async {
  final fake = FakePlatform();
  setup(fake);
  platform = fake;
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(MuckiApp(store: await AppStore.load()));
  await tester.pumpAndSettle();
  return fake;
}

void main() {
  testWidgets('installed: straight into the app, no gate', (tester) async {
    await pump(tester, (f) => f.installed = true);
    expect(find.text('Install the app first'), findsNothing);
    expect(find.text('Your data is yours - back it up'), findsOneWidget);
  });

  testWidgets('browser tab on iPhone: install steps, with the data warning', (tester) async {
    await pump(tester, (f) {
      f.installed = false;
      f.installKind = InstallPlatform.ios;
    });
    expect(find.text('Install the app first'), findsOneWidget);
    expect(find.textContaining('Add to Home Screen'), findsWidgets);
    expect(find.textContaining('keep separate data'), findsOneWidget);
    expect(find.textContaining('Open this page in Safari.'), findsNothing); // they are in a browser already
    expect(find.textContaining('Tap the Share button'), findsOneWidget);
    expect(find.textContaining('Open this page in Safari and try again'), findsOneWidget); // only as a fallback
    expect(find.text('Install app'), findsNothing); // Safari cannot open an install prompt
    expect(find.text('Your data is yours - back it up'), findsNothing); // the app itself is not shown
  });

  testWidgets('Android: an install button when the browser offers it, steps otherwise', (tester) async {
    final fake = await pump(tester, (f) {
      f.installed = false;
      f.installKind = InstallPlatform.android;
      f.canPrompt = true;
    });
    await tester.tap(find.text('Install app'));
    await tester.pumpAndSettle();
    expect(fake.prompts, 1);
    expect(find.textContaining('Installed! Now open'), findsOneWidget);
  });

  testWidgets('Android without an install prompt: the menu steps', (tester) async {
    await pump(tester, (f) {
      f.installed = false;
      f.installKind = InstallPlatform.android;
    });
    expect(find.text('Install app'), findsNothing);
    expect(find.textContaining('Tap "Install app" or'), findsOneWidget);
  });

  testWidgets('soft gate: "Continue in the browser anyway" always gets into the app', (tester) async {
    await pump(tester, (f) => f.installed = false);
    await tester.tap(find.text('Continue in the browser anyway'));
    await tester.pumpAndSettle();
    expect(find.text('Install the app first'), findsNothing);
    expect(find.text('Your data is yours - back it up'), findsOneWidget);
  });
}
