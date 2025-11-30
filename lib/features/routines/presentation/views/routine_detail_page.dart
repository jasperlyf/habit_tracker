import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/routine_bloc.dart';
import '../bloc/routine_state.dart';
import '../bloc/routine_event.dart';
import '../../data/models/routine_model.dart';
import '../../data/supabase_routine_habit_service.dart';
import 'package:uuid/uuid.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:habit_tracker/features/home/presentation/bloc/habits_bloc.dart';
import 'package:habit_tracker/features/home/presentation/bloc/habits_event.dart';
import 'package:habit_tracker/core/widgets/app_pickers.dart';
import 'update_routine_page.dart';
import 'activity_detail_page.dart';

class RoutineDetailPage extends StatefulWidget {
  final String routineId;
  const RoutineDetailPage({super.key, required this.routineId});

  @override
  State<RoutineDetailPage> createState() => _RoutineDetailPageState();
}

class _RoutineDetailPageState extends State<RoutineDetailPage> {
  List<Map<String, dynamic>> _activities = [];
  bool _activitiesInitialized = false;
  bool _loadingActivities = false;
  String? _pendingName;
  String? _pendingDescription;
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _habitService = SupabaseRoutineHabitService();
  final _uuid = const Uuid();

  String _timeToIso(TimeOfDay t) {
    final now = DateTime.now();
    final dt = DateTime(now.year, now.month, now.day, t.hour, t.minute);
    return dt.toUtc().toIso8601String();
  }

  void _openEdit(BuildContext context) {
    final bloc = context.read<RoutineBloc>();
    final state = bloc.state;
    if (state is RoutineLoaded) {
      final routine = state.routines
          .where((r) => r.id == widget.routineId)
          .cast<RoutineModel?>()
          .firstWhere((r) => r != null, orElse: () => null);
      if (routine != null) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => BlocProvider.value(
              value: bloc,
              child: UpdateRoutinePage(routine: routine),
            ),
          ),
        );
      }
    }
  }

  TimeOfDay _addMinutes(TimeOfDay t, int minutes) {
    final total = t.hour * 60 + t.minute + minutes;
    final h = (total ~/ 60) % 24;
    final m = total % 60;
    return TimeOfDay(hour: h, minute: m);
  }

  int _diffMinutes(TimeOfDay start, TimeOfDay end) {
    final s = start.hour * 60 + start.minute;
    final e = end.hour * 60 + end.minute;
    final diff = e - s;
    return diff > 0 ? diff : 5;
  }

  String _formatTime(dynamic val, BuildContext context) {
    final t = _parseTime(val);
    if (t == null) return '--';
    return t.format(context);
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete routine?'),
        content: const Text(
          'This will delete the routine and unlink its activities.',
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
      context.read<RoutineBloc>().add(DeleteRoutineEvent(widget.routineId));
      if (mounted) Navigator.of(context).pop();
    }
  }

  int _totalMinutes() {
    int total = 0;
    for (final a in _activities) {
      final minutes = a['minutes'];
      if (minutes is num) {
        total += minutes.toInt();
        continue;
      }
      final start = _parseTime(a['start_time']);
      final end = _parseTime(a['end_time']);
      if (start != null && end != null) {
        final startMin = start.hour * 60 + start.minute;
        final endMin = end.hour * 60 + end.minute;
        final diff = endMin - startMin;
        if (diff > 0) total += diff;
      }
    }
    return total;
  }

  void _sortActivitiesByStart(List<Map<String, dynamic>> list) {
    list.sort((a, b) {
      final ta = _parseTime(a['start_time']);
      final tb = _parseTime(b['start_time']);
      if (ta == null && tb == null) return 0;
      if (ta == null) return 1;
      if (tb == null) return -1;
      final ma = ta.hour * 60 + ta.minute;
      final mb = tb.hour * 60 + tb.minute;
      return ma.compareTo(mb);
    });
  }

  String _earliestStart(BuildContext context) {
    TimeOfDay? earliest;
    for (final a in _activities) {
      final t = _parseTime(a['start_time']);
      if (t == null) continue;
      if (earliest == null ||
          (t.hour * 60 + t.minute) < (earliest.hour * 60 + earliest.minute)) {
        earliest = t;
      }
    }
    if (earliest == null) return '--';
    return earliest.format(context);
  }

  String _latestEnd(BuildContext context) {
    TimeOfDay? latest;
    for (final a in _activities) {
      final t = _parseTime(a['end_time']);
      if (t == null) continue;
      if (latest == null ||
          (t.hour * 60 + t.minute) > (latest.hour * 60 + latest.minute)) {
        latest = t;
      }
    }
    if (latest == null) return '--';
    return latest.format(context);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _addActivity(BuildContext context, RoutineModel routine) async {
    final nameCtrl = TextEditingController();

    // Default start from last activity end time; otherwise now.
    final lastEnd =
        _parseTime(_activities.isNotEmpty ? _activities.last['end_time'] : null);
    TimeOfDay start = lastEnd != null ? _addMinutes(lastEnd, 1) : TimeOfDay.now();
    TimeOfDay end = _addMinutes(start, 5);

    final descCtrl = TextEditingController();
    String moodSelection = 'neutral';
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF2F2F3C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
                left: 16,
                right: 16,
                top: 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Create Activity',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  CupertinoTextField(
                    controller: nameCtrl,
                    padding: const EdgeInsets.all(12),
                    style: const TextStyle(color: Colors.white),
                    placeholder: 'Activity name',
                    placeholderStyle:
                        const TextStyle(color: Colors.white54),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2C2F3A),
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  const SizedBox(height: 12),
                  CupertinoTextField(
                    controller: descCtrl,
                    padding: const EdgeInsets.all(12),
                    style: const TextStyle(color: Colors.white),
                    placeholder: 'Description (optional)',
                    placeholderStyle:
                        const TextStyle(color: Colors.white54),
                    maxLines: 3,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2C2F3A),
                      borderRadius: BorderRadius.circular(14),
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
                                  end = _addMinutes(start, 5);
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
                            if (picked != null) {
                              setSheetState(() {
                                if (_isAfter(picked, start)) {
                                  end = picked;
                                }
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Activity type',
                    style: TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  CupertinoSegmentedControl<String>(
                    selectedColor: const Color(0xFF0A84FF),
                    unselectedColor: const Color(0xFF2C2F3A),
                    borderColor: Colors.white30,
                    groupValue: moodSelection,
                    onValueChanged: (value) =>
                        setSheetState(() => moodSelection = value),
                    children: const {
                      'good': Padding(
                        padding: EdgeInsets.symmetric(vertical: 6),
                        child: Text('Good'),
                      ),
                      'neutral': Padding(
                        padding: EdgeInsets.symmetric(vertical: 6),
                        child: Text('Neutral'),
                      ),
                      'bad': Padding(
                        padding: EdgeInsets.symmetric(vertical: 6),
                        child: Text('Bad'),
                      ),
                    },
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      onPressed: () {
                        final title = nameCtrl.text.trim();
                        if (title.isEmpty) return;
                        final mins = _diffMinutes(start, end);
                        Navigator.of(ctx).pop({
                          'title': title,
                          'minutes': mins,
                          'start': start,
                          'end': end,
                          'description': descCtrl.text.trim(),
                          'mood': _moodStringToBool(moodSelection),
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF49526B),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Add'),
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
      final title = result['title'] as String;
      final minutes = result['minutes'] as int;
      final startResult = result['start'] as TimeOfDay;
      final endResult = result['end'] as TimeOfDay;
      final description = (result['description'] as String?)?.trim() ?? '';
      final updated = List<Map<String, dynamic>>.from(_activities)
        ..add({
          'id': _uuid.v4(),
          'habitId': null,
          'name': title,
          'description': description,
          'minutes': minutes,
          'start_time': _timeToIso(startResult),
          'end_time': _timeToIso(endResult),
          'isGood': result['mood'] as bool?,
          'workOn': false,
          'position': _activities.length + 1,
        });
      await _save(routine, updated);
      return;
    }
  }

  bool _isAfter(TimeOfDay a, TimeOfDay b) {
    final aMinutes = a.hour * 60 + a.minute;
    final bMinutes = b.hour * 60 + b.minute;
    return aMinutes > bMinutes;
  }

  bool? _moodStringToBool(String value) {
    switch (value) {
      case 'good':
        return true;
      case 'bad':
        return false;
      default:
        return null;
    }
  }

  Future<void> _openActivityDetail(
    BuildContext context,
    RoutineModel routine,
    int index,
  ) async {
    final activity = Map<String, dynamic>.from(_activities[index]);
    final prev = index > 0 ? Map<String, dynamic>.from(_activities[index - 1]) : null;
    final next =
        index < _activities.length - 1 ? Map<String, dynamic>.from(_activities[index + 1]) : null;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ActivityDetailPage(
          activity: activity,
          previousActivity: prev,
          nextActivity: next,
          onDelete: () async {
            Navigator.of(context).pop();
            final updated = List<Map<String, dynamic>>.from(_activities)
              ..removeAt(index);
            await _save(routine, updated);
          },
          onToggleMood: (value) async {
            await _setActivityMood(routine, index, value);
          },
          onToggleWorkOn: (value) async {
            await _setActivityWorkOn(routine, index, value);
          },
          onUpdateInfo: (name, description, start, end) async {
            await _updateActivityInfo(
              routine,
              index,
              name: name,
              description: description,
              start: start,
              end: end,
            );
          },
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _recalculateTimeline(
    List<Map<String, dynamic>> list,
    TimeOfDay baseStart,
  ) {
    final recalculated = <Map<String, dynamic>>[];
    TimeOfDay currentStart = baseStart;
    for (final activity in list) {
      final duration = _activityDurationMinutes(activity);
      final newEnd = _addMinutes(currentStart, duration);
      recalculated.add({
        ...activity,
        'start_time': _timeToIso(currentStart),
        'end_time': _timeToIso(newEnd),
        'minutes': duration,
      });
      currentStart = newEnd;
    }
    return recalculated;
  }

  int _activityDurationMinutes(Map<String, dynamic> activity) {
    final rawMinutes = activity['minutes'];
    if (rawMinutes is num && rawMinutes > 0) {
      return rawMinutes.toInt();
    }
    final start = _parseTime(activity['start_time']);
    final end = _parseTime(activity['end_time']);
    if (start != null && end != null) {
      final startMin = start.hour * 60 + start.minute;
      final endMin = end.hour * 60 + end.minute;
      final diff = endMin - startMin;
      if (diff > 0) return diff;
    }
    return 15;
  }

  Future<void> _toggleWorkOn(RoutineModel routine, int index) async {
    final updated = List<Map<String, dynamic>>.from(_activities);
    final current = Map<String, dynamic>.from(updated[index]);
    final next = !(current['workOn'] == true);
    await _setActivityWorkOn(routine, index, next, base: updated);
  }

  Future<void> _setActivityWorkOn(
    RoutineModel routine,
    int index,
    bool value, {
    List<Map<String, dynamic>>? base,
  }) async {
    final updated = base ?? List<Map<String, dynamic>>.from(_activities);
    final current = Map<String, dynamic>.from(updated[index]);
    updated[index] = {
      ...current,
      'workOn': value,
      'isConvertibleToHabit': value,
      'is_convertible_to_habit': value,
    };
    await _save(routine, updated);
  }

  Future<void> _setActivityMood(
    RoutineModel routine,
    int index,
    bool? value,
  ) async {
    final updated = List<Map<String, dynamic>>.from(_activities);
    final current = Map<String, dynamic>.from(updated[index]);
    updated[index] = {
      ...current,
      'isGood': value,
    };
    await _save(routine, updated);
  }

  Future<void> _updateActivityInfo(
    RoutineModel routine,
    int index, {
    required String name,
    required String description,
    required TimeOfDay start,
    required TimeOfDay end,
  }) async {
    final updated = List<Map<String, dynamic>>.from(_activities);
    final current = Map<String, dynamic>.from(updated[index]);
    updated[index] = {
      ...current,
      'name': name,
      'description': description,
      'start_time': _timeToIso(start),
      'end_time': _timeToIso(end),
    };
    await _save(routine, updated);
  }

  Future<void> _editActivity(
    BuildContext context,
    RoutineModel routine,
    int index,
  ) async {
    final activity = Map<String, dynamic>.from(_activities[index]);
    TimeOfDay start = _parseTime(activity['start_time']) ?? TimeOfDay.now();
    final actMinutes = (activity['minutes'] ?? 15) as num;
    TimeOfDay end = _parseTime(activity['end_time']) ??
        TimeOfDay(
          hour: start.hour,
          minute: (start.minute + actMinutes.toInt()) % 60,
        );
    bool isGood = activity['isGood'] as bool? ?? true;
    bool workOn = activity['workOn'] as bool? ?? false;

    Future<TimeOfDay?> pick(TimeOfDay initial) =>
        showAppCupertinoTimePicker(context, initialTime: initial);

    await showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F1114),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
                left: 16,
                right: 16,
                top: 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: AppTimeField(
                          label: 'Start',
                          value: start.format(ctx),
                          onTap: () async {
                            final picked = await pick(start);
                            if (picked != null) {
                              setSheetState(() {
                                start = picked;
                                if (!_isAfter(end, start)) {
                                  end = _addMinutes(start, 5);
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
                            final picked = await pick(end);
                            if (picked != null) {
                              setSheetState(() {
                                if (_isAfter(picked, start)) {
                                  end = picked;
                                }
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ChoiceChip(
                        label: const Text('Good'),
                        selected: isGood,
                        onSelected: (_) => setSheetState(() => isGood = true),
                      ),
                      ChoiceChip(
                        label: const Text('Bad'),
                        selected: !isGood,
                        onSelected: (_) => setSheetState(() => isGood = false),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    value: workOn,
                    onChanged: (v) => setSheetState(() => workOn = v ?? false),
                    title: const Text(
                      'Work on this habit',
                      style: TextStyle(color: Colors.white),
                    ),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      onPressed: () async {
                        Navigator.of(ctx).pop();
                        final updated =
                            List<Map<String, dynamic>>.from(_activities);
                        updated[index] = {
                          ...updated[index],
                          'start_time': _timeToIso(start),
                          'end_time': _timeToIso(end),
                          'isGood': isGood,
                          'workOn': workOn,
                        };
                        await _save(routine, updated);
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
  }

  TimeOfDay? _parseTime(dynamic value) {
    if (value is String && value.contains(':')) {
      try {
        final dt = DateTime.parse(value).toLocal();
        return TimeOfDay(hour: dt.hour, minute: dt.minute);
      } catch (_) {
        final parts = value.split(':');
        final hour = int.tryParse(parts[0]);
        final minute = int.tryParse(parts[1].substring(0, 2));
        if (hour != null && minute != null) {
          return TimeOfDay(hour: hour, minute: minute);
        }
      }
    }
    return null;
  }

  Future<void> _save(
    RoutineModel routine,
    List<Map<String, dynamic>> activities,
  ) async {
    final previousHabitIds = _activities
        .map((a) => a['habitId']?.toString())
        .whereType<String>()
        .toSet();
    final normalized = List<Map<String, dynamic>>.from(activities);
    final habitsToRemove = <String>[];
    _sortActivitiesByStart(normalized);
    for (var i = 0; i < normalized.length; i++) {
      final workOn = normalized[i]['workOn'] == true ||
          normalized[i]['isConvertibleToHabit'] == true ||
          normalized[i]['is_convertible_to_habit'] == true;
      final existingHabitId = normalized[i]['habitId']?.toString();
      if (!workOn && existingHabitId != null && existingHabitId.isNotEmpty) {
        habitsToRemove.add(existingHabitId);
      }
      normalized[i] = {
        ...normalized[i],
        'habitId': workOn ? existingHabitId : null,
        'isConvertibleToHabit': workOn,
        'is_convertible_to_habit': workOn,
        'workOn': workOn,
        'position': i + 1,
      };
    }
    setState(() {
      _activities = normalized;
    });
    final updated = routine.copyWith(activities: normalized);
    context.read<RoutineBloc>().add(UpdateRoutineEvent(updated));
    if (habitsToRemove.isNotEmpty) {
      await _deleteHabits(habitsToRemove);
    }
    await _habitService.replaceActivities(
      routineId: routine.id,
      activities: normalized,
    );
    // Unlink any removed habits so they become loose habits.
    final currentHabitIds = normalized
        .map((a) => a['habitId']?.toString())
        .whereType<String>()
        .toSet();
    final removedHabitIds =
        previousHabitIds.difference(currentHabitIds).toList(growable: false);
    await _unlinkRemovedHabits(removedHabitIds);

    // Refresh habits list so newly-converted activities show immediately.
    try {
      context.read<HabitsBloc>().add(LoadHabits());
    } catch (_) {
      // HabitsBloc not available in this context; ignore.
    }
  }

  Future<void> _deleteHabits(List<String> habitIds) async {
    if (habitIds.isEmpty) return;
    try {
      await Supabase.instance.client
          .from('habits')
          .delete()
          .filter(
            'id',
            'in',
            '(${habitIds.map((id) => '"$id"').join(',')})',
          );
    } catch (_) {
      // ignore delete errors to keep UI responsive
    }
  }

  Future<void> _unlinkRemovedHabits(List<String> habitIds) async {
    if (habitIds.isEmpty) return;
    try {
      await Supabase.instance.client
          .from('habits')
          .update({
            'routine_id': null,
            'routine_habit_id': null,
            'is_loose': true,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .filter(
            'id',
            'in',
            '(${habitIds.map((id) => '"$id"').join(',')})',
          );
    } catch (_) {
      // ignore unlink errors to keep UI responsive
    }
  }

  Future<void> _loadActivities(String routineId) async {
    final fetched = await _habitService.fetchActivities(routineId);
    _sortActivitiesByStart(fetched);
    if (!mounted) return;
    setState(() {
      _activities = fetched;
      _activitiesInitialized = true;
      _loadingActivities = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1114),
      appBar: AppBar(
        title: const Text('Routine Details'),
        backgroundColor: const Color(0xFF0F1114),
        surfaceTintColor: const Color(0xFF0F1114),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () => _openEdit(context),
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: () => _confirmDelete(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          final bloc = context.read<RoutineBloc>();
          final state = bloc.state;
          if (state is RoutineLoaded) {
            final maybe = state.routines
                .where((r) => r.id == widget.routineId)
                .cast<RoutineModel?>()
                .firstWhere((r) => r != null, orElse: () => null);
            if (maybe != null) {
              _addActivity(context, maybe);
            }
          }
        },
        child: const Icon(Icons.add),
      ),
      body: BlocBuilder<RoutineBloc, RoutineState>(
        builder: (context, state) {
          if (state is RoutineLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is RoutineError) {
            return Center(
              child: Text(
                'Error: ${state.message}',
                style: const TextStyle(color: Colors.white),
              ),
            );
          }
          if (state is RoutineLoaded) {
            final routine = state.routines
                .where((r) => r.id == widget.routineId)
                .cast<RoutineModel?>()
                .firstWhere((r) => r != null, orElse: () => null);
            if (routine == null) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Routine not found',
                      style: TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Back'),
                    ),
                  ],
                ),
              );
            }
            if (!_activitiesInitialized && !_loadingActivities) {
              _loadingActivities = true;
              _loadActivities(routine.id);
              _pendingName = routine.name;
              _pendingDescription = routine.description;
            }

            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    routine.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    routine.description ?? 'No description',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Start',
                            style: TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            _earliestStart(context),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'End',
                            style: TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            _latestEnd(context),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Total time',
                            style: TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '${_totalMinutes()} min',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Activities',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Total activities: ${_activities.length}',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: _activities.isEmpty
                        ? (_loadingActivities
                            ? const Center(
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                ),
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text(
                                    'No activities yet',
                                    style: TextStyle(color: Colors.white70),
                                  ),
                                  const SizedBox(height: 12),
                                  ElevatedButton.icon(
                                    icon: const Icon(Icons.add),
                                    label: const Text('Add your first activity'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF49526B),
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    onPressed: () => _addActivity(context, routine),
                                  ),
                                ],
                              ))
                        : ReorderableListView.builder(
                            itemCount: _activities.length,
                            onReorder: (oldIndex, newIndex) async {
                              if (_activities.isEmpty) return;
                              final baseStart =
                                  _parseTime(_activities.first['start_time']) ??
                                      TimeOfDay.now();
                              setState(() {
                                if (newIndex > oldIndex) newIndex -= 1;
                                final item = _activities.removeAt(oldIndex);
                                _activities.insert(newIndex, item);
                                _activities =
                                    _recalculateTimeline(_activities, baseStart);
                              });
                              await _save(routine, _activities);
                            },
                            itemBuilder: (context, index) {
                              final activity = _activities[index];
                              final mood = activity['isGood'];
                              final bool? isGood = mood is bool ? mood : null;
                              Color cardColor;
                              Color borderColor;
                              if (isGood == true) {
                                cardColor = Colors.green.withOpacity(0.12);
                                borderColor = Colors.green.withOpacity(0.4);
                              } else if (isGood == false) {
                                cardColor = Colors.red.withOpacity(0.12);
                                borderColor = Colors.red.withOpacity(0.4);
                              } else {
                                cardColor = const Color(0xFF1B1E23);
                                borderColor = Colors.white12;
                              }
                              return Card(
                                key: ValueKey(activity['id']),
                                color: cardColor,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: BorderSide(color: borderColor),
                                ),
                                child: ListTile(
                                  onTap: () => _openActivityDetail(
                                    context,
                                    routine,
                                    index,
                                  ),
                                  leading: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        _formatTime(
                                            activity['start_time'], context),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _formatTime(
                                            activity['end_time'], context),
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                  title: Text(
                                    activity['name']?.toString() ??
                                        activity['title']?.toString() ??
                                        '',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: null,
                                  trailing: IconButton(
                                    icon: const Icon(
                                      Icons.close,
                                      color: Colors.white,
                                    ),
                                    onPressed: () async {
                                      final updated =
                                          List<Map<String, dynamic>>.from(
                                            _activities,
                                          )..removeAt(index);
                                      await _save(routine, updated);
                                    },
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
