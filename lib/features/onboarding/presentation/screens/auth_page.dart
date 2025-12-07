import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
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

  @override
  void initState() {
    super.initState();
    _loadLastEmail();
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
    if (email.isEmpty || password.length < 6) return;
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

  Future<void> _signInWithGoogle(BuildContext context) async {
    try {
      await supa.Supabase.instance.client.auth.signInWithOAuth(
        supa.OAuthProvider.google,
        redirectTo: 'io.supabase.flutter://callback',
      );
      await _handlePostAuth();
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
                  const SizedBox(height: 4),
                  Text(
                    'Build habits that elevate your life',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: muted,
                    ),
                  ),
                  const SizedBox(height: 32),
                  _ModeToggle(
                    isLogin: _isLogin,
                    onChanged: loading
                        ? null
                        : (value) {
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
                          },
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
                      label: 'Name',
                      hint: 'Enter your name',
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 16),
                  ],
                  _AuthField(
                    controller: _passwordCtrl,
                    label: 'Password',
                    hint: 'Enter your password',
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => loading ? null : _submit(context),
                  ),
                  if (!_isLogin) ...[
                    const SizedBox(height: 16),
                    _AuthField(
                      controller: _confirmCtrl,
                      label: 'Confirm Password',
                      hint: 'Re-enter your password',
                      obscureText: true,
                      textInputAction: TextInputAction.done,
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
                    const SizedBox(height: 16),
                  ] else
                    const SizedBox(height: 16),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: loading ? null : () => _submit(context),
                      child: Text(
                        loading
                            ? 'Please wait...'
                            : (_isLogin ? 'Log In' : 'Create Account'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  if (_isLogin) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(child: Divider(color: dividerColor)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'or',
                            style: TextStyle(color: muted),
                          ),
                        ),
                        Expanded(child: Divider(color: dividerColor)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: loading
                          ? null
                          : () => _signInWithGoogle(context),
                      child: Text(
                        'Continue with Google',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: onBackground,
                        ),
                      ),
                    ),
                  ],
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
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final TextInputType? keyboardType;
  final bool obscureText;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onBackground = theme.colorScheme.onBackground;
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
