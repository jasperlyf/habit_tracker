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
    TimeOfDay start = _defaultStartTime;
    TimeOfDay end = _defaultEndTime;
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
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Default habit times',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: AppTimeField(
                          label: 'Start',
                          value: start.format(ctx),
                          onTap: () async {
                            final picked = await showAppCupertinoTimePicker(
                              ctx,
                              initialTime: start,
                            );
                            if (picked != null) {
                              setSheetState(() {
                                start = picked;
                                if (!_isAfter(end, start)) {
                                  end = _addMinutes(start, 30);
                                }
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AppTimeField(
                          label: 'End',
                          value: end.format(ctx),
                          onTap: () async {
                            final picked = await showAppCupertinoTimePicker(
                              ctx,
                              initialTime: end,
                            );
                            if (picked != null && _isAfter(picked, start)) {
                              setSheetState(() => end = picked);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      onPressed: () =>
                          Navigator.of(ctx).pop(<TimeOfDay>[start, end]),
                      child: const Text('Save defaults'),
                    ),
                  ),
                ],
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
                  Card(
                    color: const Color(0xFF1E222B),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        ListTile(
                          title: const Text(
                            'Default start time',
                            style: TextStyle(color: Colors.white),
                          ),
                          subtitle: Text(
                            _defaultStartTime.format(context),
                            style: const TextStyle(color: Colors.white70),
                          ),
                          trailing: _updatingDefaultTimes
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white70,
                                  ),
                                )
                              : const Icon(Icons.chevron_right,
                                  color: Colors.white70),
                          onTap:
                              _updatingDefaultTimes ? null : _editDefaultTimes,
                        ),
                        const Divider(height: 0, color: Colors.white12),
                        ListTile(
                          title: const Text(
                            'Default end time',
                            style: TextStyle(color: Colors.white),
                          ),
                          subtitle: Text(
                            _defaultEndTime.format(context),
                            style: const TextStyle(color: Colors.white70),
                          ),
                          trailing: _updatingDefaultTimes
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white70,
                                  ),
                                )
                              : const Icon(Icons.chevron_right,
                                  color: Colors.white70),
                          onTap:
                              _updatingDefaultTimes ? null : _editDefaultTimes,
                        ),
                      ],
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
