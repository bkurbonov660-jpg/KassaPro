import 'splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'catalog_page.dart';
import 'config.dart';
import 'extras_ui.dart';
import 'home_page.dart';
import 'mine_page.dart';
import 'profile_page.dart';
import 'store.dart';
import 'ui_common.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: C.s1,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  store.seedInstant();
  runApp(const DoramaApp());
  store.init();
}

class DoramaApp extends StatelessWidget {
  const DoramaApp({super.key});
  @override
  Widget build(BuildContext context) {
    final base = ThemeData.dark(useMaterial3: true);
    return MaterialApp(
      title: Cfg.appName,
      debugShowCheckedModeBanner: false,
      theme: base.copyWith(
        scaffoldBackgroundColor: C.bg,
        cardColor: C.s1,
        dividerColor: C.line,
        textTheme: base.textTheme.apply(bodyColor: C.tx, displayColor: C.tx),
        colorScheme: const ColorScheme.dark(
          primary: C.pk,
          onPrimary: C.onPk,
          secondary: C.jd,
          secondaryContainer: Color(0x28E2B45A),
          onSecondaryContainer: C.pk,
          surface: C.s1,
          onSurface: C.tx,
          onSurfaceVariant: C.tx2,
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: C.s2,
          contentTextStyle: const TextStyle(color: C.tx, fontWeight: FontWeight.w600),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: C.line),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: C.s1,
          surfaceTintColor: Colors.transparent,
          indicatorColor: const Color(0x24E2B45A),
          height: 66,
          iconTheme: WidgetStateProperty.resolveWith((states) {
            final sel = states.contains(WidgetState.selected);
            return IconThemeData(color: sel ? C.pk : C.tx2, size: 22);
          }),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final sel = states.contains(WidgetState.selected);
            return TextStyle(
              color: sel ? C.pk : C.tx2,
              fontSize: 11,
              fontWeight: sel ? FontWeight.w800 : FontWeight.w600,
              letterSpacing: 0.1,
            );
          }),
        ),
      ),
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        final s = mq.textScaler.scale(1.0).clamp(0.9, 1.1).toDouble();
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(s)),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const PulseSplashOverlay(child: Shell()),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int tab = 0;
  final Set<int> _visited = <int>{0};
  bool _popupShownThisSession = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    store.addListener(_onStoreChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkUpdatePopup());
  }

  void _onStoreChanged() {
    if (!_popupShownThisSession && store.updatePopupVisible) {
      _checkUpdatePopup();
    }
  }

  void _checkUpdatePopup() {
    if (_popupShownThisSession || !mounted) return;
    if (store.updatePopupVisible) {
      _popupShownThisSession = true;
      Future<void>.delayed(const Duration(milliseconds: 450), () {
        if (!mounted) return;
        showAppUpdateDialog(context, markDismissed: true);
      });
    }
  }

  @override
  void dispose() {
    store.removeListener(_onStoreChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      store.flush(all: state != AppLifecycleState.inactive);
    }
    if (state == AppLifecycleState.resumed) {
      final lu = store.lastUpdate;
      if (lu == null || DateTime.now().difference(lu).inMinutes >= 5) store.refresh();
    }
  }

  Widget _buildTab(int index) {
    if (!_visited.contains(index)) return const SizedBox.shrink();
    switch (index) {
      case 0:
        return const HomePage();
      case 1:
        return const CatalogPage(initialMode: 0);
      case 2:
        return const CatalogPage(initialMode: 1);
      case 3:
        return const MinePage();
      case 4:
        return const ProfilePage();
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      resizeToAvoidBottomInset: false,
      body: IndexedStack(
        index: tab,
        children: [
          _buildTab(0),
          _buildTab(1),
          _buildTab(2),
          _buildTab(3),
          _buildTab(4),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: C.line, width: 0.8)),
        ),
        child: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() {
            tab = i;
            _visited.add(i);
          }),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.live_tv_outlined), selectedIcon: Icon(Icons.live_tv_rounded), label: 'Эфир'),
            NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view_rounded), label: 'Каталог'),
            NavigationDestination(icon: Icon(Icons.people_outline_rounded), selectedIcon: Icon(Icons.people_rounded), label: 'Актёры'),
            NavigationDestination(icon: Icon(Icons.bookmark_border_rounded), selectedIcon: Icon(Icons.bookmark_rounded), label: 'Мои'),
            NavigationDestination(icon: Icon(Icons.person_outline_rounded), selectedIcon: Icon(Icons.person_rounded), label: 'Профиль'),
          ],
        ),
      ),
    );
  }
}
