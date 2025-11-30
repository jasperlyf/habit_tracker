import 'package:flutter/material.dart';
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
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (loading) ...[
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 16),
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  ),
                ],
                _ProfileHeroCard(
                  email: email ?? 'Anonymous',
                  masteryTarget: masteryTarget,
                  startTime: _defaultStartTime,
                  endTime: _defaultEndTime,
                ),
                const SizedBox(height: 20),
                _IdentityCard(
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
                _SettingsCard(
                  masteryTarget: masteryTarget,
                  onEditMastery: () async {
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
                  defaultTimes:
                      '${_defaultStartTime.format(context)} - ${_defaultEndTime.format(context)}',
                  onEditTimes: _updatingDefaultTimes ? null : _editDefaultTimes,
                  editingTimes: _updatingDefaultTimes,
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () async {
                    await IdentityStore.instance.clear();
                    await Supabase.instance.client.auth.signOut();
                    if (!context.mounted) return;
                    context.go('/welcome');
                  },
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
  final String email;
  final int masteryTarget;
  final TimeOfDay startTime;
  final TimeOfDay endTime;

  const _ProfileHeroCard({
    required this.email,
    required this.masteryTarget,
    required this.startTime,
    required this.endTime,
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
          colors: [Color(0xFF5E5CE6), Color(0xFFAF52DE)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: Colors.white24,
                child: Text(
                  initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  email,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _HeroStat(
                  label: 'Mastery target',
                  value: '$masteryTarget',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _HeroStat(
                  label: 'Default time',
                  value:
                      '${startTime.format(context)} - ${endTime.format(context)}',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String label;
  final String value;

  const _HeroStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white24,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _IdentityCard extends StatelessWidget {
  final String statement;
  final List<String> traits;
  final VoidCallback onEditTraits;

  const _IdentityCard({
    required this.statement,
    required this.traits,
    required this.onEditTraits,
  });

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
          Row(
            children: [
              const Text(
                'Identity',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: onEditTraits,
                child: const Text('Edit'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            statement,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          if (traits.isNotEmpty)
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
                      backgroundColor: Colors.white10,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  )
                  .toList(),
            )
          else
            const Text(
              'No traits yet. Complete onboarding to set them.',
              style: TextStyle(color: Colors.white54),
            ),
        ],
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final int masteryTarget;
  final VoidCallback onEditMastery;
  final String defaultTimes;
  final VoidCallback? onEditTimes;
  final bool editingTimes;

  const _SettingsCard({
    required this.masteryTarget,
    required this.onEditMastery,
    required this.defaultTimes,
    required this.onEditTimes,
    required this.editingTimes,
  });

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
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Mastery target',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              '$masteryTarget times',
              style: const TextStyle(color: Colors.white70),
            ),
            trailing: const Icon(Icons.chevron_right, color: Colors.white54),
            onTap: onEditMastery,
          ),
          const Divider(color: Colors.white12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Default start & end',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              defaultTimes,
              style: const TextStyle(color: Colors.white70),
            ),
            trailing: editingTimes
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.chevron_right, color: Colors.white54),
            onTap: onEditTimes,
          ),
        ],
      ),
    );
  }
}
