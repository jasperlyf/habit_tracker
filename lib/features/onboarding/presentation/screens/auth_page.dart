import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:habit_tracker/app/app_router.dart';
import 'package:habit_tracker/app/app_theme.dart';
import 'package:habit_tracker/features/onboarding/presentation/bloc/auth_bloc.dart';
import 'package:habit_tracker/features/onboarding/presentation/bloc/auth_event.dart';
import 'package:habit_tracker/features/onboarding/presentation/bloc/auth_state.dart';
import 'package:habit_tracker/features/onboarding/presentation/widgets/auth_field.dart';
import 'package:habit_tracker/features/onboarding/presentation/widgets/mode_toggle.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  bool _showPassword = false;
  bool _showConfirm = false;

  @override
  void initState() {
    super.initState();
    _loadLastEmail();

    // Auto-check login on app start
    context.read<AuthBloc>().add(AuthCheckRequested());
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

    if (email.isEmpty) return _showMessage('Please enter your email.');
    if (password.isEmpty) return _showMessage('Please enter your password.');
    if (password.length < 6) {
      return _showMessage('Password must be at least 6 characters.');
    }

    if (!_isLogin && name.isEmpty) return;
    if (!_isLogin && password != _confirmCtrl.text) {
      return _showMessage('Passwords do not match.');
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

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _handlePostAuth() async {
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

    final Color primaryButtonText = isDark
        ? const Color(0xFF0C1424)
        : tokens.textPrimary;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: BlocConsumer<AuthBloc, AuthState>(
          listener: (context, state) {
            if (state is AuthAuthenticated) {
              unawaited(_handlePostAuth());
            }

            if (state is AuthFailure) {
              _showMessage(state.message);
            }

            if (state is AuthUnauthenticated && state.message != null) {
              _showMessage(state.message!);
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
                    style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                  ),
                  const SizedBox(height: 32),

                  ModeToggle(
                    isLogin: _isLogin,
                    onChanged: loading ? null : _switchMode,
                  ),

                  const SizedBox(height: 24),

                  AuthField(
                    controller: _emailCtrl,
                    label: 'Email',
                    hint: 'Enter your email',
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                  ),

                  const SizedBox(height: 16),

                  if (!_isLogin) ...[
                    AuthField(
                      controller: _nameCtrl,
                      label: 'Full name',
                      hint: 'Enter your name',
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 16),
                  ],

                  AuthField(
                    controller: _passwordCtrl,
                    label: 'Password',
                    hint: 'Enter your password',
                    obscureText: !_showPassword,
                    textInputAction: _isLogin
                        ? TextInputAction.done
                        : TextInputAction.next,
                    suffix: IconButton(
                      icon: Icon(
                        _showPassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: muted,
                      ),
                      onPressed: () =>
                          setState(() => _showPassword = !_showPassword),
                    ),
                    onSubmitted: (_) => loading ? null : _submit(context),
                  ),

                  if (!_isLogin) ...[
                    const SizedBox(height: 16),
                    AuthField(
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
                        onPressed: () =>
                            setState(() => _showConfirm = !_showConfirm),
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
                              : (value) {
                                  setState(
                                    () => _rememberEmail = value ?? false,
                                  );
                                },
                        ),
                        Text('Remember me', style: TextStyle(color: muted)),
                      ],
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () =>
                            _showMessage('Password reset coming soon!'),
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
                      onPressed: loading ? null : () => _switchMode(!_isLogin),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: tokens.surface,
                        foregroundColor: tokens.textPrimary,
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
                    onPressed: () => _showMessage('Support coming soon.'),
                    child: Text(
                      'Need help?',
                      style: theme.textTheme.bodySmall?.copyWith(color: muted),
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
