import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:habit_tracker/features/habits/presentation/bloc/habits_bloc.dart';
import 'package:habit_tracker/features/habits/presentation/bloc/habits_state.dart';
import 'package:habit_tracker/features/habits/presentation/bloc/habits_event.dart';
import 'package:habit_tracker/features/habits/domain/entities/habit.dart';
import 'create_habit_page.dart';

class HabitsPage extends StatelessWidget {
  const HabitsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Habits')),
      body: BlocBuilder<HabitsBloc, HabitsState>(
        builder: (context, state) {
          if (state is HabitsLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is HabitsLoaded) {
            final List<Habit> habits = state.habits;
            final focused = habits.where((h) => h.isFocused).toList();

            return RefreshIndicator(
              onRefresh: () async {
                context.read<HabitsBloc>().add(LoadHabits());
              },
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    'Focused',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 140,
                    child: focused.isEmpty
                        ? Center(
                            child: Text(
                              'No focused habits',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          )
                        : ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: focused.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(width: 12),
                            itemBuilder: (context, i) =>
                                _HabitCard(habit: focused[i]),
                          ),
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
                      return Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          title: Text(
                            h.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(h.response),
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
                                icon: const Icon(
                                  Icons.check,
                                  color: Colors.green,
                                ),
                                onPressed: () {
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
