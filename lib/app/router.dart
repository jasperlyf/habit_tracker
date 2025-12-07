import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:habit_tracker/app/theme.dart';
import 'package:habit_tracker/features/loading_page.dart';
import 'package:habit_tracker/features/main_page.dart';
import 'package:habit_tracker/features/onboarding/presentation/bloc/auth_bloc.dart';
import 'package:habit_tracker/features/onboarding/presentation/screens/auth_page.dart';
import 'package:habit_tracker/features/onboarding/presentation/screens/welcome_page.dart';
import 'package:habit_tracker/features/profile/presentation/screens/profile_page.dart';
import 'package:habit_tracker/features/routines/presentation/screens/routine_detail_page.dart';
import 'package:habit_tracker/features/routines/presentation/screens/activity_detail_page.dart';
import 'package:habit_tracker/features/routines/presentation/screens/create_routine_page.dart';
import 'package:habit_tracker/features/habits/presentation/screens/habit_detail_page.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/loading',
  routes: [
    GoRoute(
      path: '/loading',
      name: 'loading',
      builder: (context, state) => const LoadingPage(),
    ),
    GoRoute(
      path: '/welcome',
      name: 'welcome',
      builder: (context, state) => const WelcomePage(),
    ),
    GoRoute(
      path: '/auth',
      name: 'auth',
      builder: (context, state) {
        AuthBloc? bloc;
        try {
          bloc = BlocProvider.of<AuthBloc>(context, listen: false);
        } catch (_) {
          bloc = null;
        }
        if (bloc != null) {
          return BlocProvider.value(value: bloc, child: const AuthPage());
        }
        // Fallback for contexts without an AuthBloc ancestor.
        return BlocProvider<AuthBloc>(
          create: (_) => AuthBloc(),
          child: const AuthPage(),
        );
      },
    ),
    GoRoute(
      path: '/profile',
      name: 'profile',
      pageBuilder: (context, state) {
        return CustomTransitionPage<void>(
          key: state.pageKey,
          transitionDuration: const Duration(milliseconds: 420),
          reverseTransitionDuration: const Duration(milliseconds: 360),
          child: const ProfilePage(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curvedIn = CurvedAnimation(
              parent: animation,
              curve: Curves.easeInOutCubic,
              reverseCurve: Curves.easeInOutCubic,
            );
            final slide = Tween<Offset>(
              begin: const Offset(0.08, 0),
              end: Offset.zero,
            ).animate(curvedIn);
            final fade = Tween<double>(begin: 0, end: 1).animate(curvedIn);
            final tokens = AppTheme.of(context);
            final overlayColor = tokens.overlay;
            return Stack(
              fit: StackFit.expand,
              children: [
                FadeTransition(
                  opacity: CurvedAnimation(
                    parent: secondaryAnimation,
                    curve: Curves.easeOutCubic,
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: overlayColor,
                    ),
                  ),
                ),
                FadeTransition(
                  opacity: fade,
                  child: SlideTransition(
                    position: slide,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        boxShadow: tokens.cardShadow,
                      ),
                      child: child,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    ),
    GoRoute(
      path: '/main',
      name: 'main',
      builder: (context, state) => const MainPage(),
      // routes: [
      //   GoRoute(
      //     path: 'routine/create',
      //     name: 'routine-create',
      //     builder: (context, state) {
      //       RoutineBloc? bloc;
      //       String? initialName;
      //       final extra = state.extra;
      //       if (extra is RoutineBloc) {
      //         bloc = extra;
      //       } else if (extra is Map) {
      //         final maybeBloc = extra['bloc'];
      //         final maybeName = extra['initialName'];
      //         if (maybeBloc is RoutineBloc) bloc = maybeBloc;
      //         if (maybeName is String) initialName = maybeName;
      //       }

      //       if (bloc != null) {
      //         return BlocProvider.value(
      //           value: bloc,
      //           child: CreateRoutinePage(initialName: initialName),
      //         );
      //       }
      //       // Fallback: create a fresh bloc if none was passed (e.g. deep link)
      //       return BlocProvider(
      //         create: (_) => RoutineBloc(repository: RoutineRepositoryImpl()),
      //         child: CreateRoutinePage(initialName: initialName),
      //       );
      //     },
      //   ),
      // ],
    ),
    GoRoute(
      path: '/routine/create',
      name: 'routine-create',
      builder: (context, state) => const CreateRoutinePage(),
    ),
    GoRoute(
      path: '/routine/:id',
      name: 'routine-detail',
      builder: (context, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '');
        if (id == null) {
          return const Scaffold(
            body: Center(child: Text('Invalid routine')),
          );
        }
        return RoutineDetailPage(id: id);
      },
    ),
    GoRoute(
      path: '/routine/:routineId/item/:itemId',
      name: 'routine-activity-detail',
      builder: (context, state) {
        final routineId =
            int.tryParse(state.pathParameters['routineId'] ?? '');
        final itemId = int.tryParse(state.pathParameters['itemId'] ?? '');
        if (routineId == null || itemId == null) {
          return const Scaffold(
            body: Center(child: Text('Invalid activity')),
          );
        }
        return RoutineActivityDetailPage(
          routineId: routineId,
          itemId: itemId,
        );
      },
    ),
    GoRoute(
      path: '/habit/:id',
      name: 'habit-detail',
      builder: (context, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '');
        if (id == null) {
          return const Scaffold(
            body: Center(child: Text('Invalid habit')),
          );
        }
        return HabitDetailPage(habitId: id);
      },
    ),
  ],
);
