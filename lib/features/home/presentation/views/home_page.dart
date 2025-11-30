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
  List<_RoutineSchedule> _routineSchedules = [];
  bool _routineLoading = true;
  Map<String, String> _routineNames = {};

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

            return RefreshIndicator(
              onRefresh: () async {
                context.read<HabitsBloc>().add(LoadHabits());
                await _loadRoutineStatus();
              },
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                children: [
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'My Routines',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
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
                                        onPressed: () =>
                                            Navigator.of(context).pop(),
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
                          child: const Text('View all'),
                        ),
                      ],
                    ),
                  ),
                  _RoutineCarousel(
                    loading: _routineLoading,
                    schedules: _routineSchedules,
                    onRoutineCreate: () => context.go('/main'),
                    onRoutineOpen: (routine) => _openRoutine(context, routine),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'My Habits',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => BlocProvider.value(
                                value: context.read<HabitsBloc>(),
                                child: const AllHabitsPage(),
                              ),
                            ),
                          );
                        },
                        child: const Text('View all'),
                      ),
                    ],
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
                      return Card(
                        color: const Color(0xFF1F2229),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: Colors.white12),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          title: Text(
                            h.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: progressValue,
                                  minHeight: 6,
                                  backgroundColor: Colors.white12,
                                  valueColor: const AlwaysStoppedAnimation(
                                    Color(0xFF34C759),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${h.streak}/${h.masteryTarget} streak • ${(progressValue * 100).toStringAsFixed(0)}%',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: Colors.white60),
                              ),
                              const SizedBox(height: 6),
                            ],
                          ),
                          ),
                          leading: Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: h.isFocused
                                  ? const LinearGradient(
                                      colors: [Color(0xFF5E5CE6), Color(0xFFAF52DE)],
                                    )
                                  : const LinearGradient(
                                      colors: [Color(0xFF2C2C2E), Color(0xFF1C1C1E)],
                                    ),
                            ),
                            child: Icon(
                              h.isFocused ? Icons.star : Icons.track_changes,
                              color: h.isFocused ? Colors.white : Colors.white70,
                            ),
                          ),
                          trailing: IconButton(
                            icon: Icon(
                              h.completedToday
                                  ? Icons.check_circle
                                  : Icons.check,
                              color: h.completedToday
                                  ? Colors.white38
                                  : const Color(0xFF34C759),
                            ),
                            onPressed: () {
                              context.read<HabitsBloc>().add(
                                    MarkComplete(h.id),
                                  );
                            },
                          ),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => HabitDetailPage(habit: h),
                              ),
                            );
                          },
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

  const _HeroCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.icon,
    required this.loading,
    required this.onTap,
    this.badgeText,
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
    return Row(
      children: [
        Text(
          'Ascent',
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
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

  const _RoutineCarousel({
    super.key,
    required this.loading,
    required this.schedules,
    required this.onRoutineCreate,
    required this.onRoutineOpen,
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
          final start = sched.start;
          final subtitle = start != null
              ? 'Starts at ${TimeOfDay.fromDateTime(start).format(context)}'
              : 'No time set';
          final name = sched.routine.name.trim();
          final badge = name.isNotEmpty ? name[0].toUpperCase() : '?';
          return SizedBox(
            width: MediaQuery.of(context).size.width * 0.6,
            child: _HeroCard(
              title: sched.routine.name,
              subtitle: subtitle,
              accent: Colors.orange,
              icon: Icons.wb_sunny,
              loading: false,
              badgeText: badge,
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
    return Container(
      width: 220,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.04),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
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
                ),
              ),
              Icon(
                habit.isFocused ? Icons.star : Icons.track_changes,
                color: habit.isFocused
                    ? const Color(0xFF2B2F36)
                    : Colors.black26,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Text(
              habit.response,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
