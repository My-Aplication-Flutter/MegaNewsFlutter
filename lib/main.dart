import 'package:flutter/material.dart';
import 'menu.dart';
import 'Providers/app_settings.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  ////////////////////////////////////////////////////////////
  /// 🔥 INIT SETTINGS AVANT APP
  ////////////////////////////////////////////////////////////
  final settings = AppSettings();
  await settings.load();

  runApp(MyApp(settings: settings));
}

////////////////////////////////////////////////////////////
/// 🔥 ROOT APP
////////////////////////////////////////////////////////////
class MyApp extends StatefulWidget {
  final AppSettings settings;

  const MyApp({super.key, required this.settings});

  static _MyAppState of(BuildContext context) =>
      context.findAncestorStateOfType<_MyAppState>()!;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late AppSettings settings;

  @override
  void initState() {
    super.initState();
    settings = widget.settings;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Mega News',

          ////////////////////////////////////////////////////////////
          /// 🌙 THEME
          ////////////////////////////////////////////////////////////
          themeMode: settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,

          theme: ThemeData(
            brightness: Brightness.light,
            primarySwatch: Colors.teal,
            scaffoldBackgroundColor: Colors.grey.shade100,
          ),

          darkTheme: ThemeData(
            brightness: Brightness.dark,
            primarySwatch: Colors.teal,
          ),

          ////////////////////////////////////////////////////////////
          /// 🔠 TEXT SCALE GLOBAL
          ////////////////////////////////////////////////////////////
          builder: (context, child) {
            return MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(settings.textScale)),
              child: child!,
            );
          },

          home: const HomePage(),
        );
      },
    );
  }
}

////////////////////////////////////////////////////////////
/// 🔥 HOME PAGE
////////////////////////////////////////////////////////////
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Mega News"),
      ),
      drawer: const SideMenu(),
      body: const Center(
        child: Text(
          "Bienvenue dans Mega News 📚",
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}
