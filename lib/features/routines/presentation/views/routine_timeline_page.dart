import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:habit_tracker/features/routines/data/models/routine_model.dart';
import 'package:habit_tracker/features/routines/data/supabase_routine_habit_service.dart';
import 'package:habit_tracker/features/routines/presentation/views/routine_detail_page.dart';
import '../bloc/routine_bloc.dart';

class RoutineTimelinePage extends StatefulWidget {
  final List<RoutineModel> routines;

  const RoutineTimelinePage({super.key, required this.routines});

  @override
  State<RoutineTimelinePage> createState() => _RoutineTimelinePageState();
}

class _RoutineTimelinePageState extends State<RoutineTimelinePage> {
  final _habitService = SupabaseRoutineHabitService();
  late Future<void> _loadFuture;
  final List<_RoutineActivity> _activities = [];
  List<_TimelineEntry> _entries = [];
  int _viewIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadFuture = _loadActivities();
  }

  Future<void> _loadActivities() async {
    final now = DateTime.now();
    final defaultStart = DateTime(now.year, now.month, now.day, 12, 0);
    final loaded = <_RoutineActivity>[];
    for (final routine in widget.routines) {
      final activities = await _habitService.fetchActivities(routine.id);
      if (activities.isEmpty) continue;
      for (final activity in activities) {
        final start = _parseTime(activity['start_time']) ?? defaultStart;
        final end =
            _parseTime(activity['end_time']) ?? start.add(const Duration(minutes: 30));
        loaded.add(
          _RoutineActivity(
            routineId: routine.id,
            routineName: routine.name,
            activityName:
                activity['name']?.toString() ?? activity['title']?.toString() ?? 'Activity',
            start: start,
            end: end,
          ),
        );
      }
    }
    if (!mounted) return;
    setState(() {
      _activities
        ..clear()
        ..addAll(loaded);
      _entries = _buildEntriesForView(_viewIndex);
    });
  }

  DateTime? _parseTime(dynamic raw) {
    if (raw == null) return null;
    try {
      return DateTime.parse(raw.toString()).toLocal();
    } catch (_) {
      return null;
    }
  }

  List<_TimelineEntry> _buildEntriesForView(int view) {
    if (_activities.isEmpty) return [];
    final now = DateTime.now();
    if (view == 2) {
      final startOfWeek =
          DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
      final results = <_TimelineEntry>[];
      for (var day = 0; day < 7; day++) {
        final dayStart = startOfWeek.add(Duration(days: day));
        for (final act in _activities) {
          final start = DateTime(
            dayStart.year,
            dayStart.month,
            dayStart.day,
            act.start.hour,
            act.start.minute,
          );
          final end = start.add(act.end.difference(act.start));
          results.add(
            _TimelineEntry(
              routineId: act.routineId,
              routineName: act.routineName,
              activityName: act.activityName,
              start: start,
              end: end,
            ),
          );
        }
      }
      results.sort((a, b) => a.start.compareTo(b.start));
      return results;
    }
    final dayStart = DateTime(now.year, now.month, now.day + view);
    final dayEntries = _activities
        .map(
          (act) => _TimelineEntry(
            routineId: act.routineId,
            routineName: act.routineName,
            activityName: act.activityName,
            start: DateTime(
              dayStart.year,
              dayStart.month,
              dayStart.day,
              act.start.hour,
              act.start.minute,
            ),
            end: DateTime(
              dayStart.year,
              dayStart.month,
              dayStart.day,
              act.end.hour,
              act.end.minute,
            ),
          ),
        )
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    return dayEntries;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1114),
      appBar: AppBar(
        title: const Text('Full Day Timeline'),
        backgroundColor: const Color(0xFF0F1114),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: FutureBuilder<void>(
        future: _loadFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.white),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: CupertinoSegmentedControl<int>(
                  padding: const EdgeInsets.all(4),
                  groupValue: _viewIndex,
                  children: const {
                    0: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: Text('Today'),
                    ),
                    1: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: Text('Tomorrow'),
                    ),
                    2: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: Text('Week'),
                    ),
                  },
                  onValueChanged: (value) {
                    setState(() {
                      _viewIndex = value;
                      _entries = _buildEntriesForView(value);
                    });
                  },
                ),
              ),
              _RoutineLegend(routines: widget.routines),
              const SizedBox(height: 8),
              Expanded(
                child: _viewIndex == 2
                    ? _WeekView(entries: _entries)
                    : _DayTimeline(
                        entries: _entries,
                        showCurrentTime: _viewIndex == 0,
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RoutineActivity {
  final String routineId;
  final String routineName;
  final String activityName;
  final DateTime start;
  final DateTime end;

  _RoutineActivity({
    required this.routineId,
    required this.routineName,
    required this.activityName,
    required this.start,
    required this.end,
  });
}

class _TimelineEntry {
  final String routineId;
  final String routineName;
  final String activityName;
  final DateTime start;
  final DateTime end;

  _TimelineEntry({
    required this.routineId,
    required this.routineName,
    required this.activityName,
    required this.start,
    required this.end,
  });
}

class _DayTimeline extends StatelessWidget {
  final List<_TimelineEntry> entries;
  final bool showCurrentTime;

  const _DayTimeline({required this.entries, required this.showCurrentTime});

  @override
  Widget build(BuildContext context) {
    final buckets = <int, List<_TimelineEntry>>{};
    for (final entry in entries) {
      final hour = entry.start.hour;
      buckets.putIfAbsent(hour, () => []).add(entry);
    }
    final now = DateTime.now();
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: 24,
      itemBuilder: (context, index) {
        final hourEntries = buckets[index] ?? [];
        final isCurrentHour = showCurrentTime && now.hour == index;
        final minuteFraction = now.minute / 60;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 60,
                child: Text(
                  _formatHour(index),
                  style: const TextStyle(
                    color: Colors.white60,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Expanded(
                child: Stack(
                  children: [
                    hourEntries.isEmpty
                        ? Container(
                            height: 20,
                            decoration: BoxDecoration(
                              color: Colors.white12,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          )
                        : Column(
                            children: [
                              for (var i = 0; i < hourEntries.length; i++)
                                Padding(
                                  padding: EdgeInsets.only(left: i * 12.0),
                                  child: _TimelineCard(entry: hourEntries[i]),
                                ),
                            ],
                          ),
                    if (isCurrentHour)
                      Positioned(
                        top: minuteFraction * 60,
                        left: 0,
                        right: 0,
                        child: Container(
                          height: 2,
                          decoration: const BoxDecoration(
                            color: Color(0xFF0A84FF),
                            boxShadow: [
                              BoxShadow(
                                color: Color(0x800A84FF),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatHour(int hour) {
    final period = hour >= 12 ? 'PM' : 'AM';
    final formatted = hour == 0
        ? 12
        : hour > 12
            ? hour - 12
            : hour;
    return '${formatted.toString().padLeft(2, '0')}:00 $period';
  }
}

class _WeekView extends StatelessWidget {
  final List<_TimelineEntry> entries;

  const _WeekView({required this.entries});

  @override
  Widget build(BuildContext context) {
    final grouped = <DateTime, List<_TimelineEntry>>{};
    for (final entry in entries) {
      final day = DateTime(entry.start.year, entry.start.month, entry.start.day);
      grouped.putIfAbsent(day, () => []).add(entry);
    }
    final keys = grouped.keys.toList()..sort();
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: keys.length,
      itemBuilder: (context, index) {
        final day = keys[index];
        final values = grouped[day]!;
        final label = _weekdayLabel(day.weekday);
        final dateLabel = '${day.month}/${day.day}';
        return Card(
          color: const Color(0xFF1B1E24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$label • $dateLabel',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                ...values.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _TimelineCard(entry: entry),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _weekdayLabel(int weekday) {
    const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return labels[(weekday - 1).clamp(0, labels.length - 1)];
  }
}

class _TimelineCard extends StatelessWidget {
  final _TimelineEntry entry;

  const _TimelineCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    final duration = entry.end.difference(entry.start).inMinutes;
    final color = _colorForRoutine(entry.routineId);
    final startLabel = TimeOfDay.fromDateTime(entry.start).format(context);
    final endLabel = TimeOfDay.fromDateTime(entry.end).format(context);
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => BlocProvider.value(
              value: context.read<RoutineBloc>(),
              child: RoutineDetailPage(routineId: entry.routineId),
            ),
          ),
        );
      },
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            colors: [color.withOpacity(0.85), color.withOpacity(0.5)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$startLabel – $endLabel',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              entry.activityName,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              entry.routineName,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '$duration min',
              style: const TextStyle(
                color: Colors.white60,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoutineLegend extends StatelessWidget {
  final List<RoutineModel> routines;

  const _RoutineLegend({required this.routines});

  @override
  Widget build(BuildContext context) {
    final chips = routines
        .map(
          (r) => _LegendChip(
            label: r.name,
            color: _colorForRoutine(r.id),
          ),
        )
        .toList();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: chips
            .map(
              (chip) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: chip,
              ),
            )
            .toList(),
      ),
    );
  }
}

class _LegendChip extends StatelessWidget {
  final String label;
  final Color color;

  const _LegendChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    final display = label.isEmpty ? 'Routine' : label;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: color.withOpacity(0.15),
        border: Border.all(color: color),
      ),
      child: Text(
        display,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

Color _colorForRoutine(String routineId) {
  final hash = routineId.codeUnits.fold<int>(0, (prev, el) => prev + el);
  final colors = [
    const Color(0xFF0A84FF),
    const Color(0xFFFF9F0A),
    const Color(0xFF30D158),
    const Color(0xFFFF375F),
    const Color(0xFFAF52DE),
    const Color(0xFFFF2D55),
  ];
  return colors[hash % colors.length];
}
