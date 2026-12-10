import 'package:material_ui/material_ui.dart';

import 'core/engine.dart';
import 'infrastructure/local_data.dart';
import 'ui/game_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const JinyongWorldApp());
}

class JinyongWorldApp extends StatefulWidget {
  const JinyongWorldApp({super.key});

  @override
  State<JinyongWorldApp> createState() => _JinyongWorldAppState();
}

class _JinyongWorldAppState extends State<JinyongWorldApp> {
  late final Future<WorldContent> _content = loadBundledContent();

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xffbb9a60),
      brightness: Brightness.dark,
      surface: const Color(0xff122b2a),
    );
    return MaterialApp(
      title: '金庸群侠世界',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'JianghuSans',
        colorScheme: scheme,
        scaffoldBackgroundColor: const Color(0xff0b2020),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xff0b2020)),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          ),
        ),
      ),
      home: FutureBuilder<WorldContent>(
        future: _content,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('内容包加载失败：${snapshot.error}'),
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          return GameScreen(
            content: snapshot.requireData,
            readSave: readLocalSave,
            writeSave: writeLocalSave,
          );
        },
      ),
    );
  }
}
