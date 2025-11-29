import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:habit_tracker/features/habits/domain/entities/habit.dart';
import 'package:habit_tracker/features/habits/presentation/bloc/habits_bloc.dart';
import 'package:habit_tracker/features/habits/presentation/bloc/habits_event.dart';
import 'package:habit_tracker/features/routines/data/supabase_routine_habit_service.dart';

class HabitDetailPage extends StatelessWidget {
  final Habit habit;
  const HabitDetailPage({super.key, required this.habit});

  Future<void> _deleteHabit(BuildContext context) async {
    final bloc = context.read<HabitsBloc>();
    final routineId = habit.routineId;
    if (routineId != null) {
      // Remove from routine_habits as well.
      try {
        final service = SupabaseRoutineHabitService();
        final activities = await service.fetchActivities(routineId);
        final filtered = activities
            .where(
              (a) =>
                  a['habitId']?.toString() != habit.id &&
                  a['habit_id']?.toString() != habit.id,
            )
            .toList();
        await service.replaceActivities(
          routineId: routineId,
          activities: filtered,
        );
      } catch (_) {
        // ignore errors to keep UI responsive
      }
    }
    bloc.add(DeleteHabit(habit.id));
    if (context.mounted) Navigator.of(context).pop();
  }

  void _confirmDelete(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete habit?'),
        content: const Text(
          'This will remove the habit. If it is linked to a routine, it will be unlinked too.',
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
      await _deleteHabit(context);
    }
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: Colors.white70,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final target = habit.masteryTarget <= 0 ? 1 : habit.masteryTarget;
    final progress =
        (habit.completions / target).clamp(0.0, 1.0).toDouble();
    final progressText =
        '${((progress) * 100).toStringAsFixed(0)}% (${habit.completions}/$target)';

    return Scaffold(
      backgroundColor: const Color(0xFF0F1114),
      appBar: AppBar(
        title: Text(habit.name),
        backgroundColor: const Color(0xFF0F1114),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: () => _confirmDelete(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              color: const Color(0xFF1E222B),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Progress',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 12,
                        backgroundColor: Colors.white12,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFF4CAF50),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      progressText,
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 12),
                    _row('Name', habit.name),
                    _row('Cue', habit.cue),
                    _row('Craving', habit.craving),
                    _row('Response', habit.response),
                    _row('Reward', habit.reward),
                    _row('Routine', habit.routineId ?? 'Loose habit'),
                    _row(
                      'Progress',
                      '${habit.completions}/${habit.masteryTarget}',
                    ),
                    _row(
                      'Focused',
                      habit.isFocused ? 'Yes' : 'No',
                    ),
                    _row(
                      'Created',
                      habit.createdAt.toLocal().toString(),
                    ),
                    _row(
                      'Updated',
                      habit.updatedAt.toLocal().toString(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
