import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:habit_tracker/features/loading_page.dart';
import 'package:habit_tracker/features/main_page.dart';
import 'package:habit_tracker/features/onboarding/presentation/bloc/auth_bloc.dart';
import 'package:habit_tracker/features/onboarding/presentation/screens/auth_page.dart';
import 'package:habit_tracker/features/onboarding/presentation/screens/reflection_page.dart';
import 'package:habit_tracker/features/onboarding/presentation/screens/setup_page.dart';
import 'package:habit_tracker/features/onboarding/presentation/screens/traits_page.dart';
import 'package:habit_tracker/features/onboarding/presentation/screens/welcome_page.dart';
import 'package:habit_tracker/features/profile/presentation/screens/profile_page.dart';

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
      path: '/onboarding/traits',
      name: 'traits',
      builder: (context, state) {
        bool returnToProfile = false;
        List<String> initial = const [];
        final extra = state.extra;
        if (extra is Map) {
          final rtp = extra['returnToProfile'];
          final init = extra['initialSelected'];
          if (rtp is bool) returnToProfile = rtp;
          if (init is List<String>) initial = init;
        }
        return TraitsPage(
          returnToProfile: returnToProfile,
          initialSelected: initial,
        );
      },
    ),
    GoRoute(
      path: '/onboarding/reflection',
      name: 'reflection',
      builder: (context, state) {
        final extra = state.extra;
        List<String> traits = const [];
        bool returnToProfile = false;
        if (extra is List<String>) {
          traits = extra;
        } else if (extra is Map) {
          final maybeTraits = extra['traits'];
          final rtp = extra['returnToProfile'];
          if (maybeTraits is List<String>) traits = maybeTraits;
          if (rtp is bool) returnToProfile = rtp;
        }
        return ReflectionPage(traits: traits, returnToProfile: returnToProfile);
      },
    ),
    GoRoute(
      path: '/onboarding/setup',
      name: 'setup',
      builder: (context, state) => const SetupPage(),
    ),
    GoRoute(
      path: '/profile',
      name: 'profile',
      builder: (context, state) => const ProfilePage(),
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
  ],
);
