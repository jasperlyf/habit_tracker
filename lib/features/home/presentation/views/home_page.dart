import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:habit_tracker/features/routines/data/repositories/routine_repository_impl.dart';
import 'package:habit_tracker/features/routines/presentation/bloc/routine_bloc.dart';
import 'package:habit_tracker/features/routines/presentation/bloc/routine_event.dart';
import 'package:habit_tracker/features/routines/presentation/views/routine_detail_page.dart';
import 'package:habit_tracker/features/routines/presentation/views/routine_page.dart';
import 'package:habit_tracker/features/home/presentation/bloc/habits_bloc.dart';
import 'package:habit_tracker/features/home/presentation/bloc/habits_state.dart';
import 'package:habit_tracker/features/home/presentation/bloc/habits_event.dart';
import 'package:habit_tracker/features/home/domain/entities/habit.dart';
import 'package:habit_tracker/features/routines/data/models/routine_model.dart';
import 'package:habit_tracker/features/routines/data/supabase_routine_habit_service.dart';
import 'package:habit_tracker/features/progress/data/daily_progress_service.dart';
import 'create_habit_page.dart';
import 'package:habit_tracker/features/routines/presentation/views/create_routine_page.dart';
import 'habit_detail_page.dart';
import 'all_habits_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _routineRepo = RoutineRepositoryImpl();
  final _routineHabitService = SupabaseRoutineHabitService();
  final _dailyProgressService = DailyProgressService();
  List<_RoutineSchedule> _routineSchedules = [];
  bool _routineLoading = true;
  Map<String, String> _routineNames = {};
  bool _ensuredToday = false;
  bool _ensuredYesterday = false;

  @override
  void initState() {
    super.initState();
    _loadRoutineStatus();
  }

  Future<void> _loadRoutineStatus() async {
    setState(() => _routineLoading = true);
    final list = await _routineRepo.getRoutines();
    _routineNames = {for (final r in list) r.id: r.name};
    await _computeUpcomingRoutine(list);
    if (mounted) setState(() => _routineLoading = false);
  }

  Future<void> _computeUpcomingRoutine(List<RoutineModel> routines) async {
    final schedules = <_RoutineSchedule>[];
    final reference = DateTime.now();
    for (final r in routines) {
      final activities = await _routineHabitService.fetchActivities(r.id);
      DateTime? nextStart;
      for (final act in activities) {
        final start = _parseStartTime(act['start_time']);
        final normalized = _normalizeUpcomingStart(start, reference: reference);
        if (normalized == null) continue;
        if (nextStart == null || normalized.isBefore(nextStart)) {
          nextStart = normalized;
        }
      }
      schedules.add(_RoutineSchedule(routine: r, start: nextStart));
    }
    schedules.sort((a, b) {
      if (a.start == null && b.start == null) return 0;
      if (a.start == null) return 1;
      if (b.start == null) return -1;
      return a.start!.compareTo(b.start!);
    });
    _routineSchedules = schedules;
  }

  DateTime? _parseStartTime(dynamic value) {
    if (value is String) {
      try {
        return DateTime.parse(value).toLocal();
      } catch (_) {}
    }
    return null;
  }

  DateTime? _normalizeUpcomingStart(DateTime? start, {DateTime? reference}) {
    if (start == null) return null;
    final local = start.toLocal();
    final now = reference ?? DateTime.now();
    var candidate = DateTime(
      now.year,
      now.month,
      now.day,
      local.hour,
      local.minute,
    );
    if (candidate.isBefore(now)) {
      candidate = candidate.add(const Duration(days: 1));
    }
    return candidate;
  }

  Future<void> _openRoutine(BuildContext context, RoutineModel routine) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (_) =>
              RoutineBloc(repository: RoutineRepositoryImpl())
                ..add(LoadRoutines()),
          child: RoutineDetailPage(routineId: routine.id),
        ),
      ),
    );
    if (mounted) {
      await _loadRoutineStatus();
    }
  }

  void _ensureDailyProgress(List<Habit> habits) {
    final now = DateTime.now();
    if (!_ensuredToday) {
      _ensuredToday = true;
      unawaited(
        _dailyProgressService.ensureDayEntry(day: now, habits: habits),
      );
    }
    if (!_ensuredYesterday) {
      _ensuredYesterday = true;
      unawaited(
        _dailyProgressService.ensureDayEntry(
          day: now.subtract(const Duration(days: 1)),
          habits: habits,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<HabitsBloc, HabitsState>(
        builder: (context, state) {
          if (state is HabitsLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is HabitsLoaded) {
            final List<Habit> habits = state.habits;
            _ensureDailyProgress(habits);
            final upcomingActivity =
                _resolveUpcomingActivity(context, _routineSchedules);

            return RefreshIndicator(
              onRefresh: () async {
                context.read<HabitsBloc>().add(LoadHabits());
                await _loadRoutineStatus();
              },
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const SizedBox(height: 12),
                  _HeaderBar(
                    onProfileTap: () => context.go('/profile'),
                  ),
                  const SizedBox(height: 16),
                  _StatsHighlights(
                    habits: habits,
                    upcoming: upcomingActivity,
                  ),
                  const SizedBox(height: 12),
                  if (upcomingActivity != null)
                    _CurrentActivityCard(activity: upcomingActivity),
                  const SizedBox(height: 16),
                  _sectionHeader(
                    context,
                    title: 'My Routines',
                    onViewAll: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => BlocProvider(
                            create: (_) => RoutineBloc(
                              repository: RoutineRepositoryImpl(),
                            )..add(LoadRoutines()),
                            child: Scaffold(
                              appBar: AppBar(
                                backgroundColor: const Color(0xFF0F1114),
                                foregroundColor: Colors.white,
                                title: const Text('Routines'),
                                leading: BackButton(
                                  onPressed: () => Navigator.of(context).pop(),
                                ),
                              ),
                              body: const RoutinePage(),
                            ),
                          ),
                        ),
                      );
                      if (mounted) {
                        await _loadRoutineStatus();
                      }
                    },
                  ),
                  _RoutineCarousel(
                    loading: _routineLoading,
                    schedules: _routineSchedules,
                    onRoutineCreate: () => context.go('/main'),
                    onRoutineOpen: (routine) => _openRoutine(context, routine),
                    onRoutineStart: (routine) => _openRoutine(context, routine),
                  ),
                  const SizedBox(height: 12),
                  _sectionHeader(
                    context,
                    title: 'My Habits',
                    onViewAll: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => BlocProvider.value(
                            value: context.read<HabitsBloc>(),
                            child: const AllHabitsPage(),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  if (habits.isEmpty) ...[
                    const SizedBox(height: 24),
                    Center(
                      child: Text(
                        'No habits yet — tap + to create one',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                  ListView.separated(
                    physics: const NeverScrollableScrollPhysics(),
                    shrinkWrap: true,
                    itemCount: habits.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final h = habits[index];
                      final masteryTarget = h.masteryTarget <= 0
                          ? 1
                          : h.masteryTarget;
                      final progressValue = (h.streak / masteryTarget)
                          .clamp(0.0, 1.0)
                          .toDouble();
                      final schedule = _formatHabitSchedule(context, h);
                      final mood = h.mood?.trim().toLowerCase();
                      LinearGradient gradient;
                      Color borderColor;
                      Color progressColor;
                      if (mood == 'good') {
                        gradient = const LinearGradient(
                          colors: [Color(0xFF1C2A1F), Color(0xFF132017)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        );
                        borderColor = const Color(0xFF30D158);
                        progressColor = const Color(0xFF30D158);
                      } else if (mood == 'bad') {
                        gradient = const LinearGradient(
                          colors: [Color(0xFF3D1B21), Color(0xFF2A0F14)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        );
                        borderColor = const Color(0xFFFF453A);
                        progressColor = const Color(0xFFFF453A);
                      } else if (h.isFocused) {
                        gradient = const LinearGradient(
                          colors: [Color(0xFF5E5CE6), Color(0xFFAF52DE)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        );
                        borderColor = Colors.white24;
                        progressColor = Colors.white;
                      } else {
                        gradient = const LinearGradient(
                          colors: [Color(0xFF1F2229), Color(0xFF111219)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        );
                        borderColor = Colors.white12;
                        progressColor = const Color(0xFF30D158);
                      }

                      return GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => HabitDetailPage(habit: h),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(22),
                            gradient: gradient,
                            border: Border.all(color: borderColor),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          h.name,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        if (schedule.isNotEmpty)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 2),
                                            child: Text(
                                              schedule,
                                              style: const TextStyle(
                                                color: Colors.white70,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      h.completedToday
                                          ? Icons.check_circle
                                          : Icons.check_circle_outline,
                                      color: Colors.white,
                                    ),
                                    onPressed: () => context
                                        .read<HabitsBloc>()
                                        .add(MarkComplete(h.id)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: progressValue,
                                  minHeight: 8,
                                  backgroundColor: Colors.white12,
                                  valueColor: AlwaysStoppedAnimation(
                                    progressColor,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${h.streak}/${h.masteryTarget} streak • ${(progressValue * 100).toStringAsFixed(0)}%',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  if (h.isFocused)
                                    _HabitTag(
                                      label: 'Focused',
                                      color: Colors.white.withOpacity(0.2),
                                      textColor: Colors.white,
                                    ),
                                  if (h.isLooseHabit) ...[
                                    if (h.isFocused) const SizedBox(width: 8),
                                    _HabitTag(
                                      label: 'Loose habit',
                                      color: Colors.white12,
                                      textColor: Colors.white70,
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            );
          }
          if (state is HabitError) {
            return Center(child: Text('Error: ${state.message}'));
          }
          return const SizedBox.shrink();
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateOptions,
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _showCreateOptions() async {
    final choice = await showModalBottomSheet<String>(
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
              leading: const Icon(Icons.check, color: Colors.white),
              title: const Text(
                'Create habit',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () => Navigator.of(ctx).pop('habit'),
            ),
            ListTile(
              leading: const Icon(Icons.repeat, color: Colors.white),
              title: const Text(
                'Create routine',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () => Navigator.of(ctx).pop('routine'),
            ),
          ],
        ),
      ),
    );

    if (!mounted || choice == null) return;
    if (choice == 'habit') {
      final bloc = context.read<HabitsBloc>();
      await Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const CreateHabitPage()));
      bloc.add(LoadHabits());
    } else if (choice == 'routine') {
      final created = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => BlocProvider(
            create: (_) =>
                RoutineBloc(repository: RoutineRepositoryImpl())
                  ..add(LoadRoutines()),
            child: const CreateRoutinePage(),
          ),
        ),
      );
      if (created == true) {
        await _loadRoutineStatus();
      }
    }
  }
}

class _HeroCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color accent;
  final IconData icon;
  final bool loading;
  final VoidCallback? onTap;
  final String? badgeText;
  final Widget? footer;

  const _HeroCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.icon,
    required this.loading,
    required this.onTap,
    this.badgeText,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white10),
          gradient: const LinearGradient(
            colors: [Color(0xFF2C2C2E), Color(0xFF1C1C1E)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.35),
              blurRadius: 25,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: LinearGradient(
                      colors: [
                        accent.withOpacity(0.8),
                        accent.withOpacity(0.35),
                      ],
                    ),
                  ),
                  child: badgeText != null
                      ? Center(
                          child: Text(
                            badgeText!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 18,
                            ),
                          ),
                        )
                      : Icon(icon, color: Colors.white),
                ),
                if (loading)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            if (subtitle.isNotEmpty)
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white70,
                  height: 1.3,
                ),
              ),
            const SizedBox(height: 16),
            if (footer != null) footer!,
          ],
        ),
      ),
    );
  }
}

class _HeaderBar extends StatelessWidget {
  final VoidCallback onProfileTap;
  const _HeaderBar({required this.onProfileTap});

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context)
        .textTheme
        .titleLarge
        ?.copyWith(fontSize: 22, fontWeight: FontWeight.w700);
    return Row(
      children: [
        Text(
          'Ascent',
          style: titleStyle,
        ),
        const Spacer(),
        IconButton(
          icon: const Icon(Icons.person, size: 28),
          onPressed: onProfileTap,
        ),
      ],
    );
  }
}

class _StatsHighlights extends StatelessWidget {
  final List<Habit> habits;
  final _UpcomingActivity? upcoming;
  const _StatsHighlights({
    required this.habits,
    required this.upcoming,
  });

  @override
  Widget build(BuildContext context) {
    final completedToday = habits.where((h) => h.completedToday).length;
    final focused = habits.where((h) => h.isFocused).length;
    final totalStreak = habits.fold<int>(0, (sum, h) => sum + h.streak);
    final double avgStreak =
        habits.isEmpty ? 0 : totalStreak / habits.length;
    final cards = [
      _StatCard(
        title: 'Today',
        value: '$completedToday/${habits.length}',
        subtitle: 'Check-ins done',
        colors: const [Color(0xFF0A84FF), Color(0xFF5AC8FA)],
      ),
      _StatCard(
        title: 'Focused',
        value: focused.toString(),
        subtitle: 'High-priority habits',
        colors: const [Color(0xFFFF9F0A), Color(0xFFFF453A)],
      ),
      _StatCard(
        title: upcoming?.title ?? 'Up next',
        value: upcoming?.window ?? 'Free time',
        subtitle: upcoming?.subtitle ?? 'No activities scheduled',
        colors: const [Color(0xFF30D158), Color(0xFF1ECB4F)],
      ),
    ];
    return SizedBox(
      height: 130,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: cards.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) => cards[index],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final List<Color> colors;

  const _StatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 160,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white70,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _HabitTag extends StatelessWidget {
  final String label;
  final Color color;
  final Color textColor;

  const _HabitTag({
    required this.label,
    required this.color,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: color,
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _CurrentActivityCard extends StatelessWidget {
  final _UpcomingActivity activity;

  const _CurrentActivityCard({required this.activity});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          colors: [Color(0xFF30D158), Color(0xFF1ECB4F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1ECB4F).withOpacity(0.35),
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
              const Icon(Icons.bolt, color: Colors.white),
              const SizedBox(width: 8),
              Text(
                activity.ongoing ? 'Happening now' : 'Up next',
                style: const TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            activity.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            activity.subtitle,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: Colors.white24,
            ),
            child: Text(
              activity.window,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

_UpcomingActivity? _resolveUpcomingActivity(
  BuildContext context,
  List<_RoutineSchedule> schedules,
) {
  final now = DateTime.now();
  _UpcomingActivity? best;
  for (final sched in schedules) {
    final start = sched.start;
    if (start == null) continue;
    for (final activity in sched.routine.activities) {
      final startIso = activity['start_time'];
      final endIso = activity['end_time'];
      if (startIso is! String || endIso is! String) continue;
      final startTime = DateTime.tryParse(startIso)?.toLocal();
      final endTime = DateTime.tryParse(endIso)?.toLocal();
      if (startTime == null || endTime == null) continue;
      final todayStart = DateTime(
        now.year,
        now.month,
        now.day,
        startTime.hour,
        startTime.minute,
      );
      final todayEnd = DateTime(
        now.year,
        now.month,
        now.day,
        endTime.hour,
        endTime.minute,
      );
      final isOngoing = now.isAfter(todayStart) && now.isBefore(todayEnd);
      final isUpcoming = now.isBefore(todayStart);
      if (!isOngoing && !isUpcoming) continue;
      final window =
          '${TimeOfDay.fromDateTime(todayStart).format(context)} - ${TimeOfDay.fromDateTime(todayEnd).format(context)}';
      final candidate = _UpcomingActivity(
        title: activity['name']?.toString() ?? 'Activity',
        subtitle: sched.routine.name,
        window: window,
        start: todayStart,
        ongoing: isOngoing,
      );
      if (best == null ||
          candidate.ongoing && !best!.ongoing ||
          candidate.start.isBefore(best!.start)) {
        best = candidate;
      }
    }
  }
  return best;
}

class _UpcomingActivity {
  final String title;
  final String subtitle;
  final String window;
  final DateTime start;
  final bool ongoing;

  _UpcomingActivity({
    required this.title,
    required this.subtitle,
    required this.window,
    required this.start,
    required this.ongoing,
  });
}

Widget _sectionHeader(
  BuildContext context, {
  required String title,
  required VoidCallback onViewAll,
}) {
  final titleStyle = Theme.of(context)
      .textTheme
      .titleMedium
      ?.copyWith(color: Colors.white, fontWeight: FontWeight.w700);
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: titleStyle),
        TextButton(
          onPressed: onViewAll,
          child: const Text('View all'),
        ),
      ],
    ),
  );
}

String _formatHabitSchedule(BuildContext context, Habit habit) {
  final start = habit.startTime;
  final end = habit.endTime;
  if (start == null || end == null) return '';
  final startLabel = TimeOfDay.fromDateTime(start.toLocal()).format(context);
  final endLabel = TimeOfDay.fromDateTime(end.toLocal()).format(context);
  return '$startLabel · $endLabel';
}

class _WeekStrip extends StatelessWidget {
  final List<String> _days = const ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = now.weekday % 7;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(_days.length, (index) {
        final isToday = index == today;
        return Column(
          children: [
            Text(
              _days[index],
              style: TextStyle(
                color: isToday ? Colors.black : Colors.black54,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Icon(
              Icons.check,
              size: 16,
              color: isToday ? Colors.black : Colors.grey,
            ),
          ],
        );
      }),
    );
  }
}

class _RoutineCarousel extends StatelessWidget {
  final bool loading;
  final List<_RoutineSchedule> schedules;
  final VoidCallback onRoutineCreate;
  final void Function(RoutineModel) onRoutineOpen;
  final void Function(RoutineModel) onRoutineStart;

  const _RoutineCarousel({
    super.key,
    required this.loading,
    required this.schedules,
    required this.onRoutineCreate,
    required this.onRoutineOpen,
    required this.onRoutineStart,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(12.0),
          child: CircularProgressIndicator(),
        ),
      );
    }
    if (schedules.isEmpty) {
      return _HeroCard(
        title: 'No routines',
        subtitle: 'Create a routine to plan your day.',
        accent: Colors.orange,
        icon: Icons.wb_sunny,
        loading: false,
        onTap: onRoutineCreate,
      );
    }
    return SizedBox(
      height: 150,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: schedules.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final sched = schedules[index];
          return SizedBox(
            width: 180,
            child: _RoutineStatCard(
              routine: sched.routine,
              start: sched.start,
              onTap: () => onRoutineOpen(sched.routine),
            ),
          );
        },
      ),
    );
  }
}

class _RoutineSchedule {
  final RoutineModel routine;
  final DateTime? start;
  _RoutineSchedule({required this.routine, required this.start});
}

class _HabitCard extends StatelessWidget {
  final Habit habit;
  const _HabitCard({super.key, required this.habit});

  @override
  Widget build(BuildContext context) {
    Color background;
    Color border;
    Color primaryText;
    final mood = habit.mood?.trim().toLowerCase();
    if (mood == 'good') {
      background = const Color(0xFF1F2E24);
      border = const Color(0xFF30D158);
      primaryText = Colors.white;
    } else if (mood == 'bad') {
      background = const Color(0xFF5C1F25);
      border = const Color(0xFFFF453A);
      primaryText = Colors.white;
    } else {
      background = Colors.white;
      border = Colors.black.withOpacity(0.04);
      primaryText = const Color(0xFF1E1E1E);
    }
    return Container(
      width: 220,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: border,
          width: mood == null ? 1 : 2,
        ),
        boxShadow: mood == null
            ? [
                const BoxShadow(
                  color: Color.fromRGBO(0, 0, 0, 0.04),
                  blurRadius: 8,
                  offset: Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                habit.name,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ).copyWith(color: primaryText),
              ),
              Icon(
                habit.isFocused ? Icons.star : Icons.track_changes,
                color: mood == null
                    ? (habit.isFocused
                        ? const Color(0xFF2B2F36)
                        : Colors.black26)
                    : (habit.isFocused
                        ? const Color(0xFFFFD60A)
                        : Colors.white70),
              ),
            ],
          ),
          const SizedBox(height: 8),
              Expanded(
                child: Text(
                  habit.response,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: mood == null ? Colors.black87 : Colors.white70,
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _RoutineStatCard extends StatelessWidget {
  final RoutineModel routine;
  final DateTime? start;
  final VoidCallback onTap;

  const _RoutineStatCard({
    super.key,
    required this.routine,
    required this.start,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = const [Color(0xFF5856D6), Color(0xFFAF52DE)];
    final name = routine.name.trim().isEmpty ? 'Routine' : routine.name.trim();
    final startLabel = start != null
        ? TimeOfDay.fromDateTime(start!).format(context)
        : 'Anytime';
    final activities = routine.activities.length;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            colors: colors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: colors.last.withOpacity(0.35),
              blurRadius: 18,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Routine',
              style: const TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            const Spacer(),
            Text(
              startLabel,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '$activities activities',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
