import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:habit_tracker/core/theme/app_theme.dart';
import 'package:habit_tracker/core/utils/identity_store.dart';
import 'package:habit_tracker/features/auth/data/supabase_profile_service.dart';
import 'package:habit_tracker/core/widgets/app_pickers.dart';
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
  TimeOfDay _defaultStartTime = const TimeOfDay(hour: 12, minute: 0);
  TimeOfDay _defaultEndTime = const TimeOfDay(hour: 13, minute: 0);
  bool _updatingDefaultTimes = false;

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
      final startIso = res?['default_start_time']?.toString();
      final endIso = res?['default_end_time']?.toString();
      final parsedStart = _timeOfDayFromIso(startIso);
      final parsedEnd = _timeOfDayFromIso(endIso);
      if (parsedStart != null) _defaultStartTime = parsedStart;
      if (parsedEnd != null) _defaultEndTime = parsedEnd;
      return res;
    } catch (_) {
      return null;
    }
  }

  TimeOfDay? _timeOfDayFromIso(String? iso) {
    if (iso == null || iso.isEmpty) return null;
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return null;
    final local = parsed.toLocal();
    return TimeOfDay(hour: local.hour, minute: local.minute);
  }

  DateTime _timeOfDayToDate(TimeOfDay time) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, time.hour, time.minute);
  }

  Future<void> _editDefaultTimes() async {
    var start = _defaultStartTime;
    var end = _defaultEndTime;
    final result = await showModalBottomSheet<List<TimeOfDay>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E222B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            Future<void> pickStart() async {
              final picked = await showAppCupertinoTimePicker(
                context,
                initialTime: start,
              );
              if (picked == null) return;
              setSheetState(() {
                start = picked;
                if (!_isAfter(end, start)) {
                  end = _addMinutes(start, 30);
                }
              });
            }

            Future<void> pickEnd() async {
              final picked = await showAppCupertinoTimePicker(
                context,
                initialTime: end,
              );
              if (picked == null) return;
              setSheetState(() {
                end = picked;
                if (!_isAfter(end, start)) {
                  end = _addMinutes(start, 30);
                }
              });
            }

            return SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 16,
                  bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Align(
                      alignment: Alignment.center,
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Default habit window',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'We’ll use these times whenever a loose habit does not specify its own schedule.',
                      style: TextStyle(
                        color: Colors.white60,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: AppTimeField(
                            label: 'Start',
                            value: start.format(context),
                            onTap: pickStart,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AppTimeField(
                            label: 'End',
                            value: end.format(context),
                            onTap: pickEnd,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(ctx).pop([start, end]),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF5AC8FA),
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        child: const Text(
                          'Save default',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (result != null && result.length == 2) {
      await _saveDefaultTimes(result[0], result[1]);
    }
  }

  Future<void> _saveDefaultTimes(TimeOfDay start, TimeOfDay end) async {
    setState(() => _updatingDefaultTimes = true);
    try {
      final svc = SupabaseProfileService();
      await svc.updateDefaultTimes(
        start: _timeOfDayToDate(start),
        end: _timeOfDayToDate(end),
      );
      if (!mounted) return;
      setState(() {
        _defaultStartTime = start;
        _defaultEndTime = end;
        _profileFuture = _loadProfile();
        _updatingDefaultTimes = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Default times updated')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _updatingDefaultTimes = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update times: $e')),
      );
    }
  }

  bool _isAfter(TimeOfDay a, TimeOfDay b) {
    if (a.hour > b.hour) return true;
    if (a.hour == b.hour && a.minute > b.minute) return true;
    return false;
  }

  TimeOfDay _addMinutes(TimeOfDay time, int added) {
    final total = time.hour * 60 + time.minute + added;
    final hour = (total ~/ 60) % 24;
    final minute = total % 60;
    return TimeOfDay(hour: hour, minute: minute);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _profileFuture,
      builder: (context, snapshot) {
        final loading = snapshot.connectionState == ConnectionState.waiting;
        final data = snapshot.data;
        final email = data?['email'] as String?;
        final name = data?['name'] as String?;
        final displayName = (name != null && name.trim().isNotEmpty)
            ? name.trim()
            : (email ?? 'Anonymous');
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
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () => context.go('/main'),
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                    ),
                    const Text(
                      'Profile',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
                const SizedBox(height: 12),
                if (loading) ...[
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 16),
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  ),
                ],
                _ProfileHeroCard(
                  name: displayName,
                  email: email ?? 'Anonymous',
                  statement: statement,
                  traits: traits,
                  onEditTraits: () async {
                    await context.push('/onboarding/traits', extra: {
                      'returnToProfile': true,
                      'initialSelected': traits,
                    });
                    if (!mounted) return;
                    setState(() {
                      _profileFuture = _loadProfile();
                    });
                  },
                ),
                const SizedBox(height: 20),
                _ProfileSection(
                  title: 'Account',
                  items: [
                    _ProfileSectionItem(
                      title: 'Mastery target',
                      subtitle: '$masteryTarget times',
                      onTap: () async {
                        final newTarget =
                            await Navigator.of(context).push<int>(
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
                    _ProfileSectionItem(
                      title: 'Default start & end',
                      subtitle:
                          '${_defaultStartTime.format(context)} - ${_defaultEndTime.format(context)}',
                      trailing: _updatingDefaultTimes
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : null,
                      onTap: _updatingDefaultTimes ? null : _editDefaultTimes,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _ProfileSection(
                  title: 'Support',
                  items: [
                    _ProfileSectionItem(
                      title: 'Help & Support',
                      onTap: _showSupportSheet,
                    ),
                    _ProfileSectionItem(
                      title: 'Privacy Policy',
                      onTap: _showPrivacySheet,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _LogoutButton(
                  onSignOut: () async {
                    await IdentityStore.instance.clear();
                    await Supabase.instance.client.auth.signOut();
                    if (!context.mounted) return;
                    context.go('/welcome');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showSupportSheet() {
    final messenger = ScaffoldMessenger.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF161a23),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SheetHandle(),
                const SizedBox(height: 16),
                const Text(
                  'Help & Support',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Reach out when you need a boost or browse quick tips to stay on track.',
                  style: TextStyle(color: Colors.white70, height: 1.4),
                ),
                const SizedBox(height: 20),
                _SheetTile(
                  icon: Icons.menu_book_outlined,
                  title: 'Guides & tutorials',
                  subtitle: 'Walk through morning and evening routines step by step.',
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('Guides are coming soon. Stay tuned!'),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                _SheetTile(
                  icon: Icons.chat_bubble_outline,
                  title: 'Community check-ins',
                  subtitle: 'Share wins, ask questions, and learn from others.',
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('Community spaces open up in a future update.'),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                _SheetTile(
                  icon: Icons.alternate_email,
                  title: 'Email support',
                  subtitle: 'support@ascent.app',
                  onTap: () {
                    Clipboard.setData(
                      const ClipboardData(text: 'support@ascent.app'),
                    );
                    Navigator.of(sheetCtx).pop();
                    messenger.showSnackBar(
                      const SnackBar(content: Text('Support email copied.')),
                    );
                  },
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(sheetCtx).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5AC8FA),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    child: const Text(
                      'I still need help',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showPrivacySheet() {
    final messenger = ScaffoldMessenger.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF161a23),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SheetHandle(),
                const SizedBox(height: 16),
                const Text(
                  'Privacy at Ascent',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Your routines and reflections belong to you. We only store what is needed to keep your data in sync.',
                  style: TextStyle(color: Colors.white70, height: 1.4),
                ),
                const SizedBox(height: 20),
                const _SheetTile(
                  icon: Icons.lock_outline,
                  title: 'Encrypted sync',
                  subtitle:
                      'Habits, routines, and streaks are stored securely with Supabase and transmitted over SSL.',
                ),
                const SizedBox(height: 12),
                const _SheetTile(
                  icon: Icons.visibility_off_outlined,
                  title: 'No ads or reselling',
                  subtitle:
                      'We never share or sell your personal data. Analytics are anonymized to improve the app only.',
                ),
                const SizedBox(height: 12),
                const _SheetTile(
                  icon: Icons.auto_delete_outlined,
                  title: 'Easy export & delete',
                  subtitle:
                      'Download your data or wipe it entirely at any time from Settings → Danger Zone.',
                ),
                const SizedBox(height: 20),
                OutlinedButton(
                  onPressed: () {
                    Navigator.of(sheetCtx).pop();
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('Full privacy policy will live on ascent.app/policy soon.'),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.white24),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: const Text('Read the full policy'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ProfileHeroCard extends StatelessWidget {
  final String name;
  final String email;
  final String statement;
  final List<String> traits;
  final VoidCallback onEditTraits;

  const _ProfileHeroCard({
    required this.name,
    required this.email,
    required this.statement,
    required this.traits,
    required this.onEditTraits,
  });

  @override
  Widget build(BuildContext context) {
    final initials =
        email.isNotEmpty ? email.substring(0, 1).toUpperCase() : 'A';
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [Color(0xFF2A2C42), Color(0xFF14151F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: Colors.white10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.45),
            blurRadius: 22,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: Colors.white.withOpacity(0.2),
                child: Text(
                  initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      email,
                      style: const TextStyle(color: Colors.white60),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onEditTraits,
                icon: const Icon(Icons.edit, color: Colors.white60),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              statement,
              style: const TextStyle(color: Colors.white70, height: 1.4),
            ),
          ),
          if (traits.isNotEmpty) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: traits
                    .map(
                      (t) => Chip(
                        backgroundColor: Colors.white12,
                        label: Text(
                          t,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProfileSection extends StatelessWidget {
  final String title;
  final List<_ProfileSectionItem> items;

  const _ProfileSection({required this.title, required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1F2229),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 12),
          ...[
            for (var i = 0; i < items.length; i++) ...[
              _ProfileSectionTile(item: items[i]),
              if (i != items.length - 1)
                const Divider(color: Colors.white12),
            ],
          ],
        ],
      ),
    );
  }
}

class _ProfileSectionItem {
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;

  const _ProfileSectionItem({
    required this.title,
    this.subtitle,
    this.onTap,
    this.trailing,
  });
}

class _ProfileSectionTile extends StatelessWidget {
  final _ProfileSectionItem item;

  const _ProfileSectionTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        item.title,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: item.subtitle != null
          ? Text(
              item.subtitle!,
              style: const TextStyle(color: Colors.white70),
            )
          : null,
      trailing: item.trailing ??
          const Icon(Icons.chevron_right, color: Colors.white54),
      onTap: item.onTap,
    );
  }
}

class _LogoutButton extends StatelessWidget {
  final Future<void> Function() onSignOut;

  const _LogoutButton({required this.onSignOut});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: () => onSignOut(),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF2C2C2E),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      child: const Text(
        'Sign out',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.center,
      child: Container(
        width: 44,
        height: 4,
        decoration: BoxDecoration(
          color: Colors.white24,
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }
}

class _SheetTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _SheetTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1f222b),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white70),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(color: Colors.white70, height: 1.3),
                  ),
                ],
              ),
            ),
            if (onTap != null)
              const Icon(Icons.chevron_right, color: Colors.white30),
          ],
        ),
      ),
    );
  }
}
