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
import '../core/notifications/notification_service.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  @override
  void initState() {
    super.initState();
    _initNotifications();
  }

  Future<void> _initNotifications() async {
    await NotificationService.instance.init();
    await NotificationService.instance.requestPermissions();
  }

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<HabitRepository>(
      create: (_) => HabitRepositoryImpl(),
      child: MultiBlocProvider(
        providers: [
          BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
          BlocProvider<HabitsBloc>(
            create: (context) {
              final bloc = HabitsBloc(
                repository: RepositoryProvider.of<HabitRepository>(context),
              )..add(LoadHabits());
              NotificationService.instance.onCheckIn =
                  (habitId) => bloc.add(MarkComplete(habitId));
              NotificationService.instance.onSkip = (_) {};
              return bloc;
            },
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
