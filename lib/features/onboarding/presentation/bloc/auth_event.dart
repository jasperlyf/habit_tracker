abstract class AuthEvent {}

class SignInRequested extends AuthEvent {
  final String email;
  final String password;
  SignInRequested(this.email, this.password);
}

class SignUpRequested extends AuthEvent {
  final String name;
  final String email;
  final String password;
  SignUpRequested(this.name, this.email, this.password);
}

class SignOutRequested extends AuthEvent {}

/// App starts → check if user is still logged in
class AuthCheckRequested extends AuthEvent {}

/// Clear error message (optional)
class ClearAuthError extends AuthEvent {}
