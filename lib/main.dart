import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const MuckiApp());

class MuckiApp extends StatelessWidget {
  const MuckiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mucki Mädels',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.pink),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

/// Placeholder screen: a counter saved on the device, to prove local storage works.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _key = 'lifts';
  int _lifts = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _lifts = prefs.getInt(_key) ?? 0);
  }

  Future<void> _add() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _lifts++);
    await prefs.setInt(_key, _lifts);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mucki Mädels 💪')),
      body: Center(
        child: Text('Lifts logged: $_lifts',
            style: Theme.of(context).textTheme.headlineMedium),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _add,
        tooltip: 'Log a lift',
        child: const Icon(Icons.add),
      ),
    );
  }
}
