import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:habit_tracker/app/app_theme.dart';
import 'package:habit_tracker/core/database/daos/routine_dao.dart';
import 'package:habit_tracker/core/database/database_provider.dart';
import 'package:habit_tracker/features/routines/presentation/bloc/routine_detail_bloc.dart';
import 'package:intl/intl.dart';
import 'package:habit_tracker/core/database/daos/routine_dao.dart';

class RoutineDetailPage extends StatelessWidget {
  const RoutineDetailPage({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context) {
    final dao = RoutineDao(DatabaseProvider.instance);
    return BlocProvider(
      create: (_) =>
          RoutineDetailBloc(routineDao: dao)..add(RoutineDetailRequested(id)),
      child: const _RoutineDetailView(),
    );
  }
}

class _RoutineDetailView extends StatelessWidget {
  const _RoutineDetailView();

  @override
  Widget build(BuildContext context) {
    final tokens = AppTheme.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        child: BlocBuilder<RoutineDetailBloc, RoutineDetailState>(
          builder: (context, state) {
            switch (state.status) {
              case RoutineDetailStatus.loading:
              case RoutineDetailStatus.initial:
                return const Center(child: CircularProgressIndicator());
              case RoutineDetailStatus.failure:
                return Center(
                  child: Text(state.errorMessage ?? 'Unable to load routine'),
                );
              case RoutineDetailStatus.success:
                final routine = state.routine!;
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
                            routine.routine.name,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () =>
                              _handleRoutineUpdate(context, routine),
                          child: const Text('Update'),
                        ),
                        TextButton(
                          onPressed: () =>
                              _handleRoutineDelete(context, routine),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.redAccent,
                          ),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _RoutineSummaryCard(routine: routine),
                    const SizedBox(height: 24),
                    Text(
                      'Activities',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ..._buildActivityTiles(context, routine),
                  ],
                );
            }
          },
        ),
      ),
    );
  }
}

void _handleRoutineUpdate(BuildContext context, RoutineWithItems routine) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('Update flow for "${routine.routine.name}" coming soon.'),
    ),
  );
}

void _handleRoutineDelete(BuildContext context, RoutineWithItems routine) {
  showDialog<void>(
    context: context,
    builder: (ctx) {
      return AlertDialog(
        title: const Text('Delete routine?'),
        content: Text(
          'Are you sure you want to delete "${routine.routine.name}"? '
          'This can\'t be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              final dao = RoutineDao(DatabaseProvider.instance);
              await dao.deleteRoutine(routine.routine.id);
              if (context.mounted) {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('"${routine.routine.name}" deleted')),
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

class _RoutineSummaryCard extends StatelessWidget {
  const _RoutineSummaryCard({required this.routine});

  final RoutineWithItems routine;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTheme.of(context);
    final theme = Theme.of(context);
    final start = _parseTime(routine.routine.scheduledTime);
    final totalMinutes = routine.items.fold<int>(
      0,
      (sum, item) => sum + item.durationMinutes,
    );
    final end = start?.add(Duration(minutes: totalMinutes));
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: tokens.cardRadius,
        border: Border.all(color: tokens.accent.withOpacity(0.3)),
      ),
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
                    'Start',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    start == null ? '--' : DateFormat.jm().format(start),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'End',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    end == null ? '--' : DateFormat.jm().format(end),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Duration: ${totalMinutes} min • ${routine.items.length} steps',
            style: theme.textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            routine.routine.description ?? 'No description provided.',
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _RoutineActivityTile extends StatelessWidget {
  const _RoutineActivityTile({
    required this.position,
    required this.title,
    this.onTap,
    this.durationMinutes,
    this.startTime,
    this.endTime,
  });

  final int position;
  final String title;
  final VoidCallback? onTap;
  final int? durationMinutes;
  final DateTime? startTime;
  final DateTime? endTime;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTheme.of(context);
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: tokens.cardRadius,
          border: Border.all(color: tokens.accent.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: tokens.inputFill,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Text(
                '$position',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (durationMinutes != null)
                  Text(
                    '${durationMinutes!} min',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                if (startTime != null && endTime != null)
                  Text(
                    '${DateFormat.jm().format(startTime!)} - ${DateFormat.jm().format(endTime!)}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
              ],
            ),
            if (onTap != null)
              Icon(Icons.chevron_right, color: tokens.textSecondary),
          ],
        ),
      ),
    );
  }
}

List<Widget> _buildActivityTiles(
  BuildContext context,
  RoutineWithItems routine,
) {
  final tiles = <Widget>[];
  final start = _parseTime(routine.routine.scheduledTime);
  var elapsed = 0;
  for (final item in routine.items) {
    final itemStart = start?.add(Duration(minutes: elapsed));
    final itemEnd = itemStart?.add(Duration(minutes: item.durationMinutes));
    elapsed += item.durationMinutes;
    tiles.add(
      _RoutineActivityTile(
        position: item.position + 1,
        title: item.title,
        onTap: () =>
            context.push('/routine/${routine.routine.id}/item/${item.id}'),
        durationMinutes: item.durationMinutes,
        startTime: itemStart,
        endTime: itemEnd,
      ),
    );
  }
  return tiles;
}

DateTime? _parseTime(String? time) {
  if (time == null || time.isEmpty) return null;
  final parts = time.split(':');
  if (parts.length != 2) return null;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return null;
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day, hour, minute);
}
