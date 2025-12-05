import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:habit_tracker/features/routines/data/repositories/routine_repository_impl.dart';
import 'package:habit_tracker/features/routines/presentation/bloc/routine_bloc.dart';
import 'package:habit_tracker/features/routines/presentation/bloc/routine_event.dart';
import 'package:habit_tracker/features/routines/presentation/views/routine_detail_page.dart';
import 'package:habit_tracker/features/routines/presentation/views/routine_timeline_page.dart';
import 'package:habit_tracker/features/home/presentation/bloc/habits_bloc.dart';
import 'package:habit_tracker/features/home/presentation/bloc/habits_state.dart';
import 'package:habit_tracker/features/home/presentation/bloc/habits_event.dart';
import 'package:habit_tracker/features/home/domain/entities/habit.dart';
import 'package:habit_tracker/features/routines/data/models/routine_model.dart';
import 'package:habit_tracker/features/routines/data/supabase_routine_habit_service.dart';
import 'package:habit_tracker/features/progress/data/daily_progress_service.dart';
import 'package:habit_tracker/core/theme/app_theme.dart';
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
  _HomeSection _section = _HomeSection.habits;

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
      final routineWithActivities = r.copyWith(
        activities: activities
            .map((a) => Map<String, dynamic>.from(a))
            .toList(),
      );
      DateTime? nextStart;
      for (final act in activities) {
        final start = _parseStartTime(act['start_time']);
        final normalized = _normalizeUpcomingStart(start, reference: reference);
        if (normalized == null) continue;
        if (nextStart == null || normalized.isBefore(nextStart)) {
          nextStart = normalized;
        }
      }
      schedules.add(
        _RoutineSchedule(routine: routineWithActivities, start: nextStart),
      );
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
      unawaited(_dailyProgressService.ensureDayEntry(day: now, habits: habits));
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
          if (state is HabitError) {
            return Center(child: Text('Error: ${state.message}'));
          }

          final bool isLoading = state is HabitsLoading;
          final List<Habit> habits = state is HabitsLoaded
              ? state.habits
              : const [];
          _UpcomingActivity? upcoming;
          if (state is HabitsLoaded) {
            _ensureDailyProgress(habits);
            upcoming = _resolveUpcomingActivity(
              context,
              _routineSchedules,
              habits,
            );
          }

          final bool isLoaded = state is HabitsLoaded;
          final content = _buildHomeContent(
            context: context,
            habits: habits,
            upcoming: upcoming,
            showEmptyState: isLoaded,
            onRefresh: () async {
              context.read<HabitsBloc>().add(LoadHabits());
              await _loadRoutineStatus();
            },
          );

          if (isLoading) {
            return Stack(
              children: [
                content,
                const Positioned.fill(
                  child: IgnorePointer(
                    ignoring: true,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
              ],
            );
          }

          if (isLoading) {
            return Stack(
              children: [
                content,
                const Positioned.fill(
                  child: IgnorePointer(
                    ignoring: true,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
              ],
            );
          }

          return content;
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: Container(
        margin: const EdgeInsets.only(bottom: 90),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0A84FF), Color(0xFF5AC8FA)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0A84FF).withOpacity(0.4),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: FloatingActionButton(
          onPressed: _showCreateOptions,
          elevation: 0,
          backgroundColor: Colors.transparent,
          child: const Icon(Icons.add, size: 30, color: Colors.white),
        ),
      ),
    );
  }

  Future<void> _showCreateOptions() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              border: Border.all(color: Colors.white12),
              boxShadow: AppTheme.cardShadow,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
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
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Create',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Pick what you would like to add to your day.',
                    style: TextStyle(color: Colors.white60, fontSize: 13),
                  ),
                  const SizedBox(height: 18),
                  _CreateOptionTile(
                    icon: Icons.check_circle,
                    label: 'Create habit',
                    subtitle: 'Track a single action with reminders.',
                    color: const Color(0xFF30D158),
                    onTap: () => Navigator.of(ctx).pop('habit'),
                  ),
                  const SizedBox(height: 12),
                  _CreateOptionTile(
                    icon: Icons.repeat_rounded,
                    label: 'Create routine',
                    subtitle: 'Plan a flow of activities for your day.',
                    color: const Color(0xFF0A84FF),
                    onTap: () => Navigator.of(ctx).pop('routine'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Center(
                      child: Text(
                        'Cancel',
                        style: TextStyle(color: Colors.white54),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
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

  Widget _buildHomeContent({
    required BuildContext context,
    required List<Habit> habits,
    required _UpcomingActivity? upcoming,
    required bool showEmptyState,
    required Future<void> Function() onRefresh,
  }) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 32, 20, 200),
        children: [
          _HeaderBar(onProfileTap: () => context.go('/profile')),
          const SizedBox(height: 12),
          _TodayCard(habits: habits, upcoming: upcoming),
          const SizedBox(height: 12),
          _SectionSwitcher(
            current: _section,
            onChanged: (section) => setState(() => _section = section),
          ),
          const SizedBox(height: 16),
          if (_section == _HomeSection.habits) ...[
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
            const SizedBox(height: 12),
            _HabitList(
              habits: habits,
              showEmptyState: showEmptyState,
              onTapHabit: (habit) {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => HabitDetailPage(habit: habit),
                  ),
                );
              },
              onToggle: (habit) =>
                  context.read<HabitsBloc>().add(MarkComplete(habit.id)),
            ),
          ] else ...[
            _sectionHeader(
              context,
              title: 'My Routines',
              trailing: TextButton(
                onPressed: () {
                  final routines = _routineSchedules
                      .map((e) => e.routine)
                      .toList();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => RoutineTimelinePage(routines: routines),
                    ),
                  );
                },
                child: const Text(
                  'Full day schedule',
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _RoutineList(
              loading: _routineLoading,
              schedules: _routineSchedules,
              showEmptyState: !_routineLoading,
              onOpenRoutine: (routine) => _openRoutine(context, routine),
              onCreateRoutine: () => context.go('/main'),
            ),
          ],
        ],
      ),
    );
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
    final titleStyle = Theme.of(context).textTheme.headlineMedium?.copyWith(
      color: Colors.white,
      fontWeight: FontWeight.w700,
    );
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Text('Ascent', style: titleStyle),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.person, size: 28),
            onPressed: onProfileTap,
          ),
        ],
      ),
    );
  }
}

class _TodayCard extends StatelessWidget {
  final List<Habit> habits;
  final _UpcomingActivity? upcoming;

  const _TodayCard({required this.habits, required this.upcoming});

  @override
  Widget build(BuildContext context) {
    final completedToday = habits.where((h) => h.completedToday).length;
    final totalHabits = habits.length;
    final current = upcoming;
    final title = current?.title ?? 'All clear';
    final window = current?.window ?? 'No upcoming activity';
    final status = current?.ongoing == true ? 'Happening now' : 'Up next';
    final progressRatio = totalHabits == 0
        ? 0.0
        : (completedToday / totalHabits);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF1F1F23), Color(0xFF16181C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: Colors.white10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.6),
            blurRadius: 22,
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
              const Text(
                'Today\'s progress',
                style: TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                '$completedToday/$totalHabits',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progressRatio.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: Colors.white12,
              valueColor: const AlwaysStoppedAnimation(Colors.white),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            status,
            style: const TextStyle(
              color: Colors.white70,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(window, style: const TextStyle(color: Colors.white54)),
        ],
      ),
    );
  }
}

class _SectionSwitcher extends StatelessWidget {
  final _HomeSection current;
  final ValueChanged<_HomeSection> onChanged;

  const _SectionSwitcher({required this.current, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: const Color(0xFF1C1C1E),
        border: Border.all(color: Colors.white10),
      ),
      padding: const EdgeInsets.all(1),
      child: Row(
        children: [
          Expanded(
            child: _SectionChip(
              label: 'Habits',
              selected: current == _HomeSection.habits,
              onTap: () => onChanged(_HomeSection.habits),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _SectionChip(
              label: 'Routines',
              selected: current == _HomeSection.routines,
              onTap: () => onChanged(_HomeSection.routines),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SectionChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: selected ? Colors.white : Colors.transparent,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.black : Colors.white70,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _HabitList extends StatelessWidget {
  final List<Habit> habits;
  final void Function(Habit) onTapHabit;
  final void Function(Habit) onToggle;
  final bool showEmptyState;

  const _HabitList({
    super.key,
    required this.habits,
    required this.onTapHabit,
    required this.onToggle,
    required this.showEmptyState,
  });

  @override
  Widget build(BuildContext context) {
    if (habits.isEmpty) {
      if (!showEmptyState) {
        return const SizedBox.shrink();
      }
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: const Color(0xFF1C1C1E),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          children: const [
            Icon(Icons.assignment_turned_in_outlined, color: Colors.white54),
            SizedBox(height: 8),
            Text(
              'No habits yet — tap + to add one',
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      padding: const EdgeInsets.only(top: 8),
      itemCount: habits.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final habit = habits[index];
        return _HabitListTile(
          habit: habit,
          onTap: () => onTapHabit(habit),
          onToggle: () => onToggle(habit),
        );
      },
    );
  }
}

class _HabitListTile extends StatelessWidget {
  final Habit habit;
  final VoidCallback onTap;
  final VoidCallback onToggle;

  const _HabitListTile({
    required this.habit,
    required this.onTap,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final style = _HabitMoodStyle.fromHabit(habit);
    final schedule = _formatHabitSchedule(context, habit);
    final masteryTarget = habit.masteryTarget <= 0 ? 1 : habit.masteryTarget;
    final progress = (habit.streak / masteryTarget).clamp(0.0, 1.0);
    final percent = (progress * 100).round();
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: AppTheme.cardPadding,
        decoration: BoxDecoration(
          borderRadius: AppTheme.cardRadius,
          color: style.background,
          border: Border.all(color: style.border),
          boxShadow: AppTheme.cardShadow,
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
                        habit.name,
                        style: AppTheme.cardTitle.copyWith(
                          color: style.primaryText,
                        ),
                      ),
                      if (schedule.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            schedule,
                            style: AppTheme.cardSubtitle.copyWith(
                              color: style.secondaryText,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (habit.notificationEnabled) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: Colors.green.withOpacity(0.12),
                      border: Border.all(
                        color: Colors.greenAccent.withOpacity(0.6),
                      ),
                    ),
                    child: const Icon(
                      Icons.notifications_active,
                      color: Colors.greenAccent,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                GestureDetector(
                  onTap: onToggle,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: habit.completedToday
                          ? style.accent.withOpacity(0.2)
                          : Colors.white10,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: style.accent.withOpacity(
                          habit.completedToday ? 1 : 0.4,
                        ),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          habit.completedToday
                              ? Icons.check_circle
                              : Icons.circle_outlined,
                          color: style.accent,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          habit.completedToday ? 'Checked' : 'Check in',
                          style: TextStyle(
                            color: style.accent,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: Colors.white12,
                valueColor: AlwaysStoppedAnimation<Color>(style.progressColor),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.local_fire_department,
                  size: 18,
                  color: Color(0xFFFF9F0A),
                ),
                const SizedBox(width: 4),
                Text(
                  habit.streak <= 0 ? 'New habit' : '${habit.streak} day streak',
                  style: AppTheme.cardMeta.copyWith(color: style.primaryText),
                ),
                const Spacer(),
                Text(
                  '$percent%',
                  style: AppTheme.cardMeta.copyWith(color: style.secondaryText),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HabitMoodStyle {
  final Color background;
  final Color border;
  final Color primaryText;
  final Color secondaryText;
  final Color progressColor;
  final Color accent;

  const _HabitMoodStyle({
    required this.background,
    required this.border,
    required this.primaryText,
    required this.secondaryText,
    required this.progressColor,
    required this.accent,
  });

  factory _HabitMoodStyle.fromHabit(Habit habit) {
    final mood = habit.mood?.trim().toLowerCase();
    if (mood == 'good') {
      return const _HabitMoodStyle(
        background: Color(0xFF19231A),
        border: Color(0xFF1F3823),
        primaryText: Colors.white,
        secondaryText: Colors.white60,
        progressColor: Color(0xFF36D470),
        accent: Color(0xFF36D470),
      );
    }
    if (mood == 'bad') {
      return const _HabitMoodStyle(
        background: Color(0xFF2A1B1C),
        border: Color(0xFF3D2325),
        primaryText: Colors.white,
        secondaryText: Colors.white60,
        progressColor: Color(0xFFFF5A52),
        accent: Color(0xFFFF5A52),
      );
    }
    return const _HabitMoodStyle(
      background: Color(0xFF1A1B21),
      border: Color(0xFF24252C),
      primaryText: Colors.white,
      secondaryText: Colors.white60,
      progressColor: Color(0xFF6C7CFF),
      accent: Color(0xFFE0E3FF),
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
            style: const TextStyle(color: Colors.white70, fontSize: 13),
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
  List<Habit> habits,
) {
  final now = DateTime.now();
  _UpcomingActivity? best;
  void consider(_UpcomingActivity candidate) {
    if (best == null ||
        candidate.ongoing && !(best!.ongoing) ||
        (candidate.ongoing &&
            best!.ongoing &&
            candidate.start.isBefore(best!.start)) ||
        (!candidate.ongoing &&
            !best!.ongoing &&
            candidate.start.isBefore(best!.start))) {
      best = candidate;
    }
  }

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
      consider(candidate);
    }
  }
  for (final habit in habits) {
    final startTime = habit.startTime;
    final endTime = habit.endTime;
    if (startTime == null || endTime == null) continue;
    final startLocal = DateTime(
      now.year,
      now.month,
      now.day,
      startTime.hour,
      startTime.minute,
    );
    final endLocal = DateTime(
      now.year,
      now.month,
      now.day,
      endTime.hour,
      endTime.minute,
    );
    final isOngoing = now.isAfter(startLocal) && now.isBefore(endLocal);
    final isUpcoming = now.isBefore(startLocal);
    if (!isOngoing && !isUpcoming) continue;
    final window =
        '${TimeOfDay.fromDateTime(startLocal).format(context)} - ${TimeOfDay.fromDateTime(endLocal).format(context)}';
    consider(
      _UpcomingActivity(
        title: habit.name,
        subtitle: habit.isLooseHabit ? 'Habit' : 'Routine habit',
        window: window,
        start: startLocal,
        ongoing: isOngoing,
      ),
    );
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
  VoidCallback? onViewAll,
  Widget? trailing,
}) {
  final titleStyle = Theme.of(context).textTheme.titleMedium?.copyWith(
    color: Colors.white,
    fontWeight: FontWeight.w700,
  );
  final actionStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
    color: Colors.white70,
    fontWeight: FontWeight.w600,
  );
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(title, style: titleStyle),
      trailing ??
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onViewAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
              child: Text('View all', style: actionStyle),
            ),
          ),
    ],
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

class _RoutineList extends StatelessWidget {
  final bool loading;
  final List<_RoutineSchedule> schedules;
  final void Function(RoutineModel) onOpenRoutine;
  final VoidCallback onCreateRoutine;
  final bool showEmptyState;

  const _RoutineList({
    required this.loading,
    required this.schedules,
    required this.onOpenRoutine,
    required this.onCreateRoutine,
    required this.showEmptyState,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(12),
          child: CircularProgressIndicator(),
        ),
      );
    }
    if (schedules.isEmpty) {
      if (!showEmptyState) {
        return const SizedBox.shrink();
      }
      return _HeroCard(
        title: 'No routines yet',
        subtitle: 'Plan your day with a new routine.',
        accent: const Color(0xFF5AC8FA),
        icon: Icons.wb_sunny,
        loading: false,
        onTap: onCreateRoutine,
      );
    }
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: schedules.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final schedule = schedules[index];
        return _RoutineTile(
          routine: schedule.routine,
          nextStart: schedule.start,
          onTap: () => onOpenRoutine(schedule.routine),
        );
      },
    );
  }
}

class _RoutineTile extends StatelessWidget {
  final RoutineModel routine;
  final DateTime? nextStart;
  final VoidCallback onTap;

  const _RoutineTile({
    required this.routine,
    required this.nextStart,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final metrics = _RoutineMetrics.fromRoutine(context, routine);
    final scheduleLabel = nextStart != null
        ? '${TimeOfDay.fromDateTime(nextStart!).format(context)} · ${metrics.endLabel}'
        : metrics.windowLabel;
    final displayName = routine.name.trim().isEmpty
        ? 'Routine'
        : routine.name.trim();
    final durationLabel = metrics.durationLabel;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: AppTheme.cardPadding,
        decoration: BoxDecoration(
          borderRadius: AppTheme.cardRadius,
          color: const Color(0xFF1B1D26),
          border: Border.all(color: Colors.white12),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.18),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _routineInitial(displayName),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(displayName, style: AppTheme.cardTitle),
                      const SizedBox(height: 2),
                      Text(scheduleLabel, style: AppTheme.cardSubtitle),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.white70),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Total activities: ${metrics.activityCount}',
                    style: AppTheme.cardSubtitle,
                  ),
                ),
                Text(durationLabel, style: AppTheme.cardMeta),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _routineInitial(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return 'R';
  return trimmed.substring(0, 1).toUpperCase();
}

class _RoutineMetricChip extends StatelessWidget {
  final String label;
  final String value;

  const _RoutineMetricChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.white.withOpacity(0.15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _RoutineMetrics {
  final String startLabel;
  final String endLabel;
  final String durationLabel;
  final int activityCount;
  final int completedActivities;

  _RoutineMetrics({
    required this.startLabel,
    required this.endLabel,
    required this.durationLabel,
    required this.activityCount,
    required this.completedActivities,
  });

  String get windowLabel {
    if (startLabel == 'Anytime' || endLabel == 'Anytime') {
      return 'Flexible schedule';
    }
    return '$startLabel - $endLabel';
  }

  static _RoutineMetrics fromRoutine(
    BuildContext context,
    RoutineModel routine,
  ) {
    DateTime? earliestStart;
    DateTime? latestEnd;
    int totalMinutes = 0;
    for (final activity in routine.activities) {
      final startIso = activity['start_time'];
      final endIso = activity['end_time'];
      final start = startIso is String ? DateTime.tryParse(startIso) : null;
      final end = endIso is String ? DateTime.tryParse(endIso) : null;
      if (start != null) {
        final localStart = start.toLocal();
        earliestStart ??= localStart;
        if (localStart.isBefore(earliestStart!)) {
          earliestStart = localStart;
        }
      }
      if (end != null) {
        final localEnd = end.toLocal();
        latestEnd ??= localEnd;
        if (localEnd.isAfter(latestEnd!)) {
          latestEnd = localEnd;
        }
      }
      if (start != null && end != null) {
        final diff = end.difference(start).inMinutes;
        if (diff > 0) totalMinutes += diff;
      }
    }
    final startLabel = earliestStart != null
        ? TimeOfDay.fromDateTime(earliestStart).format(context)
        : 'Anytime';
    final endLabel = latestEnd != null
        ? TimeOfDay.fromDateTime(latestEnd).format(context)
        : 'Anytime';
    String durationLabel = '--';
    if (totalMinutes > 0) {
      final hours = totalMinutes ~/ 60;
      final minutes = totalMinutes % 60;
      if (hours > 0) {
        durationLabel = minutes > 0 ? '${hours}h ${minutes}m' : '${hours}h';
      } else {
        durationLabel = '${minutes}m';
      }
    } else if (earliestStart != null && latestEnd != null) {
      final duration = latestEnd!.difference(earliestStart!);
      final hours = duration.inHours;
      final minutes = duration.inMinutes.remainder(60);
      if (hours > 0) {
        durationLabel = minutes > 0 ? '${hours}h ${minutes}m' : '${hours}h';
      } else {
        durationLabel = '${minutes}m';
      }
    }
    return _RoutineMetrics(
      startLabel: startLabel,
      endLabel: endLabel,
      durationLabel: durationLabel,
      activityCount: routine.activities.length,
      completedActivities: routine.activities.length,
    );
  }
}

class _RoutineSchedule {
  final RoutineModel routine;
  final DateTime? start;
  _RoutineSchedule({required this.routine, required this.start});
}

enum _HomeSection { habits, routines }

class _CreateOptionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _CreateOptionTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: AppTheme.cardRadius,
          color: AppTheme.background,
          border: Border.all(color: Colors.white12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withOpacity(0.16),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppTheme.cardTitle),
                  const SizedBox(height: 4),
                  Text(subtitle, style: AppTheme.cardSubtitle),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
