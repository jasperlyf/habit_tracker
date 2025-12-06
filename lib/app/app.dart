import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/onboarding/presentation/bloc/auth_bloc.dart';

import 'router.dart';
import 'theme.dart';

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
}
