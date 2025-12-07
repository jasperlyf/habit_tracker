import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:habit_tracker/app/theme.dart';
import 'package:habit_tracker/core/database/app_database.dart';
import 'package:habit_tracker/core/database/daos/habit_dao.dart';
import 'package:habit_tracker/core/database/daos/routine_dao.dart';
import 'package:habit_tracker/core/database/database_provider.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _showHabits = true;
  Stream<List<RoutineWithItems>>? _routineStream;
  Stream<List<Habit>>? _habitStream;
  late final RoutineDao _routineDao;
  late final HabitDao _habitDao;

  @override
  void initState() {
    super.initState();
    final db = DatabaseProvider.instance;
    _routineDao = RoutineDao(db);
    _habitDao = HabitDao(db);
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      _routineStream = _routineDao.watchRoutines(user.id);
      _habitStream = _habitDao.watchHabits(user.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppTheme.of(context);
    final onBackground = theme.colorScheme.onBackground;

    return Scaffold(
      backgroundColor: tokens.background,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ascent',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: onBackground,
                        ),
                      ),
                      Text(
                        'Today\'s progress',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.person_outline_rounded),
                    color: onBackground,
                    onPressed: () => context.push('/profile'),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _ProgressCard(tokens: tokens),
              const SizedBox(height: 20),
              _SegmentSwitch(
                tokens: tokens,
                showHabits: _showHabits,
                onChanged: (value) => setState(() => _showHabits = value),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _showHabits ? 'My Habits' : 'My Routines',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  TextButton(
                    onPressed: () {},
                    child: const Text('View all'),
                  ),
                ],
              ),
              Expanded(
                child: _showHabits
                    ? _HabitList(stream: _habitStream, tokens: tokens)
                    : _RoutineList(stream: _routineStream, tokens: tokens),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 72, right: 4),
          child: FloatingActionButton(
            onPressed: () => _showCreateSheet(context),
            child: const Icon(Icons.add),
          ),
        ),
      ),
    );
  }

  void _showCreateSheet(BuildContext context) {
    final tokens = AppTheme.of(context);
    final onBackground = Theme.of(context).colorScheme.onBackground;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: tokens.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Create new',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 16),
                _CreateOption(
                  label: 'New Habit',
                  icon: Icons.check_circle_outline,
                  onTap: () {
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Habit creation coming soon')),
                    );
                  },
                ),
                const SizedBox(height: 12),
                _CreateOption(
                  label: 'New Routine',
                  icon: Icons.timelapse_outlined,
                  onTap: () {
                    Navigator.of(ctx).pop();
                    context.push('/routine/create');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.tokens});

  final AppThemeData tokens;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: tokens.cardRadius,
        border: Border.all(color: tokens.accent.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Today\'s progress',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
              Text(
                '3/5',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: 0.6,
              minHeight: 6,
              valueColor: AlwaysStoppedAnimation(tokens.primary),
              backgroundColor: tokens.accent.withOpacity(0.2),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Up next',
            style: theme.textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Exercise',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            '5:30 PM',
            style: theme.textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentSwitch extends StatelessWidget {
  const _SegmentSwitch({
    required this.tokens,
    required this.showHabits,
    required this.onChanged,
  });

  final AppThemeData tokens;
  final bool showHabits;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onBackground = theme.colorScheme.onBackground;
    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: tokens.accent.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentButton(
              label: 'Habits',
              selected: showHabits,
              onTap: () => onChanged(true),
            ),
          ),
          Expanded(
            child: _SegmentButton(
              label: 'Routines',
              selected: !showHabits,
              onTap: () => onChanged(false),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppTheme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: selected ? tokens.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Center(
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: selected ? tokens.onPrimary : tokens.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _RoutineList extends StatelessWidget {
  const _RoutineList({required this.stream, required this.tokens});

  final Stream<List<RoutineWithItems>>? stream;
  final AppThemeData tokens;

  @override
  Widget build(BuildContext context) {
    if (stream == null) {
      return const Center(
        child: Text('Sign in to start building routines'),
      );
    }
    return StreamBuilder<List<RoutineWithItems>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final routines = snapshot.data ?? [];
        if (routines.isEmpty) {
          return Center(
            child: Text(
              'No routines yet.\nTap + to craft your first one.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          );
        }
        return ListView.separated(
          itemCount: routines.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final data = routines[index];
            return GestureDetector(
              onTap: () => context.push('/routine/${data.routine.id}'),
              child: _RoutineCard(
                tokens: tokens,
                routine: data,
              ),
            );
          },
        );
      },
    );
  }
}

class _HabitList extends StatelessWidget {
  const _HabitList({required this.stream, required this.tokens});

  final Stream<List<Habit>>? stream;
  final AppThemeData tokens;

  @override
  Widget build(BuildContext context) {
    if (stream == null) {
      return const Center(child: Text('Sign in to see your habits'));
    }
    return StreamBuilder<List<Habit>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final habits = snapshot.data ?? [];
        if (habits.isEmpty) {
          return Center(
            child: Text(
              'No habits yet.\nTurn routine steps into habits from their page.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          );
        }
        return ListView.separated(
          itemCount: habits.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final habit = habits[index];
            return _HabitCard(
              tokens: tokens,
              title: habit.name,
              timeRange: habit.description ?? 'No description',
              streakText: 'Local habit',
              progress: 0.0,
              completed: false,
              onTap: () => context.push('/habit/${habit.id}'),
            );
          },
        );
      },
    );
  }
}

class _RoutineCard extends StatelessWidget {
  const _RoutineCard({required this.tokens, required this.routine});

  final AppThemeData tokens;
  final RoutineWithItems routine;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final timeText = _formatScheduledTime(routine.routine.scheduledTime);
    final displayIcon = (routine.routine.icon?.trim().isNotEmpty ?? false)
        ? routine.routine.icon!.trim()
        : (routine.routine.name.isNotEmpty
            ? routine.routine.name[0].toUpperCase()
            : 'A');
    return Container(
      padding: tokens.cardPadding,
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: tokens.cardRadius,
        border: Border.all(color: tokens.accent.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: tokens.inputFill,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: tokens.accent.withOpacity(0.3)),
                ),
                alignment: Alignment.center,
                child: Text(
                  displayIcon,
                  style: const TextStyle(fontSize: 22),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  routine.routine.name,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (timeText != null)
                Text(
                  timeText,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
            ],
          ),
          if ((routine.routine.description ?? '').isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              routine.routine.description!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: tokens.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 12),
          ...routine.items.map(
            (item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: tokens.inputFill,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${item.position + 1}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item.title,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  Text(
                    '${item.durationMinutes} min',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                  if (item.isOptional)
                    Text(
                      'Optional',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String? _formatScheduledTime(String? stored) {
  if (stored == null || stored.isEmpty) return null;
  final parts = stored.split(':');
  if (parts.length != 2) return stored;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return stored;
  final now = DateTime.now();
  final dt = DateTime(now.year, now.month, now.day, hour, minute);
  return DateFormat.jm().format(dt);
}

class _HabitCard extends StatelessWidget {
  const _HabitCard({
    required this.tokens,
    required this.title,
    required this.timeRange,
    required this.streakText,
    required this.progress,
    required this.completed,
    this.onTap,
  });

  final AppThemeData tokens;
  final String title;
  final String timeRange;
  final String streakText;
  final double progress;
  final bool completed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: tokens.accent.withOpacity(0.2)),
        ),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    decoration: completed
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                  ),
                ),
              ),
              Icon(
                completed ? Icons.check_circle : Icons.circle_outlined,
                color: completed ? tokens.primary : tokens.textSecondary,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            timeRange,
            style: theme.textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.local_fire_department, color: tokens.primary, size: 16),
              const SizedBox(width: 4),
              Text(
                streakText,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              valueColor: AlwaysStoppedAnimation(tokens.primary),
              backgroundColor: tokens.accent.withOpacity(0.2),
            ),
          ),
        ],
        ),
      ),
    );
  }
}

class _CreateOption extends StatelessWidget {
  const _CreateOption({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTheme.of(context);
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: tokens.accent.withOpacity(0.2),
        child: Icon(icon, color: Theme.of(context).colorScheme.onBackground),
      ),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      tileColor: tokens.surface,
    );
  }
}
