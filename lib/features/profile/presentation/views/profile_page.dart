import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:habit_tracker/core/theme/app_theme.dart';
import 'package:habit_tracker/core/utils/identity_store.dart';
import 'package:habit_tracker/features/auth/data/supabase_profile_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'mastery_target_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late Future<Map<String, dynamic>?> _profileFuture;
  int _masteryTarget = 21;

  @override
  void initState() {
    super.initState();
    _profileFuture = _loadProfile();
  }

  Future<Map<String, dynamic>?> _loadProfile() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return null;
      final res = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();
      final mt = res?['mastery_target'];
      if (mt is int) _masteryTarget = mt;
      return res;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _profileFuture,
      builder: (context, snapshot) {
        final loading = snapshot.connectionState == ConnectionState.waiting;
        final data = snapshot.data;
        final email = data?['email'] as String?;
        final statement = data?['identity_statement'] as String? ??
            IdentityStore.instance.identityStatement ??
            'Set your identity statement in onboarding.';
        final traits = (data?['traits'] as List<dynamic>?)
                ?.whereType<String>()
                .toList() ??
            IdentityStore.instance.traits;
        final masteryTarget = data?['mastery_target'] as int? ?? _masteryTarget;
        _masteryTarget = masteryTarget;

        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: AppBar(
            title: const Text('Profile'),
            backgroundColor: AppTheme.background,
            surfaceTintColor: AppTheme.background,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => context.go('/main'),
            ),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (loading) ...[
                    const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (email != null) ...[
                    const Text(
                      'Email',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      email,
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 16),
                  ],
                  const Text(
                    'Identity Statement',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3C4252),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      statement,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (traits.isNotEmpty) ...[
                    const Text(
                      'Traits',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: traits
                          .map(
                            (t) => Chip(
                              label: Text(
                                t,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              backgroundColor: const Color(0xFF49526B),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ] else ...[
                    const Text(
                      'No traits saved yet. Complete onboarding to set them.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () async {
                        await context.push('/onboarding/traits', extra: {
                          'returnToProfile': true,
                          'initialSelected': traits,
                        });
                        if (!mounted) return;
                        setState(() {
                          _profileFuture = _loadProfile();
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFF49526B)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Update traits & identity',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Settings',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    color: const Color(0xFF1E222B),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      title: const Text(
                        'Mastery target',
                        style: TextStyle(color: Colors.white),
                      ),
                      subtitle: Text(
                        '$masteryTarget times',
                        style: const TextStyle(color: Colors.white70),
                      ),
                      trailing:
                          const Icon(Icons.chevron_right, color: Colors.white70),
                      onTap: () async {
                        final newTarget = await Navigator.of(context).push<int>(
                          MaterialPageRoute(
                            builder: (_) => const MasteryTargetPage(),
                          ),
                        );
                        if (newTarget != null && mounted) {
                          setState(() {
                            _masteryTarget = newTarget;
                            _profileFuture = _loadProfile();
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () async {
                        await IdentityStore.instance.clear();
                        await Supabase.instance.client.auth.signOut();
                        if (!context.mounted) return;
                        context.go('/welcome');
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF49526B),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Sign out',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
