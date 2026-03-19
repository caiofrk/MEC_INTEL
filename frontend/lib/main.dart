// main.dart — MEC_INTEL Application Entry Point

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'app/app_theme.dart';
import 'features/library/library_screen.dart';
import 'features/query/query_screen.dart';
import 'features/settings/settings_screen.dart';
import 'providers/providers.dart';
import 'services/api_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Force landscape-aware, dark status bar
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  final api = ApiService();
  final settings = SettingsProvider(api: api);
  await settings.load(); // Load saved backend URL

  runApp(MecIntelApp(api: api, settings: settings));
}

class MecIntelApp extends StatelessWidget {
  final ApiService api;
  final SettingsProvider settings;

  const MecIntelApp({super.key, required this.api, required this.settings});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider(create: (_) => LibraryProvider(api: api)),
        ChangeNotifierProxyProvider<LibraryProvider, IngestProvider>(
          create: (ctx) =>
              IngestProvider(api: api, library: ctx.read<LibraryProvider>()),
          update: (ctx, lib, prev) =>
              prev ?? IngestProvider(api: api, library: lib),
        ),
        ChangeNotifierProvider(create: (_) => QueryProvider(api: api)),
      ],
      child: MaterialApp(
        title: "Mechanic's Librarian",
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        home: const _Shell(),
      ),
    );
  }
}

// ─── Bottom-Nav Shell ─────────────────────────────────────────────────────────

class _Shell extends StatefulWidget {
  const _Shell();

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  int _idx = 0;

  static const _destinations = [
    NavigationDestination(
      icon: Icon(Icons.library_books_outlined),
      selectedIcon: Icon(Icons.library_books_rounded),
      label: 'Library',
    ),
    NavigationDestination(
      icon: Icon(Icons.search_outlined),
      selectedIcon: Icon(Icons.search_rounded),
      label: 'Ask',
    ),
    NavigationDestination(
      icon: Icon(Icons.settings_outlined),
      selectedIcon: Icon(Icons.settings_rounded),
      label: 'Settings',
    ),
  ];

  static const _screens = [LibraryScreen(), QueryScreen(), SettingsScreen()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _idx, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _idx,
        onDestinationSelected: (i) => setState(() => _idx = i),
        destinations: _destinations,
        backgroundColor: AppTheme.surfaceVariant,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppTheme.primaryDim,
        height: 64,
        animationDuration: const Duration(milliseconds: 300),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
    );
  }
}
