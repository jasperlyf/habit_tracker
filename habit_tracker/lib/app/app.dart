import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
// Note: not using `google_fonts` at runtime to avoid AssetManifest.json issues.
import '../features/habits/presentation/bloc/habits_bloc.dart';
import '../features/habits/presentation/bloc/habits_event.dart';
import '../features/habits/domain/repositories/habit_repository.dart';
import '../features/habits/data/repositories/habit_repository_impl.dart';
import 'router.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<HabitRepository>(
      create: (_) => HabitRepositoryImpl(),
      child: BlocProvider<HabitsBloc>(
        create: (context) => HabitsBloc(
          repository: RepositoryProvider.of<HabitRepository>(context),
        )..add(LoadHabits()),
        child: MaterialApp.router(
          title: 'Ascent',
          theme: ThemeData(
            useMaterial3: true,
            // Stoic theme: muted, minimal palette
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF2B2F36),
              primary: const Color(0xFF2B2F36),
              surface: Colors.white,
            ),
            // Make the whole app share the same dark stoic color
            scaffoldBackgroundColor: const Color(0xFF2B2F36),
            // Use Poppins as the app text theme via fontFamily so we don't rely
            // on google_fonts at startup. If you bundle Poppins in assets it
            // will be used; otherwise the platform fallback will apply.
            // Stoic typography on dark background: light text colors
            textTheme: ThemeData.dark().textTheme
                .apply(fontFamily: 'Poppins')
                .copyWith(
                  titleLarge: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                  bodyLarge: const TextStyle(fontSize: 16),
                  bodySmall: const TextStyle(
                    fontSize: 14,
                    color: Colors.white70,
                  ),
                ),
            appBarTheme: AppBarTheme(
              backgroundColor: const Color(0xFF2B2F36),
              surfaceTintColor: const Color(0xFF2B2F36),
              elevation: 0,
              centerTitle: false,
              titleTextStyle: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
                fontFamily: 'Poppins',
              ),
            ),
            // Card appearance (use cardColor + shape where CardTheme class
            // compatibility may vary across Flutter versions)
            // Card / surface appearance
            cardColor: Colors.white,
            shadowColor: Color.fromRGBO(0, 0, 0, 0.06),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2B2F36),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Poppins',
                ),
              ),
            ),
            floatingActionButtonTheme: const FloatingActionButtonThemeData(
              backgroundColor: Color(0xFF2B2F36),
            ),
            bottomNavigationBarTheme: BottomNavigationBarThemeData(
              selectedItemColor: const Color(0xFF2B2F36),
              unselectedItemColor: Colors.black54,
              elevation: 8,
              backgroundColor: Colors.white,
              type: BottomNavigationBarType.fixed,
            ),
            inputDecorationTheme: InputDecorationTheme(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          routerConfig: appRouter,
        ),
      ),
    );
  }
}
