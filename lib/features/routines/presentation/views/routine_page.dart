import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../bloc/routine_bloc.dart';
import '../bloc/routine_event.dart';
import '../bloc/routine_state.dart';
import '../../data/models/routine_model.dart';
import '../../data/supabase_routine_habit_service.dart';
import 'routine_detail_page.dart';
import 'routine_timeline_page.dart';

class RoutinePage extends StatefulWidget {
  const RoutinePage({super.key});

  @override
  State<RoutinePage> createState() => _RoutinePageState();
}

class _RoutinePageState extends State<RoutinePage> {
  final _routineHabitService = SupabaseRoutineHabitService();
  final Map<String, DateTime?> _startTimes = {};
  final Map<String, int> _activityCounts = {};
  final Map<String, int> _totalMinutes = {};
  bool _loadingTimes = false;

  Future<void> _openCreate(
    BuildContext context, {
    String? initialName,
    bool openDetailAfterCreate = false,
  }) async {
    final created = await context.pushNamed<bool>(
      'routine-create',
      extra: {
        'bloc': context.read<RoutineBloc>(),
        if (initialName != null) 'initialName': initialName,
      },
    );
    if (created == true && mounted) {
      await Future.delayed(const Duration(milliseconds: 50));
      await context.read<RoutineBloc>().stream.firstWhere(
        (s) => s is! RoutineLoading,
      );
      context.read<RoutineBloc>().add(LoadRoutines());
      if (openDetailAfterCreate) {
        final state = context.read<RoutineBloc>().state;
        if (state is RoutineLoaded) {
          final match = state.routines
              .where(
                (r) => initialName != null
                    ? r.name == initialName
                    : r.id == state.routines.last.id,
              )
              .cast<RoutineModel?>()
              .firstWhere((r) => r != null, orElse: () => null);
          if (match != null && mounted) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => BlocProvider.value(
                  value: context.read<RoutineBloc>(),
                  child: RoutineDetailPage(routineId: match.id),
                ),
              ),
            );
          }
        }
      }
    }
  }

  DateTime? _parseStart(dynamic value) {
    if (value is String) {
      try {
        return DateTime.parse(value).toLocal();
      } catch (_) {}
    }
    return null;
  }

  Future<void> _loadStartTimes(List<RoutineModel> routines) async {
    final missing = routines.where((r) => !_startTimes.containsKey(r.id)).toList();
    if (missing.isEmpty || _loadingTimes) return;
    setState(() => _loadingTimes = true);
    final newEntries = <String, DateTime?>{};
    final newCounts = <String, int>{};
    final newMinutes = <String, int>{};
    for (final routine in missing) {
      final activities = await _routineHabitService.fetchActivities(routine.id);
      DateTime? earliest;
      int totalMinutes = 0;
      int count = 0;
      for (final act in activities) {
        final start = _parseStart(act['start_time']);
        final end = _parseStart(act['end_time']) ??
            (start != null ? start.add(const Duration(minutes: 30)) : null);
        if (start != null && end != null) {
          final diff = end.difference(start).inMinutes;
          if (diff > 0) totalMinutes += diff;
        }
        if (start == null) continue;
        count++;
        if (earliest == null || start.isBefore(earliest)) {
          earliest = start;
        }
      }
      newEntries[routine.id] = earliest;
      newCounts[routine.id] = count;
      newMinutes[routine.id] = totalMinutes;
    }
    if (!mounted) return;
    setState(() {
      _loadingTimes = false;
      _startTimes.addAll(newEntries);
      _activityCounts.addAll(newCounts);
      _totalMinutes.addAll(newMinutes);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: BlocBuilder<RoutineBloc, RoutineState>(
          builder: (context, state) {
            if (state is RoutineLoading) {
              return const Center(
                child: CircularProgressIndicator(color: Colors.white),
              );
            }
            if (state is RoutineError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Unable to load routines',
                      style: TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () =>
                          context.read<RoutineBloc>().add(LoadRoutines()),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              );
            }
            if (state is RoutineLoaded) {
              final routines = state.routines;
              _loadStartTimes(routines);
              final sorted = List<RoutineModel>.from(routines)
                ..sort((a, b) {
                  final at = _startTimes[a.id];
                  final bt = _startTimes[b.id];
                  if (at == null && bt == null) return 0;
                  if (at == null) return 1;
                  if (bt == null) return -1;
                  return at.compareTo(bt);
                });
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'My Routines',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: sorted.isEmpty
                            ? null
                            : () => _openTimeline(context, sorted),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white70,
                        ),
                        icon: const Icon(Icons.schedule, size: 18),
                        label: const Text('Full day view'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.separated(
                      itemCount: sorted.length + 1,
                      separatorBuilder: (_, __) => const SizedBox(height: 14),
                      itemBuilder: (context, index) {
                        if (index == sorted.length) {
                          return _CreateRoutineCard(
                            onTap: () => _openCreate(context),
                          );
                        }
                        final routine = sorted[index];
                        final start = _startTimes[routine.id];
                        return _RoutineStatCard(
                          routine: routine,
                          start: start,
                          activityCount:
                              _activityCounts[routine.id] ?? routine.activities.length,
                          totalMinutes: _totalMinutes[routine.id],
                          onDelete: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Delete routine?'),
                                content: Text(
                                  'Are you sure you want to delete "${routine.name}"?',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(ctx).pop(false),
                                    child: const Text('Cancel'),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(ctx).pop(true),
                                    child: const Text('Delete'),
                                  ),
                                ],
                              ),
                            );
                            if (confirm == true) {
                              context
                                  .read<RoutineBloc>()
                                  .add(DeleteRoutineEvent(routine.id));
                            }
                          },
                          onOpen: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => BlocProvider.value(
                                  value: context.read<RoutineBloc>(),
                                  child:
                                      RoutineDetailPage(routineId: routine.id),
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  void _openTimeline(BuildContext context, List<RoutineModel> routines) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: context.read<RoutineBloc>(),
          child: RoutineTimelinePage(routines: routines),
        ),
      ),
    );
  }
}

class _CreateRoutineCard extends StatelessWidget {
  final VoidCallback onTap;
  const _CreateRoutineCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            colors: [Color(0xFF2C2C2E), Color(0xFF1C1C1E)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          children: const [
            Icon(Icons.add, color: Colors.white),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Create routine',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoutineStatCard extends StatelessWidget {
  final RoutineModel routine;
  final DateTime? start;
  final int activityCount;
  final int? totalMinutes;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  const _RoutineStatCard({
    required this.routine,
    required this.start,
    required this.activityCount,
    required this.totalMinutes,
    required this.onOpen,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final startLabel = start != null
        ? TimeOfDay.fromDateTime(start!).format(context)
        : 'No schedule';
    final end = _latestEnd(routine);
    final endLabel =
        end != null ? TimeOfDay.fromDateTime(end).format(context) : 'No time';
    final duration =
        totalMinutes != null && totalMinutes! > 0 ? '${totalMinutes!} min' : '--';
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onOpen,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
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
                Text(
                  routine.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, color: Colors.white70),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              routine.description?.isNotEmpty == true
                  ? routine.description!
                  : 'No description',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _StatChip(label: 'Start', value: startLabel),
                const SizedBox(width: 8),
                _StatChip(label: 'End', value: endLabel),
                const SizedBox(width: 8),
                _StatChip(label: 'Duration', value: duration),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

DateTime? _latestEnd(RoutineModel routine) {
  DateTime? latest;
  for (final activity in routine.activities) {
    final raw = activity['end_time'];
    if (raw is String) {
      try {
        final parsed = DateTime.parse(raw).toLocal();
        if (latest == null || parsed.isAfter(latest)) {
          latest = parsed;
        }
      } catch (_) {}
    }
  }
  return latest;
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;

  const _StatChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.18),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 11,
                fontWeight: FontWeight.w600,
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
      ),
    );
  }
}
