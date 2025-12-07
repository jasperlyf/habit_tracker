import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:habit_tracker/app/theme.dart';
import 'package:habit_tracker/core/database/daos/habit_dao.dart';
import 'package:habit_tracker/core/database/app_database.dart';
import 'package:habit_tracker/core/database/database_provider.dart';
import 'package:habit_tracker/features/habits/presentation/bloc/habit_detail_bloc.dart';
import 'package:intl/intl.dart';

class HabitDetailPage extends StatelessWidget {
  const HabitDetailPage({super.key, required this.habitId});

  final int habitId;

  @override
  Widget build(BuildContext context) {
    final dao = HabitDao(DatabaseProvider.instance);
    return BlocProvider(
      create: (_) => HabitDetailBloc(habitDao: dao)
        ..add(HabitDetailRequested(habitId)),
      child: const _HabitDetailView(),
    );
  }
}

class _HabitDetailView extends StatelessWidget {
  const _HabitDetailView();

  @override
  Widget build(BuildContext context) {
    final tokens = AppTheme.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        child: BlocBuilder<HabitDetailBloc, HabitDetailState>(
          builder: (context, state) {
            switch (state.status) {
              case HabitDetailStatus.initial:
              case HabitDetailStatus.loading:
                return const Center(child: CircularProgressIndicator());
              case HabitDetailStatus.failure:
                return Center(
                  child: Text(state.errorMessage ?? 'Habit not found'),
                );
              case HabitDetailStatus.success:
                final habit = state.habit!;
                final icon =
                    (habit.icon ?? habit.name.substring(0, 1)).toUpperCase();
                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new_rounded),
                          color: theme.colorScheme.onBackground,
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        Text(
                          'Habit Details',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () => _handleUpdate(context, habit),
                          child: const Text('Update'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: tokens.surface,
                        borderRadius: tokens.cardRadius,
                        border: Border.all(color: tokens.accent.withOpacity(0.2)),
                      ),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 36,
                            backgroundColor: tokens.inputFill,
                            child: Text(
                              icon,
                              style: const TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            habit.name,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Daily reminder',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: _MetricTile(
                            label: 'Day streak',
                            value: '0',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _MetricTile(
                            label: 'Total days',
                            value: '${_daysSince(habit.createdAt)}',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _MetricTile(
                            label: 'Success',
                            value: '—',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _ScheduleCard(
                      tokens: tokens,
                      description: habit.description ?? 'No schedule yet.',
                    ),
                    const SizedBox(height: 24),
                    _Section(
                      title: 'Description',
                      body: habit.description ?? 'Describe this habit soon.',
                    ),
                    const SizedBox(height: 24),
                    _SettingsSection(tokens: tokens),
                    const SizedBox(height: 24),
                    _DangerZone(onDelete: () => _handleDelete(context, habit)),
                    const SizedBox(height: 24),
                    _Section(
                      title: 'Notes',
                      body: 'Add notes or reflections about this habit.',
                    ),
                  ],
                );
            }
          },
        ),
      ),
    );
  }

  int _daysSince(int createdAt) {
    final created =
        DateTime.fromMillisecondsSinceEpoch(createdAt).toUtc();
    final today = DateTime.now().toUtc();
    return today.difference(created).inDays + 1;
  }

  void _handleUpdate(BuildContext context, Habit habit) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Update flow for "${habit.name}" coming soon.')),
    );
  }

  void _handleDelete(BuildContext context, Habit habit) {
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Delete habit?'),
          content: Text(
            'Are you sure you want to delete "${habit.name}"? This can\'t be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(ctx).pop();
                final dao = HabitDao(DatabaseProvider.instance);
                await dao.deleteHabit(habit.id);
                if (context.mounted) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('"${habit.name}" deleted')),
                  );
                }
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTheme.of(context);
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: tokens.cardRadius,
        border: Border.all(color: tokens.accent.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({
    required this.tokens,
    required this.description,
  });

  final AppThemeData tokens;
  final String description;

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
          Text(
            'Schedule',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTheme.of(context);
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
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(body, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.tokens});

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
          Text(
            'Settings',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            value: true,
            onChanged: (_) {},
            title: const Text('Reminder'),
            subtitle: const Text('6:00 AM daily'),
            contentPadding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }
}

class _DangerZone extends StatelessWidget {
  const _DangerZone({required this.onDelete});

  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTheme.of(context);
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: tokens.cardRadius,
        border: Border.all(color: Colors.red.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Danger Zone',
            style: theme.textTheme.titleMedium?.copyWith(color: Colors.red),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: onDelete,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,
                side: const BorderSide(color: Colors.red),
              ),
              child: const Text('Delete Habit'),
            ),
          ),
        ],
      ),
    );
  }
}
