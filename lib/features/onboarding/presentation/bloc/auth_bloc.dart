import 'package:bloc/bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final _supabase = Supabase.instance.client.auth;

  AuthBloc() : super(const AuthInitial()) {
    on<SignInRequested>(_onSignIn);
    on<SignUpRequested>(_onSignUp);
    on<SignOutRequested>(_onSignOut);
    on<AuthCheckRequested>(_onAuthCheck);
    on<ClearAuthError>((event, emit) => emit(const AuthUnauthenticated()));
  }

  /// MAP SUPABASE ERROR → nice readable message
  String _mapError(Object e) {
    final msg = e.toString().toLowerCase();
    if (msg.contains("invalid login credentials")) {
      return "Incorrect email or password.";
    }
    if (msg.contains("already registered")) {
      return "This email is already registered. Try logging in.";
    }
    if (msg.contains("not found")) {
      return "No user found with this email.";
    }
    return "Something went wrong. Please try again.";
  }

  /// ------------------------------
  /// SIGN IN
  /// ------------------------------
  Future<void> _onSignIn(SignInRequested event, Emitter<AuthState> emit) async {
    emit(const AuthLoading());
    try {
      await _supabase.signInWithPassword(
        email: event.email,
        password: event.password,
      );

      emit(const AuthAuthenticated());
    } catch (e) {
      emit(AuthFailure(_mapError(e)));
    }
  }

  /// ------------------------------
  /// SIGN UP
  /// ------------------------------
  Future<void> _onSignUp(SignUpRequested event, Emitter<AuthState> emit) async {
    emit(const AuthLoading());
    try {
      await _supabase.signUp(email: event.email, password: event.password);

      emit(AuthAuthenticated(nameHint: event.name));
    } catch (e) {
      emit(AuthFailure(_mapError(e)));
    }
  }

  /// ------------------------------
  /// SIGN OUT
  /// ------------------------------
  Future<void> _onSignOut(
    SignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _supabase.signOut();
    emit(const AuthUnauthenticated());
  }

  /// ------------------------------
  /// CHECK SESSION (auto-login)
  /// ------------------------------
  Future<void> _onAuthCheck(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    final session = Supabase.instance.client.auth.currentSession;

    if (session != null && session.user != null) {
      emit(const AuthAuthenticated());
    } else {
      emit(const AuthUnauthenticated());
    }
  }
}
