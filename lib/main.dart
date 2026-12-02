import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/config.dart';
import 'core/repo.dart';
import 'ui/home.dart';
import 'ui/library.dart';
import 'ui/matches.dart';
import 'ui/more.dart';
import 'ui/setup.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Cfg.load();
  await Favs.i.load();
  final ok = await Cfg.connect();
  runApp(App(connected: ok));
}

class App extends StatefulWidget {
  final bool connected;
  const App({super.key, required this.connected});
  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late bool _ok = widget.connected;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SAH TV PRO',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF2979FF), brightness: Brightness.dark),
        scaffoldBackgroundColor: const Color(0xFF0B0F1A),
        appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFF0B0F1A), elevation: 0),
        focusColor: Colors.white24,
      ),
      home: _ok
          ? const Shell()
          : SetupPage(onDone: () => setState(() => _ok = true)),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _i = 0;
  static const _pages = <Widget>[
    HomePage(),
    ChannelsPage(),
    MatchesPage(),
    LibraryPage(),
    MorePage(),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        body: KeyedSubtree(key: ValueKey(_i), child: _pages[_i]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _i,
          onDestinationSelected: (v) => setState(() => _i = v),
          destinations: const [
            NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'الرئيسية'),
            NavigationDestination(
                icon: Icon(Icons.live_tv_outlined),
                selectedIcon: Icon(Icons.live_tv),
                label: 'القنوات'),
            NavigationDestination(
                icon: Icon(Icons.sports_soccer_outlined),
                selectedIcon: Icon(Icons.sports_soccer),
                label: 'المباريات'),
            NavigationDestination(
                icon: Icon(Icons.movie_outlined),
                selectedIcon: Icon(Icons.movie),
                label: 'المكتبة'),
            NavigationDestination(
                icon: Icon(Icons.menu), label: 'المزيد'),
          ],
        ),
      );
}
