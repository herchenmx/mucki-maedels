import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mucki_maedels/data/app_store.dart';
import 'package:mucki_maedels/main.dart';
import 'package:mucki_maedels/platform/platform.dart';
import 'package:mucki_maedels/ui/update_banner.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fake_platform.dart';

void main() {
  testWidgets('a waiting version shows a bar; the app keeps its state; Update applies it', (tester) async {
    final fake = FakePlatform();
    platform = fake;
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(MuckiApp(store: await AppStore.load()));
    await tester.pumpAndSettle();
    expect(find.byKey(updateBannerKey), findsNothing);

    await tester.enterText(find.byType(TextField).first, 'squat');
    fake.updateReady!();
    await tester.pumpAndSettle();
    expect(find.byKey(updateBannerKey), findsOneWidget);
    expect(find.text('squat'), findsOneWidget);

    await tester.tap(find.text('Update'));
    expect(fake.updatesApplied, 1);
  });
}
