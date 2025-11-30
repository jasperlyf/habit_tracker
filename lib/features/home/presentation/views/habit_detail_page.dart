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
  late bool _isFocused;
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
    _isFocused = _habit.isFocused;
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

  Future<void> _toggleFocus(BuildContext context) async {
    context.read<HabitsBloc>().add(ToggleFocus(_habit.id));
    if (mounted) {
      setState(() {
        _isFocused = !_isFocused;
        _habit = _habit.copyWith(isFocused: _isFocused);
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

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: Colors.white70,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _routineRow() {
    final routineId = _habit.routineId;
    if (routineId == null) {
      return _row('Routine', 'Loose habit');
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(
            width: 110,
            child: Text(
              'Routine',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Colors.white70,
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
                  style: const TextStyle(color: Colors.white),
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
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Text(
              'Loading schedule…',
              style: TextStyle(color: Colors.white54),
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
            _row('Start time', startText),
            _row('End time', endText),
            _row('Total time', durationText),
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
        _row('Start time', _formatDateTime(start, context)),
        _row('End time', _formatDateTime(end, context)),
        _row('Total time', duration),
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
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF1E222B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.swap_horiz, color: Colors.white),
              title: const Text('Move to another routine',
                  style: TextStyle(color: Colors.white)),
              onTap: () => Navigator.of(ctx).pop('move'),
            ),
            ListTile(
              leading:
                  const Icon(Icons.remove_circle_outline, color: Colors.white),
              title: const Text('Make loose habit',
                  style: TextStyle(color: Colors.white)),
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

    final result = await showModalBottomSheet<_RoutineSelection>(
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
                  const Text(
                    'Assign to routine',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButton<RoutineModel>(
                    value: selected,
                    dropdownColor: const Color(0xFF2A303C),
                    isExpanded: true,
                    iconEnabledColor: Colors.white70,
                    items: routines
                        .map(
                          (r) => DropdownMenuItem(
                            value: r,
                            child: Text(
                              r.name,
                              style: const TextStyle(color: Colors.white),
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
    final progressText =
        '${((progress) * 100).toStringAsFixed(0)}% (${_habit.completions}/$target)';

    return Scaffold(
      backgroundColor: const Color(0xFF0F1114),
      appBar: AppBar(
        title: Text(_habit.name),
        backgroundColor: const Color(0xFF0F1114),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(_isFocused ? Icons.star : Icons.star_border),
            onPressed: () => _toggleFocus(context),
          ),
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: _savingRoutineChange ? null : _showRoutineOptions,
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: () => _confirmDelete(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              color: const Color(0xFF1E222B),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Progress',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 12,
                        backgroundColor: Colors.white12,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFF4CAF50),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      progressText,
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 12),
                    _row('Name', _habit.name),
                    _row('Cue', _habit.cue),
                    _row('Craving', _habit.craving),
                    _row('Response', _habit.response),
                    _row('Reward', _habit.reward),
                    _row(
                      'Mood',
                      _habit.mood == null
                          ? 'Neutral'
                          : _habit.mood![0].toUpperCase() +
                              _habit.mood!.substring(1),
                    ),
                    if (_habit.routineId == null)
                      _habitTimingSection(context),
                    _routineRow(),
                    _routineTimingSection(context),
                    _row(
                      'Progress',
                      '${_habit.completions}/${_habit.masteryTarget}',
                    ),
                    _row(
                      'Focused',
                      _isFocused ? 'Yes' : 'No',
                    ),
                    _row(
                      'Created',
                      _habit.createdAt.toLocal().toString(),
                    ),
                    _row(
                      'Updated',
                      _habit.updatedAt.toLocal().toString(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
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
