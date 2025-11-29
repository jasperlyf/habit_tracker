import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
// Note: not using `google_fonts` at runtime to avoid AssetManifest.json issues.
import '../features/habits/presentation/bloc/habits_bloc.dart';
import '../features/habits/presentation/bloc/habits_event.dart';
import '../features/habits/domain/repositories/habit_repository.dart';
import '../features/habits/data/repositories/habit_repository_impl.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import '../core/theme/app_theme.dart';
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
          theme: AppTheme.theme,
          routerConfig: appRouter,
        ),
      ),
    );
  }
}
