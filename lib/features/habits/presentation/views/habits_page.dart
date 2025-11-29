import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:habit_tracker/features/routines/data/repositories/routine_repository_impl.dart';
import 'package:habit_tracker/features/routines/presentation/bloc/routine_bloc.dart';
import 'package:habit_tracker/features/routines/presentation/bloc/routine_event.dart';
import 'package:habit_tracker/features/routines/presentation/views/routine_detail_page.dart';
import 'package:habit_tracker/features/habits/presentation/bloc/habits_bloc.dart';
import 'package:habit_tracker/features/habits/presentation/bloc/habits_state.dart';
import 'package:habit_tracker/features/habits/presentation/bloc/habits_event.dart';
import 'package:habit_tracker/features/habits/domain/entities/habit.dart';
import 'package:habit_tracker/features/routines/data/models/routine_model.dart';
import 'create_habit_page.dart';

class HabitsPage extends StatefulWidget {
  const HabitsPage({super.key});

  @override
  State<HabitsPage> createState() => _HabitsPageState();
}

class _HabitsPageState extends State<HabitsPage> {
  final _routineRepo = RoutineRepositoryImpl();
  RoutineModel? _morningRoutine;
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
    _morningRoutine = list
        .where((r) => r.name == 'Morning Routine')
        .cast<RoutineModel?>()
        .firstWhere((r) => r != null, orElse: () => null);
    if (mounted) setState(() => _routineLoading = false);
  }

  Future<void> _createMorningRoutine(BuildContext context) async {
    final now = DateTime.now();
    final routine = RoutineModel(
      id: now.microsecondsSinceEpoch.toString(),
      name: 'Morning Routine',
      description: 'Start your day with intention.',
      createdAt: now,
      activities: const [],
    );
    await _routineRepo.addRoutine(routine);
    _morningRoutine = routine;
    if (!mounted) return;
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
    await _loadRoutineStatus();
  }

  void _openMorningRoutine(BuildContext context) {
    final routine = _morningRoutine;
    if (routine == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (_) =>
              RoutineBloc(repository: RoutineRepositoryImpl())
                ..add(LoadRoutines()),
          child: RoutineDetailPage(routineId: routine.id),
        ),
      ),
    );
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
                padding: const EdgeInsets.all(16),
                children: [
                  _MorningRoutineCard(
                    loading: _routineLoading,
                    routine: _morningRoutine,
                    onCreate: () => _createMorningRoutine(context),
                    onOpen: () => _openMorningRoutine(context),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'All Habits',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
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
                      final routineName =
                          h.routineId != null ? _routineNames[h.routineId] : null;
                      return Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          title: Text(
                            h.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(h.response),
                              const SizedBox(height: 4),
                              Text(
                                'Progress: ${h.completions}/${h.masteryTarget}',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: Colors.grey),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                h.routineId == null
                                    ? 'Loose habit'
                                    : 'Routine: ${routineName ?? h.routineId}',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: Colors.grey),
                              ),
                            ],
                          ),
                          leading: CircleAvatar(
                            backgroundColor: h.isFocused
                                ? const Color(0xFF2B2F36)
                                : Colors.grey.shade200,
                            child: Icon(
                              h.isFocused ? Icons.star : Icons.track_changes,
                              color: h.isFocused
                                  ? Colors.white
                                  : Colors.black54,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(
                                  h.completedToday
                                      ? Icons.check_circle
                                      : Icons.check,
                                  color: h.completedToday
                                      ? Colors.grey
                                      : Colors.green,
                                ),
                                onPressed: h.completedToday
                                    ? null
                                    : () {
                                        context.read<HabitsBloc>().add(
                                              MarkComplete(h.id),
                                            );
                                      },
                              ),
                              IconButton(
                                icon: Icon(
                                  h.isFocused ? Icons.star : Icons.star_border,
                                ),
                                onPressed: () {
                                  context.read<HabitsBloc>().add(
                                    ToggleFocus(h.id),
                                  );
                                },
                              ),
                            ],
                          ),
                          onTap: h.routineId == null
                              ? null
                              : () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => BlocProvider(
                                        create: (_) => RoutineBloc(
                                          repository: RoutineRepositoryImpl(),
                                        )..add(LoadRoutines()),
                                        child: RoutineDetailPage(
                                          routineId: h.routineId!,
                                        ),
                                      ),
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
        onPressed: () async {
          final bloc = context.read<HabitsBloc>();
          await Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const CreateHabitPage()));
          bloc.add(LoadHabits());
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _MorningRoutineCard extends StatelessWidget {
  final bool loading;
  final RoutineModel? routine;
  final VoidCallback onCreate;
  final VoidCallback onOpen;

  const _MorningRoutineCard({
    required this.loading,
    required this.routine,
    required this.onCreate,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final isSet = routine != null;
    return Card(
      color: isSet ? Colors.white : Colors.white10,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: isSet ? Colors.transparent : Colors.white24),
      ),
      child: ListTile(
        leading: loading
            ? const SizedBox(
                width: 32,
                height: 32,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(
                Icons.wb_sunny,
                color: isSet ? Colors.orange : Colors.white54,
              ),
        title: Text(
          'Morning Routine',
          style: TextStyle(
            color: isSet ? Colors.black87 : Colors.white70,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          isSet
              ? (routine!.description ?? 'Start your day with intention.')
              : 'Set up a morning routine to group your wake-up habits.',
          style: TextStyle(color: isSet ? Colors.black54 : Colors.white54),
        ),
        trailing: isSet
            ? const Icon(Icons.chevron_right)
            : const Icon(Icons.radio_button_unchecked, color: Colors.white38),
        onTap: loading ? null : (isSet ? onOpen : onCreate),
      ),
    );
  }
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
