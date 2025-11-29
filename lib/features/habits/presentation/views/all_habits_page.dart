import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:habit_tracker/features/habits/presentation/bloc/habits_bloc.dart';
import 'package:habit_tracker/features/habits/presentation/bloc/habits_event.dart';
import 'package:habit_tracker/features/habits/presentation/bloc/habits_state.dart';
import 'package:habit_tracker/features/habits/presentation/views/habit_detail_page.dart';
import 'package:habit_tracker/features/habits/presentation/views/create_habit_page.dart';
import 'package:habit_tracker/features/habits/domain/entities/habit.dart';

class AllHabitsPage extends StatelessWidget {
  const AllHabitsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Habits'),
      ),
      body: BlocBuilder<HabitsBloc, HabitsState>(
        builder: (context, state) {
          if (state is HabitsLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is HabitsLoaded) {
            final habits = state.habits;
            if (habits.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('No habits yet'),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const CreateHabitPage(),
                          ),
                        );
                        if (context.mounted) {
                          context.read<HabitsBloc>().add(LoadHabits());
                        }
                      },
                      child: const Text('Create habit'),
                    ),
                  ],
                ),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: habits.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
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
                    subtitle: Text(
                      'Progress: ${h.completions}/${h.masteryTarget}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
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
            );
          }
          if (state is HabitError) {
            return Center(child: Text('Error: ${state.message}'));
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
