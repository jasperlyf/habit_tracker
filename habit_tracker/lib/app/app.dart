import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
// Note: not using `google_fonts` at runtime to avoid AssetManifest.json issues.
import '../features/habits/presentation/bloc/habits_bloc.dart';
import '../features/habits/presentation/bloc/habits_event.dart';
import '../features/habits/domain/repositories/habit_repository.dart';
import '../features/habits/data/repositories/habit_repository_impl.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import 'router.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<HabitRepository>(
      create: (_) => HabitRepositoryImpl(),
      child: MultiBlocProvider(
        providers: [
          BlocProvider<HabitsBloc>(
            create: (context) => HabitsBloc(
              repository: RepositoryProvider.of<HabitRepository>(context),
            )..add(LoadHabits()),
          ),
          BlocProvider<AuthBloc>(
            create: (_) => AuthBloc(),
          ),
        ],
        child: MaterialApp.router(
          title: 'Ascent',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF49526B),
              primary: const Color(0xFF49526B),
              surface: Colors.white,
              background: const Color(0xFF2F2F3C),
            ),
            scaffoldBackgroundColor: const Color(0xFF2F2F3C),
            textTheme: ThemeData.dark().textTheme
                .apply(fontFamily: 'Poppins')
                .copyWith(
                  titleLarge: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                  bodyLarge: const TextStyle(fontSize: 16, color: Colors.white),
                  bodySmall: const TextStyle(
                    fontSize: 14,
                    color: Colors.white70,
                  ),
                ),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF2F2F3C),
              surfaceTintColor: Color(0xFF2F2F3C),
              elevation: 0,
              centerTitle: false,
              titleTextStyle: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                fontFamily: 'Poppins',
              ),
              iconTheme: IconThemeData(color: Colors.white),
            ),
            cardColor: Colors.white,
            shadowColor: Color.fromRGBO(0, 0, 0, 0.06),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF49526B),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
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
              backgroundColor: Color(0xFF49526B),
              foregroundColor: Colors.white,
            ),
            bottomNavigationBarTheme: const BottomNavigationBarThemeData(
              selectedItemColor: Colors.white,
              unselectedItemColor: Colors.white70,
              elevation: 8,
              backgroundColor: Color(0xFF49526B),
              type: BottomNavigationBarType.fixed,
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: const Color(0xFF3C4252),
              hintStyle: const TextStyle(color: Colors.white54),
              labelStyle: const TextStyle(color: Colors.white70),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFF49526B)),
              ),
            ),
          ),
          routerConfig: appRouter,
        ),
      ),
    );
  }
}
