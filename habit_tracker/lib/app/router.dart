import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import '../features/routines/presentation/bloc/routine_bloc.dart';
import '../features/routines/data/repositories/routine_repository_impl.dart';
import 'loading_page.dart';
import 'main_page.dart';
import '../features/auth/presentation/views/auth_page.dart';
import '../features/onboarding/presentation/views/welcome_page.dart';
import '../features/onboarding/presentation/views/traits_page.dart';
import '../features/onboarding/presentation/views/reflection_page.dart';
import '../features/onboarding/presentation/views/identity_page.dart';
import '../features/onboarding/presentation/views/routine_setup_page.dart';
import '../features/profile/presentation/views/profile_page.dart';
import '../features/routines/presentation/views/create_routine_page.dart';

/// Central app router using GoRouter.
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
      path: '/profile',
      name: 'profile',
      builder: (context, state) => const ProfilePage(),
    ),
    GoRoute(
      path: '/onboarding/identity',
      name: 'identity',
      builder: (context, state) {
        final extra = state.extra;
        List<String> traits = const [];
        String reflection = '';
        bool returnToProfile = false;
        if (extra is Map) {
          final maybeTraits = extra['traits'];
          final maybeReflection = extra['reflection'];
          final rtp = extra['returnToProfile'];
          if (maybeTraits is List<String>) traits = maybeTraits;
          if (maybeReflection is String) reflection = maybeReflection;
          if (rtp is bool) returnToProfile = rtp;
        }
        return IdentityPage(
          traits: traits,
          reflection: reflection,
          returnToProfile: returnToProfile,
        );
      },
    ),
    GoRoute(
      path: '/onboarding/routine-setup',
      name: 'routine-setup',
      builder: (context, state) => const RoutineSetupPage(),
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
            RoutineBloc? bloc;
            String? initialName;
            final extra = state.extra;
            if (extra is RoutineBloc) {
              bloc = extra;
            } else if (extra is Map) {
              final maybeBloc = extra['bloc'];
              final maybeName = extra['initialName'];
              if (maybeBloc is RoutineBloc) bloc = maybeBloc;
              if (maybeName is String) initialName = maybeName;
            }

            if (bloc != null) {
              return BlocProvider.value(
                value: bloc,
                child: CreateRoutinePage(initialName: initialName),
              );
            }
            // Fallback: create a fresh bloc if none was passed (e.g. deep link)
            return BlocProvider(
              create: (_) =>
                  RoutineBloc(repository: RoutineRepositoryImpl()),
              child: CreateRoutinePage(initialName: initialName),
            );
          },
        ),
      ],
    ),
  ],
);
