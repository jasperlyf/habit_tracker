import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:habit_tracker/app/theme.dart';
import 'package:habit_tracker/features/onboarding/presentation/bloc/auth_bloc.dart';
import 'package:habit_tracker/features/onboarding/presentation/bloc/auth_event.dart';
import 'package:habit_tracker/features/onboarding/presentation/bloc/auth_state.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supa;

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _isLogin = true;
  bool _rememberEmail = false;
  String _lastRememberedEmail = '';
  late final StreamSubscription<supa.AuthState> _authSubscription;
  bool _showPassword = false;
  bool _showConfirm = false;

  @override
  void initState() {
    super.initState();
    _loadLastEmail();
    _authSubscription = supa.Supabase.instance.client.auth.onAuthStateChange
        .listen((data) {
      if (data.event == supa.AuthChangeEvent.signedIn && data.session != null) {
        if (!mounted) return;
        unawaited(_handlePostAuth());
      }
    });
  }

  Future<void> _loadLastEmail() async {
    final prefs = await SharedPreferences.getInstance();
    final remember = prefs.getBool('remember_email') ?? false;
    final last = remember ? prefs.getString('last_email') : null;
    if (!mounted) return;
    setState(() {
      _rememberEmail = remember;
      _lastRememberedEmail = last ?? '';
      _emailCtrl.text = _isLogin ? _lastRememberedEmail : '';
    });
  }

  @override
  void dispose() {
    _authSubscription.cancel();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _submit(BuildContext context) {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    if (email.isEmpty) {
      _showMessage(context, 'Please enter your email.');
      return;
    }
    if (password.isEmpty) {
      _showMessage(context, 'Please enter your password.');
      return;
    }
    if (password.length < 6) {
      _showMessage(context, 'Password must be at least 6 characters.');
      return;
    }
    if (!_isLogin && name.isEmpty) return;
    if (!_isLogin && password != _confirmCtrl.text) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Passwords do not match.')));
      return;
    }
    final bloc = context.read<AuthBloc>();
    SharedPreferences.getInstance().then((prefs) {
      prefs.setBool('remember_email', _rememberEmail);
      if (_rememberEmail) {
        prefs.setString('last_email', email);
        _lastRememberedEmail = email;
      } else {
        prefs.remove('last_email');
        _lastRememberedEmail = '';
      }
    });
    _isLogin
        ? bloc.add(SignInRequested(email, password))
        : bloc.add(SignUpRequested(name, email, password));
  }

  void _switchMode(bool value) {
    setState(() {
      _isLogin = value;
      if (value) {
        _emailCtrl.text = _lastRememberedEmail;
        _confirmCtrl.clear();
      } else {
        _emailCtrl.clear();
        _nameCtrl.clear();
        _passwordCtrl.clear();
        _confirmCtrl.clear();
      }
    });
  }

  Future<void> _signInWithGoogle(BuildContext context) async {
    try {
      await supa.Supabase.instance.client.auth.signInWithOAuth(
        supa.OAuthProvider.google,
        redirectTo: 'io.supabase.flutter://callback',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Google sign-in failed: $e')));
    }
  }

  Future<void> _handlePostAuth([String? _]) async {
    if (!mounted) return;
    context.go('/main');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onBackground = theme.colorScheme.onBackground;
    final muted = onBackground.withOpacity(0.65);
    final dividerColor = onBackground.withOpacity(0.12);
    final tokens = AppTheme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final Color primaryButtonText =
        isDark ? const Color(0xFF0C1424) : tokens.textPrimary;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: BlocConsumer<AuthBloc, AuthState>(
          listener: (context, state) {
            if (state is AuthAuthenticated) {
              unawaited(_handlePostAuth(state.nameHint));
            }
            if (state is AuthUnauthenticated && state.message != null) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(state.message!)));
            }
          },
          builder: (context, state) {
            final loading = state is AuthLoading;
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Ascent',
                    style: theme.textTheme.displaySmall?.copyWith(
                      color: onBackground,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _isLogin ? 'Welcome back' : 'Create your account',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: onBackground,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isLogin
                        ? 'Sign in to continue your journey'
                        : 'Start building better habits today',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: muted,
                    ),
                  ),
                  const SizedBox(height: 32),
                  _ModeToggle(
                    isLogin: _isLogin,
                    onChanged: loading ? null : _switchMode,
                  ),
                  const SizedBox(height: 24),
                  _AuthField(
                    controller: _emailCtrl,
                    label: 'Email',
                    hint: 'Enter your email',
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 16),
                  if (!_isLogin) ...[
                    _AuthField(
                      controller: _nameCtrl,
                      label: 'Full name',
                      hint: 'Enter your name',
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 16),
                  ],
                  _AuthField(
                    controller: _passwordCtrl,
                    label: 'Password',
                    hint: 'Enter your password',
                    obscureText: !_showPassword,
                    textInputAction:
                        _isLogin ? TextInputAction.done : TextInputAction.next,
                    suffix: IconButton(
                      icon: Icon(
                        _showPassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: muted,
                      ),
                      onPressed: () => setState(
                        () => _showPassword = !_showPassword,
                      ),
                    ),
                    onSubmitted: (_) => loading ? null : _submit(context),
                  ),
                  if (!_isLogin) ...[
                    const SizedBox(height: 16),
                    _AuthField(
                      controller: _confirmCtrl,
                      label: 'Confirm password',
                      hint: 'Re-enter your password',
                      obscureText: !_showConfirm,
                      textInputAction: TextInputAction.done,
                      suffix: IconButton(
                        icon: Icon(
                          _showConfirm
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: muted,
                        ),
                        onPressed: () => setState(
                          () => _showConfirm = !_showConfirm,
                        ),
                      ),
                      onSubmitted: (_) => loading ? null : _submit(context),
                    ),
                  ],
                  if (_isLogin) ...[
                    Row(
                      children: [
                        Checkbox(
                          value: _rememberEmail,
                          onChanged: loading
                              ? null
                              : (value) => setState(
                                    () => _rememberEmail = value ?? false,
                                  ),
                        ),
                        Text(
                          'Remember me',
                          style: TextStyle(color: muted),
                        ),
                      ],
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Password reset coming soon!'),
                            ),
                          );
                        },
                        child: Text(
                          'Forgot password?',
                          style: TextStyle(color: muted),
                        ),
                      ),
                    ),
                  ] else
                    const SizedBox(height: 16),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: loading ? null : () => _submit(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: tokens.onPrimary,
                        foregroundColor: primaryButtonText,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        loading
                            ? 'Please wait...'
                            : (_isLogin ? 'Sign In' : 'Sign Up'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(child: Divider(color: dividerColor)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          'OR',
                          style: TextStyle(
                            color: muted,
                            letterSpacing: 0.6,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Expanded(child: Divider(color: dividerColor)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: loading
                          ? null
                          : () => _switchMode(!_isLogin),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: tokens.surface,
                        foregroundColor:
                            isDark ? tokens.textPrimary : tokens.textPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        _isLogin ? 'Create an account' : 'Sign in instead',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Support coming soon.'),
                        ),
                      );
                    },
                    child: Text(
                      'Need help?',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: muted,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AuthField extends StatelessWidget {
  const _AuthField({
    required this.controller,
    required this.label,
    required this.hint,
    this.keyboardType,
    this.obscureText = false,
    this.textInputAction,
    this.onSubmitted,
    this.suffix,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final TextInputType? keyboardType;
  final bool obscureText;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onBackground = theme.colorScheme.onBackground;
    final tokens = AppTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelLarge?.copyWith(
            color: onBackground.withOpacity(0.65),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          textInputAction: textInputAction,
          onSubmitted: onSubmitted,
          style: theme.textTheme.bodyLarge,
          decoration: InputDecoration(
            hintText: hint,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 18,
            ),
            suffixIcon: suffix,
            filled: true,
            fillColor: tokens.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: tokens.accent.withOpacity(0.2)),
            ),
          ),
        ),
      ],
    );
  }
}

class _ModeToggle extends StatelessWidget {
  const _ModeToggle({required this.isLogin, required this.onChanged});

  final bool isLogin;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = theme.colorScheme.onBackground.withOpacity(0.1);
    final surface = theme.colorScheme.surface;
    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          _ModeButton(
            label: 'Log In',
            selected: isLogin,
            onTap: onChanged == null ? null : () => onChanged!(true),
          ),
          _ModeButton(
            label: 'Sign Up',
            selected: !isLogin,
            onTap: onChanged == null ? null : () => onChanged!(false),
          ),
        ],
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final onPrimary = theme.colorScheme.onPrimary;
    final onBackground = theme.colorScheme.onBackground;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: selected ? primary : theme.colorScheme.surface.withOpacity(0),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? onPrimary : onBackground.withOpacity(0.7),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
  void _showMessage(BuildContext context, String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }
