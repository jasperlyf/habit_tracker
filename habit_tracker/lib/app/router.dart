import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../features/routines/presentation/bloc/routine_bloc.dart';
import 'loading_page.dart';
import 'main_page.dart';
import '../features/routines/presentation/views/create_routine_page.dart';

/// Central app router using GoRouter.
final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      name: 'loading',
      builder: (context, state) => const LoadingPage(),
    ),
    GoRoute(
      path: '/main',
      name: 'main',
      builder: (context, state) => const MainPage(),
      routes: [
        GoRoute(
          path: 'routine/create',
          name: 'routine-create',
          builder: (context, state) {
            final bloc = state.extra is RoutineBloc
                ? state.extra as RoutineBloc
                : null;
            return bloc == null
                ? const CreateRoutinePage()
                : BlocProvider.value(
                    value: bloc,
                    child: const CreateRoutinePage(),
                  );
          },
        ),
      ],
    ),
  ],
);
