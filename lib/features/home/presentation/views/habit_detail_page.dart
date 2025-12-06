import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:habit_tracker/features/home/domain/entities/habit.dart';
import 'package:habit_tracker/features/home/presentation/bloc/habits_bloc.dart';
import 'package:habit_tracker/features/home/presentation/bloc/habits_event.dart';
import 'package:habit_tracker/features/routines/data/models/routine_model.dart';
import 'package:habit_tracker/features/routines/data/supabase_routine_habit_service.dart';
import 'package:habit_tracker/features/routines/data/supabase_routine_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:habit_tracker/core/widgets/app_pickers.dart';

bool _detailIsDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

Color _detailTextPrimary(BuildContext context) =>
    _detailIsDark(context) ? Colors.white : const Color(0xFF0C1424);

Color _detailTextSecondary(BuildContext context) =>
    _detailIsDark(context) ? Colors.white70 : const Color(0xFF5C6375);

Color _detailCardColor(BuildContext context) =>
    _detailIsDark(context) ? const Color(0xFF1B1E23) : Colors.white;

Color _detailBorderColor(BuildContext context) =>
    _detailIsDark(context) ? Colors.white10 : const Color(0xFFE3E7F5);

Color _detailIconColor(BuildContext context) =>
    _detailTextSecondary(context);

class HabitDetailPage extends StatefulWidget {
  final Habit habit;
  const HabitDetailPage({super.key, required this.habit});

  @override
  State<HabitDetailPage> createState() => _HabitDetailPageState();
}

class _HabitDetailPageState extends State<HabitDetailPage> {
  final _routineService = SupabaseRoutineService();
  final _routineHabitService = SupabaseRoutineHabitService();
  late Future<String?> _routineNameFuture;
  late Future<Map<String, dynamic>?> _activityFuture;
  late bool _notificationsEnabled;
  late Habit _habit;
  List<RoutineModel>? _routines;
  bool _savingRoutineChange = false;
  Map<String, dynamic>? _currentActivity;

  @override
  void initState() {
    super.initState();
    _habit = widget.habit;
    _routineNameFuture = _loadRoutineName();
    _activityFuture = _loadRoutineActivity();
    _notificationsEnabled = _habit.notificationEnabled;
  }

  Future<String?> _loadRoutineName() async {
    final routineId = _habit.routineId;
    if (routineId == null) return null;
    return _routineService.fetchRoutineTitle(routineId);
  }

  Future<Map<String, dynamic>?> _loadRoutineActivity() async {
    final routineId = _habit.routineId;
    if (routineId == null) {
      if (mounted) {
        setState(() => _currentActivity = null);
      }
      return null;
    }
    final res =
        await _routineHabitService.fetchHabitActivity(routineId, _habit.id);
    if (!mounted) return res;
    setState(() {
      _currentActivity = res;
    });
    return res;
  }

  Future<void> _toggleReminder(bool enabled) async {
    if (enabled && _habit.startTime == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Set a start time before enabling reminders.'),
        ),
      );
      return;
    }
    context
        .read<HabitsBloc>()
        .add(ToggleHabitNotification(_habit, enabled));
    if (mounted) {
      setState(() {
        _habit = _habit.copyWith(notificationEnabled: enabled);
        _notificationsEnabled = enabled;
      });
    }
  }

  Future<void> _deleteHabit(BuildContext context) async {
    final bloc = context.read<HabitsBloc>();
    bloc.add(DeleteHabit(_habit.id));
    if (context.mounted) Navigator.of(context).pop();
  }

  void _confirmDelete(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete habit?'),
        content: const Text(
          'This will remove the habit. If it is linked to a routine, it will be unlinked too.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _deleteHabit(context);
    }
  }

  Widget _row(BuildContext context, String label, String value) {
    final primary = _detailTextPrimary(context);
    final secondary = _detailTextSecondary(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: secondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: TextStyle(color: primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _routineRow() {
    final routineId = _habit.routineId;
    if (routineId == null) {
      return _row(context, 'Routine', 'Loose habit');
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              'Routine',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: _detailTextSecondary(context),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<String?>(
              future: _routineNameFuture,
              builder: (context, snapshot) {
                final loading = snapshot.connectionState == ConnectionState.waiting;
                final name = snapshot.data;
                final text = loading
                    ? 'Loading...'
                    : (name != null && name.isNotEmpty ? name : 'Routine $routineId');
                return Text(
                  text,
                  style: TextStyle(color: _detailTextPrimary(context)),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _routineTimingSection(BuildContext context) {
    if (_habit.routineId == null) return const SizedBox.shrink();
    return FutureBuilder<Map<String, dynamic>?>(
      future: _activityFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Text(
              'Loading schedule…',
              style: TextStyle(color: _detailTextSecondary(context)),
            ),
          );
        }
        final activity = snapshot.data;
        if (activity == null) return const SizedBox.shrink();
        final startIso = activity['start_time']?.toString();
        final endIso = activity['end_time']?.toString();
        final startText = _formatTime(startIso, context);
        final endText = _formatTime(endIso, context);
        final durationText = _formatDuration(startIso, endIso);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _row(context, 'Start time', startText),
            _row(context, 'End time', endText),
            _row(context, 'Total time', durationText),
          ],
        );
      },
    );
  }

  Widget _habitTimingSection(BuildContext context) {
    final start = _habit.startTime;
    final end = _habit.endTime;
    if (start == null && end == null) {
      return const SizedBox.shrink();
    }
    final duration = _formatDurationFromDates(start, end);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _row(context, 'Start time', _formatDateTime(start, context)),
        _row(context, 'End time', _formatDateTime(end, context)),
        _row(context, 'Total time', duration),
      ],
    );
  }

  String _formatDurationFromDates(DateTime? start, DateTime? end) {
    if (start == null || end == null) return '—';
    final minutes = end.difference(start).inMinutes;
    if (minutes <= 0) return '—';
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    if (hours > 0 && mins > 0) {
      return '${hours}h ${mins}m';
    } else if (hours > 0) {
      return '${hours}h';
    }
    return '${mins}m';
  }

  String _formatTime(String? iso, BuildContext context) {
    if (iso == null || iso.isEmpty) return '—';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '—';
    return TimeOfDay.fromDateTime(dt.toLocal()).format(context);
  }

  String _formatDateTime(DateTime? value, BuildContext context) {
    if (value == null) return '—';
    return TimeOfDay.fromDateTime(value.toLocal()).format(context);
  }

  String _timeToIso(TimeOfDay t) {
    final now = DateTime.now();
    final local = DateTime(now.year, now.month, now.day, t.hour, t.minute);
    return local.toUtc().toIso8601String();
  }

  DateTime _timeOfDayToDateTime(TimeOfDay t) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, t.hour, t.minute);
  }

  String _formatDuration(String? startIso, String? endIso) {
    if (startIso == null || endIso == null) return '—';
    final start = DateTime.tryParse(startIso);
    final end = DateTime.tryParse(endIso);
    if (start == null || end == null) return '—';
    final minutes = end.difference(start).inMinutes;
    if (minutes <= 0) return '—';
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    if (hours > 0 && mins > 0) {
      return '${hours}h ${mins}m';
    } else if (hours > 0) {
      return '${hours}h';
    }
    return '${mins}m';
  }

  Future<List<RoutineModel>> _loadRoutines() async {
    if (_routines != null) return _routines!;
    final list = await _routineService.fetchRoutines();
    _routines = list;
    return list;
  }

  TimeOfDay _toTimeOfDay(String? iso, {TimeOfDay? fallback}) {
    if (iso == null) return fallback ?? TimeOfDay.now();
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return fallback ?? TimeOfDay.now();
    return TimeOfDay(hour: dt.hour, minute: dt.minute);
  }

  TimeOfDay _addMinutesToTime(TimeOfDay t, int minutes) {
    final total = t.hour * 60 + t.minute + minutes;
    final h = (total ~/ 60) % 24;
    final m = total % 60;
    return TimeOfDay(hour: h, minute: m);
  }

  Future<void> _showRoutineOptions() async {
    if (_savingRoutineChange) return;
    if (_habit.routineId == null) {
      await _openRoutineManager();
      return;
    }
    final sheetColor =
        _detailIsDark(context) ? const Color(0xFF1E222B) : Colors.white;
    final primary = _detailTextPrimary(context);
    final secondary = _detailTextSecondary(context);
    final iconColor = primary;
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: sheetColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.swap_horiz, color: iconColor),
              title: Text('Move to another routine',
                  style: TextStyle(color: primary)),
              onTap: () => Navigator.of(ctx).pop('move'),
            ),
            ListTile(
              leading: Icon(Icons.remove_circle_outline, color: iconColor),
              title: Text('Make loose habit',
                  style: TextStyle(color: primary)),
              onTap: () => Navigator.of(ctx).pop('loose'),
            ),
          ],
        ),
      ),
    );
    if (action == 'move') {
      await _openRoutineManager();
    } else if (action == 'loose') {
      await _confirmRemoveFromRoutine();
    }
  }

  Future<void> _openRoutineManager() async {
    final routines = await _loadRoutines();
    if (!mounted) return;
    if (routines.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No routines available. Create one first.')),
      );
      return;
    }
    final activity = _currentActivity;
    RoutineModel selected = routines.firstWhere(
      (r) => r.id == _habit.routineId,
      orElse: () => routines.first,
    );
    final habitStart = _habit.startTime != null
        ? TimeOfDay.fromDateTime(_habit.startTime!.toLocal())
        : TimeOfDay.now();
    final habitEnd = _habit.endTime != null
        ? TimeOfDay.fromDateTime(_habit.endTime!.toLocal())
        : _addMinutesToTime(habitStart, 30);
    TimeOfDay start =
        _toTimeOfDay(activity?['start_time'], fallback: habitStart);
    TimeOfDay end = _toTimeOfDay(
      activity?['end_time'],
      fallback: habitEnd,
    );

    final sheetColor =
        _detailIsDark(context) ? const Color(0xFF1E222B) : Colors.white;
    final dropdownColor =
        _detailIsDark(context) ? const Color(0xFF2A303C) : const Color(0xFFF2F4FB);
    final textColor = _detailTextPrimary(context);
    final iconColor = _detailTextSecondary(context);
    final result = await showModalBottomSheet<_RoutineSelection>(
      context: context,
      isScrollControlled: true,
      backgroundColor: sheetColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            Future<void> pickStart() async {
              final picked = await showAppCupertinoTimePicker(
                ctx,
                initialTime: start,
              );
              if (picked != null) {
                setSheetState(() {
                  start = picked;
                  if (_compareTime(end, start) <= 0) {
                    end = _addMinutesToTime(start, 15);
                  }
                });
              }
            }

            Future<void> pickEnd() async {
              final picked = await showAppCupertinoTimePicker(
                ctx,
                initialTime: end,
              );
              if (picked != null && _compareTime(picked, start) > 0) {
                setSheetState(() => end = picked);
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
                top: 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Assign to routine',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButton<RoutineModel>(
                    value: selected,
                    dropdownColor: dropdownColor,
                    isExpanded: true,
                    iconEnabledColor: iconColor,
                    items: routines
                        .map(
                          (r) => DropdownMenuItem(
                            value: r,
                            child: Text(
                              r.name,
                              style: TextStyle(color: textColor),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setSheetState(() => selected = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: AppTimeField(
                          label: 'Start',
                          value: start.format(ctx),
                          onTap: pickStart,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AppTimeField(
                          label: 'End',
                          value: end.format(ctx),
                          onTap: pickEnd,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_compareTime(end, start) <= 0) return;
                        Navigator.of(ctx).pop(
                          _RoutineSelection(
                            routineId: selected.id,
                            start: start,
                            end: end,
                          ),
                        );
                      },
                      child: const Text('Save'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (result != null) {
      await _assignHabitToRoutine(
        routineId: result.routineId,
        start: result.start,
        end: result.end,
      );
    }
  }

  int _compareTime(TimeOfDay a, TimeOfDay b) {
    final ma = a.hour * 60 + a.minute;
    final mb = b.hour * 60 + b.minute;
    if (ma == mb) return 0;
    return ma > mb ? 1 : -1;
  }

  Future<void> _assignHabitToRoutine({
    required String routineId,
    required TimeOfDay start,
    required TimeOfDay end,
  }) async {
    setState(() => _savingRoutineChange = true);
    try {
      if (_habit.routineId != null) {
        await _routineHabitService.removeHabitFromRoutine(
          _habit.routineId!,
          _habit.id,
        );
      }
      final routineHabitId =
          await _routineHabitService.attachHabitToRoutine(
        routineId: routineId,
        habitId: _habit.id,
        title: _habit.name,
        description: _habit.response,
        startIso: _timeToIso(start),
        endIso: _timeToIso(end),
      );
      await Supabase.instance.client
          .from('habits')
          .update({
            'routine_id': routineId,
            'routine_habit_id': routineHabitId,
            'is_loose': false,
            'start_time': _timeToIso(start),
            'end_time': _timeToIso(end),
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', _habit.id);
      if (!mounted) return;
      setState(() {
        _habit = _habit.copyWith(
          routineId: routineId,
          isLooseHabit: false,
          startTime: _timeOfDayToDateTime(start),
          endTime: _timeOfDayToDateTime(end),
          updatedAt: DateTime.now(),
        );
        _savingRoutineChange = false;
        _routineNameFuture = _loadRoutineName();
        _activityFuture = _loadRoutineActivity();
      });
      try {
        context.read<HabitsBloc>().add(LoadHabits());
      } catch (_) {}
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Habit linked to routine')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _savingRoutineChange = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update routine: $e')),
      );
    }
  }

  Future<void> _confirmRemoveFromRoutine() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove from routine?'),
        content: const Text(
          'This habit will become loose and be removed from its routine.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _removeFromRoutine();
    }
  }

  Future<void> _removeFromRoutine() async {
    final routineId = _habit.routineId;
    if (routineId == null) return;
    setState(() => _savingRoutineChange = true);
    try {
      await _routineHabitService.removeHabitFromRoutine(
        routineId,
        _habit.id,
      );
      await Supabase.instance.client
          .from('habits')
          .update({
            'routine_id': null,
            'routine_habit_id': null,
            'is_loose': true,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', _habit.id);
      if (!mounted) return;
      setState(() {
        _habit = _habit.copyWith(
          routineId: null,
          isLooseHabit: true,
          updatedAt: DateTime.now(),
        );
        _currentActivity = null;
        _savingRoutineChange = false;
        _routineNameFuture = _loadRoutineName();
        _activityFuture = _loadRoutineActivity();
      });
      try {
        context.read<HabitsBloc>().add(LoadHabits());
      } catch (_) {}
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Habit removed from routine')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _savingRoutineChange = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to remove habit: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final target = _habit.masteryTarget <= 0 ? 1 : _habit.masteryTarget;
    final progress =
        (_habit.completions / target).clamp(0.0, 1.0).toDouble();
    final background = Theme.of(context).scaffoldBackgroundColor;
    final primaryText = _detailTextPrimary(context);

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        elevation: 0,
        foregroundColor: primaryText,
        title: Text(
          'Habit Details',
          style: TextStyle(color: primaryText, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.swap_horiz, color: primaryText),
            tooltip: 'Manage routine',
            onPressed: _savingRoutineChange ? null : _showRoutineOptions,
          ),
          IconButton(
            icon: Icon(Icons.delete_outline, color: primaryText),
            onPressed: () => _confirmDelete(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _HabitHeroBanner(
            habit: _habit,
            routineFuture: _routineNameFuture,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.local_fire_department,
                  label: 'Day streak',
                  value: '${_habit.streak}',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  icon: Icons.calendar_today_outlined,
                  label: 'Total days',
                  value: '${_habit.completions}',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  icon: Icons.insights,
                  label: 'Success',
                  value: '${(progress * 100).toStringAsFixed(0)}%',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildScheduleCard(context),
          const SizedBox(height: 16),
          _buildDescriptionCard(),
          const SizedBox(height: 16),
          _buildSettingsCard(),
          const SizedBox(height: 16),
          _buildDangerZone(context),
        ],
      ),
    );
  }

  Widget _buildScheduleCard(BuildContext context) {
    return _InfoGroupCard(
      title: 'Schedule',
      action: TextButton(
        onPressed: _savingRoutineChange ? null : _showRoutineOptions,
        child: Text(_habit.routineId == null ? 'Assign' : 'Manage'),
      ),
      children: [
        if (_habit.routineId == null)
          _ScheduleValues(
            startLabel: _formatDateTime(_habit.startTime, context),
            endLabel: _formatDateTime(_habit.endTime, context),
            durationLabel:
                _formatDurationFromDates(_habit.startTime, _habit.endTime),
          )
        else
          FutureBuilder<Map<String, dynamic>?>(
            future: _activityFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Loading routine timing…',
                    style: TextStyle(color: _detailTextSecondary(context)),
                  ),
                );
              }
              final activity = snapshot.data;
              final startIso = activity?['start_time']?.toString();
              final endIso = activity?['end_time']?.toString();
              return _ScheduleValues(
                startLabel: _formatTime(startIso, context),
                endLabel: _formatTime(endIso, context),
                durationLabel: _formatDuration(startIso, endIso),
              );
            },
          ),
      ],
    );
  }

  Widget _buildDescriptionCard() {
    final description = (_habit.response.isEmpty ? _habit.reward : _habit.response) ??
        'Describe what this habit means to you.';
    return _InfoGroupCard(
      title: 'Description',
      children: [
        Builder(
          builder: (context) => Text(
            description,
            style: TextStyle(color: _detailTextSecondary(context)),
          ),
        ),
        const SizedBox(height: 12),
        _InfoRow(label: 'Cue', value: _habit.cue),
        _InfoRow(label: 'Craving', value: _habit.craving),
        _InfoRow(label: 'Response', value: _habit.response),
        _InfoRow(label: 'Reward', value: _habit.reward),
      ],
    );
  }

  Widget _buildSettingsCard() {
    return _SettingsPanel(
      notificationsEnabled: _notificationsEnabled,
      onToggleReminders: _toggleReminder,
    );
  }

  Widget _buildDangerZone(BuildContext context) {
    return _DangerZoneCard(onDelete: () => _confirmDelete(context));
  }

}

class _HabitHeroCard extends StatelessWidget {
  final String name;
  final String? cue;
  final String progressText;
  final String start;
  final String end;
  final String duration;
  final double completionPercent;
  final String? mood;

  const _HabitHeroCard({
    required this.name,
    required this.cue,
    required this.progressText,
    required this.start,
    required this.end,
    required this.duration,
    required this.completionPercent,
    required this.mood,
  });

  List<Color> _colorsForMood() {
    switch (mood?.toLowerCase()) {
      case 'good':
        return const [Color(0xFF2E8644), Color(0xFF1B4725)];
      case 'bad':
        return const [Color(0xFF781F2A), Color(0xFF3F0F14)];
      default:
        return const [Color(0xFF5E5CE6), Color(0xFFAF52DE)];
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = _colorsForMood();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.last.withOpacity(0.25),
            blurRadius: 20,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if ((cue ?? '').isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          cue!,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Icon(
                Icons.check_circle,
                color: Colors.white.withOpacity(0.6),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _StatChip(label: 'Start', value: start),
              _StatChip(label: 'End', value: end),
              _StatChip(label: 'Duration', value: duration),
              _StatChip(label: 'Progress', value: progressText),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: completionPercent,
              minHeight: 10,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;

  const _StatChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final isDark = _detailIsDark(context);
    final bg = isDark ? Colors.white.withOpacity(0.2) : const Color(0xFFECEFFF);
    final labelColor =
        isDark ? Colors.white70 : const Color(0xFF5E6378);
    final valueColor =
        isDark ? Colors.white : const Color(0xFF111526);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: bg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: labelColor,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value.isEmpty ? '—' : value,
            style: TextStyle(
              color: valueColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _HabitHeroBanner extends StatelessWidget {
  final Habit habit;
  final Future<String?> routineFuture;

  const _HabitHeroBanner({
    required this.habit,
    required this.routineFuture,
  });

  @override
  Widget build(BuildContext context) {
    final baseLabel = habit.startTime != null
        ? 'Daily at ${TimeOfDay.fromDateTime(habit.startTime!.toLocal()).format(context)}'
        : 'Flexible schedule';
    return FutureBuilder<String?>(
      future: routineFuture,
      builder: (context, snapshot) {
        final routineLabel =
            habit.isLooseHabit ? 'Loose habit' : (snapshot.data ?? 'Routine habit');
        final borderColor =
            _detailIsDark(context) ? Colors.white12 : const Color(0xFFE0E5F5);
        final gradient = _detailIsDark(context)
            ? const [Color(0xFF2F3145), Color(0xFF12131D)]
            : const [Color(0xFFE2E6FF), Color(0xFFD0D5F7)];
        final titleColor = _detailIsDark(context)
            ? Colors.white
            : const Color(0xFF111526);
        final subtitleColor = _detailIsDark(context)
            ? Colors.white70
            : const Color(0xFF5F6680);
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: LinearGradient(
              colors: gradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(color: borderColor),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 24,
                offset: const Offset(0, 18),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(routineLabel, style: TextStyle(color: subtitleColor)),
              const SizedBox(height: 8),
              Text(
                habit.name,
                style: TextStyle(
                  color: titleColor,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(baseLabel, style: TextStyle(color: subtitleColor)),
            ],
          ),
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final cardColor = _detailCardColor(context);
    final borderColor = _detailBorderColor(context);
    final primary = _detailTextPrimary(context);
    final secondary = _detailTextSecondary(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: cardColor,
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: secondary, size: 18),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              color: primary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(color: secondary)),
        ],
      ),
    );
  }
}

class _ScheduleValues extends StatelessWidget {
  final String startLabel;
  final String endLabel;
  final String durationLabel;

  const _ScheduleValues({
    required this.startLabel,
    required this.endLabel,
    required this.durationLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _ScheduleChip(label: 'Start', value: startLabel)),
        const SizedBox(width: 12),
        Expanded(child: _ScheduleChip(label: 'End', value: endLabel)),
        const SizedBox(width: 12),
        Expanded(child: _ScheduleChip(label: 'Duration', value: durationLabel)),
      ],
    );
  }
}

class _ScheduleChip extends StatelessWidget {
  final String label;
  final String value;

  const _ScheduleChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final cardColor = _detailCardColor(context);
    final borderColor = _detailBorderColor(context);
    final primary = _detailTextPrimary(context);
    final secondary = _detailTextSecondary(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: cardColor,
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: secondary, fontSize: 12)),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoGroupCard extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final Widget? action;

  const _InfoGroupCard({
    required this.title,
    required this.children,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final cardColor = _detailCardColor(context);
    final borderColor = _detailBorderColor(context);
    final primary = _detailTextPrimary(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: cardColor,
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
              if (action != null) action!,
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String? value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final display = (value ?? '').isEmpty ? '—' : value!;
    final primary = _detailTextPrimary(context);
    final secondary = _detailTextSecondary(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(
                color: secondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              display,
              style: TextStyle(color: primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsPanel extends StatelessWidget {
  final bool notificationsEnabled;
  final ValueChanged<bool> onToggleReminders;

  const _SettingsPanel({
    required this.notificationsEnabled,
    required this.onToggleReminders,
  });

  @override
  Widget build(BuildContext context) {
    final primary = _detailTextPrimary(context);
    final secondary = _detailTextSecondary(context);
    return _InfoGroupCard(
      title: 'Settings',
      children: [
        SwitchListTile.adaptive(
          activeColor: Theme.of(context).colorScheme.primary,
          contentPadding: EdgeInsets.zero,
          title: Text(
            'Reminders',
            style: TextStyle(color: primary, fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            'Get notified when it’s time for this habit.',
            style: TextStyle(color: secondary),
          ),
          value: notificationsEnabled,
          onChanged: onToggleReminders,
        ),
      ],
    );
  }
}

class _DangerZoneCard extends StatelessWidget {
  final VoidCallback onDelete;

  const _DangerZoneCard({required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final isDark = _detailIsDark(context);
    final primary = isDark ? Colors.white : const Color(0xFF2B1418);
    final secondary = isDark ? Colors.white70 : const Color(0xFF5C0F18);
    final background = isDark ? const Color(0xFF2B1418) : const Color(0xFFFFE8E6);
    final borderColor = isDark
        ? const Color(0xFFFF453A)
        : const Color(0xFFFFB3AB);
    final buttonBg = const Color(0xFFFF453A);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: background,
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Danger zone',
            style: TextStyle(
              color: primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Deleting this habit removes its history permanently.',
            style: TextStyle(color: secondary),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: buttonBg,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Delete habit'),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoutineSelection {
  final String routineId;
  final TimeOfDay start;
  final TimeOfDay end;
  const _RoutineSelection({
    required this.routineId,
    required this.start,
    required this.end,
  });
}
