import 'package:material_ui/material_ui.dart';

import 'data/app_store.dart';
import 'ui/exercise_list_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(MuckiApp(store: await AppStore.load()));
}

class MuckiApp extends StatelessWidget {
  const MuckiApp({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mucki Mädels',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.pink),
        useMaterial3: true,
      ),
      home: ExerciseListPage(store: store),
    );
  }
}
