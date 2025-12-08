import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/database/app_database.dart';
import '../core/database/daos/local_settings_dao.dart';
import '../core/database/database_provider.dart';
import '../features/onboarding/presentation/bloc/auth_bloc.dart';

import 'app_router.dart';
import 'app_theme.dart';

/// Root widget configuring themes and routing.
class App extends StatefulWidget {
  const App({super.key});

  static _AppState of(BuildContext context) =>
      context.findAncestorStateOfType<_AppState>()!;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  ThemeMode _themeMode = ThemeMode.system;
  late final AppDatabase _db;
  late final LocalSettingsDao _settingsDao;

  @override
  void initState() {
    super.initState();
    _db = DatabaseProvider.instance;
    _settingsDao = LocalSettingsDao(_db);
    _loadInitialTheme();
  }

  Future<void> _loadInitialTheme() async {
    try {
      final settings = await _settingsDao.loadOrCreate();
      final mode = _themeModeFromString(settings.theme);
      if (!mounted) return;
      setState(() => _themeMode = mode);
    } catch (_) {
      // fall back to system theme
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AuthBloc(),
      child: MaterialApp.router(
        title: 'Ascent',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.themeFor(Brightness.light),
        darkTheme: AppTheme.themeFor(Brightness.dark),
        themeMode: _themeMode,
        routerConfig: appRouter,
      ),
    );
  }

  ThemeMode get themeMode => _themeMode;

  void updateThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    setState(() => _themeMode = mode);
  }

  ThemeMode _themeModeFromString(String value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }
}
