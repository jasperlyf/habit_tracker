import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
// Note: not using `google_fonts` at runtime to avoid AssetManifest.json issues.
import '../features/home/presentation/bloc/habits_bloc.dart';
import '../features/home/presentation/bloc/habits_event.dart';
import '../features/home/domain/repositories/habit_repository.dart';
import '../features/home/data/repositories/habit_repository_impl.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import '../core/theme/theme_cubit.dart';
import 'router.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<HabitRepository>(
      create: (_) => HabitRepositoryImpl(),
      child: MultiBlocProvider(
        providers: [
          BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
          BlocProvider<HabitsBloc>(
            create: (context) => HabitsBloc(
              repository: RepositoryProvider.of<HabitRepository>(context),
            )..add(LoadHabits()),
          ),
          BlocProvider<AuthBloc>(
            create: (_) => AuthBloc(),
          ),
        ],
        child: BlocBuilder<ThemeCubit, ThemeData>(
          builder: (context, theme) {
            return MaterialApp.router(
              title: 'Ascent',
              debugShowCheckedModeBanner: false,
              theme: theme,
              routerConfig: appRouter,
            );
          },
        ),
      ),
    );
  }
}
