import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../bloc/routine_bloc.dart';
import '../bloc/routine_event.dart';
import '../bloc/routine_state.dart';
import '../../data/models/routine_model.dart';
import '../../data/supabase_routine_service.dart';
import 'routine_detail_page.dart';

class RoutinePage extends StatefulWidget {
  const RoutinePage({super.key});

  @override
  State<RoutinePage> createState() => _RoutinePageState();
}

class _RoutinePageState extends State<RoutinePage> {
  final _supabaseService = SupabaseRoutineService();

  Future<void> _openCreate(
    BuildContext context, {
    String? initialName,
    bool openDetailAfterCreate = false,
  }) async {
    final created = await context.pushNamed<bool>(
      'routine-create',
      extra: {
        'bloc': context.read<RoutineBloc>(),
        if (initialName != null) 'initialName': initialName,
      },
    );
    if (created == true && mounted) {
      await Future.delayed(const Duration(milliseconds: 50));
      await context.read<RoutineBloc>().stream.firstWhere(
        (s) => s is! RoutineLoading,
      );
      context.read<RoutineBloc>().add(LoadRoutines());
      if (openDetailAfterCreate) {
        final state = context.read<RoutineBloc>().state;
        if (state is RoutineLoaded) {
          final match = state.routines
              .where(
                (r) => initialName != null
                    ? r.name == initialName
                    : r.id == state.routines.last.id,
              )
              .cast<RoutineModel?>()
              .firstWhere((r) => r != null, orElse: () => null);
          if (match != null && mounted) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => BlocProvider.value(
                  value: context.read<RoutineBloc>(),
                  child: RoutineDetailPage(routineId: match.id),
                ),
              ),
            );
          }
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: BlocBuilder<RoutineBloc, RoutineState>(
          builder: (context, state) {
            if (state is RoutineLoading) {
              return const Center(
                child: CircularProgressIndicator(color: Colors.white),
              );
            }
            if (state is RoutineError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Unable to load routines',
                      style: TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () =>
                          context.read<RoutineBloc>().add(LoadRoutines()),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              );
            }
            if (state is RoutineLoaded) {
              final routines = state.routines;
              final totalItems = routines.length + 1;
              return GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.85,
                ),
                itemCount: totalItems,
                itemBuilder: (context, index) {
                  if (index == routines.length) {
                    return _CreateRoutineCard(onTap: () => _openCreate(context));
                  }
                  final r = routines[index];
                  return Card(
                    color: const Color(0xFF1B1E23),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => BlocProvider.value(
                              value: context.read<RoutineBloc>(),
                              child: RoutineDetailPage(routineId: r.id),
                            ),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: const Color(0xFF2E3340),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                r.name.isNotEmpty
                                    ? r.name.substring(0, 1).toUpperCase()
                                    : '?',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 18,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              r.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              r.description ?? 'No description',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                            Align(
                              alignment: Alignment.bottomRight,
                              child: IconButton(
                                icon: const Icon(Icons.delete, size: 18),
                                onPressed: () async {
                                  final confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: const Text('Delete routine?'),
                                      content: Text(
                                        'Are you sure you want to delete "${r.name}"?',
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.of(ctx).pop(false),
                                          child: const Text('Cancel'),
                                        ),
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.of(ctx).pop(true),
                                          child: const Text('Delete'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (confirm == true) {
                                    context
                                        .read<RoutineBloc>()
                                        .add(DeleteRoutineEvent(r.id));
                                    await _supabaseService.deleteRoutine(
                                      localId: r.id,
                                      title: r.name,
                                    );
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}

class _CreateRoutineCard extends StatelessWidget {
  final VoidCallback onTap;
  const _CreateRoutineCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white10,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Colors.white24),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.add, color: Colors.white70),
              SizedBox(height: 6),
              Text(
                'Create routine',
                style: TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
