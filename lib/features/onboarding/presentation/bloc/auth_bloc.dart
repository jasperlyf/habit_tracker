import 'package:bloc/bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;

import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc() : super(AuthInitial()) {
    on<SignInRequested>(_onSignIn);
    on<SignUpRequested>(_onSignUp);
    on<SignOutRequested>(_onSignOut);
  }

  Future<void> _onSignIn(SignInRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      await Supabase.instance.client.auth.signInWithPassword(
        email: event.email,
        password: event.password,
      );
      emit(const AuthAuthenticated());
    } catch (e) {
      var message = e.toString();
      if (message.toLowerCase().contains('already registered')) {
        message = 'This email is already registered. Please log in instead.';
      }
      emit(AuthUnauthenticated(message: message));
    }
  }

  Future<void> _onSignUp(SignUpRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      await Supabase.instance.client.auth.signUp(
        email: event.email,
        password: event.password,
      );
      emit(AuthAuthenticated(nameHint: event.name));
    } catch (e) {
      emit(AuthUnauthenticated(message: e.toString()));
    }
  }

  Future<void> _onSignOut(
    SignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await Supabase.instance.client.auth.signOut();
    emit(const AuthUnauthenticated());
  }
}
