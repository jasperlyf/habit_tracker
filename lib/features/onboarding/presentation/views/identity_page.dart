import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:habit_tracker/core/theme/app_theme.dart';
import 'package:habit_tracker/core/utils/identity_store.dart';
import 'package:habit_tracker/features/auth/data/supabase_profile_service.dart';

class IdentityPage extends StatefulWidget {
  final List<String> traits;
  final String reflection;
  final bool returnToProfile;
  const IdentityPage({
    super.key,
    required this.traits,
    required this.reflection,
    this.returnToProfile = false,
  });

  @override
  State<IdentityPage> createState() => _IdentityPageState();
}

class _IdentityPageState extends State<IdentityPage> {
  late final List<String> _options;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _options = _buildOptions(widget.reflection, widget.traits);
  }

  List<String> _buildOptions(String reflection, List<String> traits) {
    final cleaned = _polish(reflection);
    final traitList = traits.join(', ');
    final core = traits.isNotEmpty
        ? 'I am becoming the kind of person who embodies $traitList.'
        : 'I am becoming the kind of person who lives my values daily.';
    final action = traits.isNotEmpty
        ? 'Each day I choose small actions that reflect $traitList.'
        : 'Each day I choose small actions that reflect who I want to be.';
    return [
      cleaned,
      '$core $action',
      'My identity: $traitList. My commitment: consistent, intentional progress every day.',
    ].where((s) => s.trim().isNotEmpty).toList();
  }

  String _polish(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return '';
    final capitalized =
        trimmed[0].toUpperCase() + trimmed.substring(1).replaceAll('\n', ' ');
    final endsWithPunct = RegExp(r'[.!?]$').hasMatch(capitalized);
    return endsWithPunct ? capitalized : '$capitalized.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Identity Statement'),
        backgroundColor: AppTheme.background,
        surfaceTintColor: AppTheme.background,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Choose the statement that fits best.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'We polished your reflection into simple reminders. Pick one to use throughout the app, or keep your original wording.',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.separated(
                  itemCount: _options.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final option = _options[index];
                    final selected = index == _selectedIndex;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedIndex = index),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color:
                              selected ? const Color(0xFF49526B) : const Color(0xFF3C4252),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected
                                ? Colors.white70
                                : const Color(0xFF49526B),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              selected
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                option,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () async {
                    final statement = _options[_selectedIndex];
                    IdentityStore.instance.save(
                      statement: _options[_selectedIndex],
                      selectedTraits: widget.traits,
                    );
                    // Best-effort sync to Supabase profile table
                    await SupabaseProfileService().upsertProfile(
                      identityStatement: statement,
                      traits: widget.traits,
                    );
                    if (widget.returnToProfile) {
                      context.go('/profile');
                    } else {
                      context.go('/onboarding/setup');
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF49526B),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Use this statement',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
