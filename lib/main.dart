import 'package:material_ui/material_ui.dart';

import 'data/app_store.dart';
import 'theme.dart';
import 'ui/exercise_list_page.dart';
import 'ui/feedback_button.dart';
import 'ui/install_gate.dart';
import 'ui/update_banner.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(MuckiApp(store: await AppStore.load()));
}

class MuckiApp extends StatefulWidget {
  const MuckiApp({super.key, required this.store});

  final AppStore store;

  @override
  State<MuckiApp> createState() => _MuckiAppState();
}

class _MuckiAppState extends State<MuckiApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mucki Mädels',
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      navigatorKey: _navigatorKey,
      builder: (context, child) => UpdateLayer(
        child: FeedbackLayer(navigatorKey: _navigatorKey, child: child!),
      ),
      home: InstallGate(child: ExerciseListPage(store: widget.store)),
    );
  }
}
