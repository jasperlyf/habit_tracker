import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:habit_tracker/app/theme.dart';
import 'package:habit_tracker/core/database/app_database.dart';
import 'package:habit_tracker/core/database/daos/routine_dao.dart';
import 'package:habit_tracker/core/database/database_provider.dart';
import 'package:habit_tracker/core/database/daos/habit_dao.dart';
import 'package:habit_tracker/core/database/app_database.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:habit_tracker/features/routines/presentation/bloc/routine_activity_detail_bloc.dart';
import 'package:intl/intl.dart';

class RoutineActivityDetailPage extends StatelessWidget {
  const RoutineActivityDetailPage({
    super.key,
    required this.routineId,
    required this.itemId,
  });

  final int routineId;
  final int itemId;

  @override
  Widget build(BuildContext context) {
    final dao = RoutineDao(DatabaseProvider.instance);
    return BlocProvider(
      create: (_) => RoutineActivityDetailBloc(routineDao: dao)
        ..add(
          RoutineActivityDetailRequested(
            routineId: routineId,
            itemId: itemId,
          ),
        ),
      child: const _RoutineActivityDetailView(),
    );
  }
}

class _RoutineActivityDetailView extends StatelessWidget {
  const _RoutineActivityDetailView();

  @override
  Widget build(BuildContext context) {
    final tokens = AppTheme.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        child:
            BlocBuilder<RoutineActivityDetailBloc, RoutineActivityDetailState>(
          builder: (context, state) {
            switch (state.status) {
              case RoutineActivityDetailStatus.loading:
              case RoutineActivityDetailStatus.initial:
                return const Center(child: CircularProgressIndicator());
              case RoutineActivityDetailStatus.failure:
                return Center(
                  child: Text(state.errorMessage ?? 'Unable to load activity'),
                );
              case RoutineActivityDetailStatus.success:
                final detail = state.detail!;
                final routine = detail.routine;
                final item = detail.item;
                final icon = routine.icon ?? routine.name[0].toUpperCase();
                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new_rounded),
                          color: theme.colorScheme.onBackground,
                          onPressed: () => context.pop(),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Activity Details',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: tokens.surface,
                        borderRadius: tokens.cardRadius,
                        border: Border.all(
                          color: tokens.accent.withOpacity(0.2),
                        ),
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
                            item.title,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Part of ${routine.name}',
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
                          child: _InfoTile(
                            label: 'Order',
                            value: '#${item.position + 1}',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _InfoTile(
                            label: 'Duration',
                            value: '${item.durationMinutes} min',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _InfoTile(
                            label: 'Created',
                            value: _formatDate(item.createdAt),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _SectionCard(
                      title: 'Description',
                      body:
                          'Tap edit to add a custom description for this activity.',
                    ),
                    const SizedBox(height: 16),
                    _SectionCard(
                      title: 'Instructions',
                      body:
                          'List steps or reminders you want to follow for this activity.',
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => _makeHabit(context, detail),
                        child: const Text('Make it a Habit'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Remove flow coming soon.'),
                            ),
                          );
                        },
                        child: const Text('Remove from Routine'),
                      ),
                    ),
                  ],
                );
            }
          },
        ),
      ),
    );
  }

  String _formatDate(int timestamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    return DateFormat.yMMMd().format(date);
  }

  Future<void> _makeHabit(
    BuildContext context,
    RoutineItemDetail detail,
  ) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to save habits')),
      );
      return;
    }
    final habitDao = HabitDao(DatabaseProvider.instance);
    final now = DateTime.now().millisecondsSinceEpoch;
    await habitDao.createHabit(
      HabitsCompanion.insert(
        userId: user.id,
        name: detail.item.title,
        description: Value(detail.routine.description),
        icon: Value(detail.routine.icon),
        color: const Value(null),
        frequencyType: 'custom',
        frequencyValue: const Value(1),
        createdAt: now,
        updatedAt: now,
      ),
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('"${detail.item.title}" saved to habits')),
      );
    }
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.label,
    required this.value,
  });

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
          const SizedBox(height: 8),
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

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.body});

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
          Text(
            body,
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}
