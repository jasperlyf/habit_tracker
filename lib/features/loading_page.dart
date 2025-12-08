import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:habit_tracker/app/app_theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LoadingPage extends StatefulWidget {
  const LoadingPage({super.key});

  @override
  State<LoadingPage> createState() => _LoadingPageState();
}

class _LoadingPageState extends State<LoadingPage> {
  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await Future.delayed(const Duration(milliseconds: 800));

    SupabaseClient? client;
    try {
      client = Supabase.instance.client;
    } catch (_) {
      client = null;
    }
    if (!mounted) return;
    final user = client?.auth.currentUser;
    if (user == null) {
      context.go('/auth');
    } else {
      context.go('/main');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppTheme.of(context);
    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 86,
                height: 86,
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: tokens.surfaceShadow,
                ),
                child: Icon(
                  Icons.arrow_upward_rounded,
                  size: 42,
                  color: tokens.onPrimary,
                ),
              ),
              const SizedBox(height: 24),
              Image.asset(
                'assets/ascent_word.png',
                width: 200,
                errorBuilder: (context, error, stackTrace) => Text(
                  'Ascent',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: tokens.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              CircularProgressIndicator(color: tokens.primary),
            ],
          ),
        ),
      ),
    );
  }
}
