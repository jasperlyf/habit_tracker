import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../bloc/routine_bloc.dart';
import '../bloc/routine_event.dart';
import '../bloc/routine_state.dart';
import '../../data/models/routine_model.dart';
import 'routine_detail_page.dart';

class RoutinePage extends StatefulWidget {
  const RoutinePage({super.key});

  @override
  State<RoutinePage> createState() => _RoutinePageState();
}

class _RoutinePageState extends State<RoutinePage> {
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
              .where((r) => initialName != null
                  ? r.name == initialName
                  : r.id == state.routines.last.id)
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
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.white,
        foregroundColor: Theme.of(context).primaryColor,
        onPressed: () => _openCreate(context),
        child: const Icon(Icons.add),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.max,
            children: [
              const Icon(Icons.repeat, size: 56, color: Colors.white),
              const SizedBox(height: 12),
              const Text(
                'Routines',
                style: TextStyle(fontSize: 18, color: Colors.white),
              ),
              const SizedBox(height: 8),
              const Text(
                'Create and manage routines here.',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Create routine'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Theme.of(context).primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => _openCreate(context),
              ),
              const SizedBox(height: 20),
              Flexible(
                child: BlocBuilder<RoutineBloc, RoutineState>(
                  builder: (context, state) {
                    if (state is RoutineLoading) {
                      return const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      );
                    }
                    if (state is RoutineError) {
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Unable to load routines',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: Colors.white70),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () => context
                                .read<RoutineBloc>()
                                .add(LoadRoutines()),
                            child: const Text('Retry'),
                          ),
                        ],
                      );
                    }
                    if (state is RoutineLoaded) {
                      final List<RoutineModel> routines = state.routines;
                      final morning = routines
                          .where((r) => r.name == 'Morning Routine')
                          .cast<RoutineModel?>()
                          .firstWhere((r) => r != null, orElse: () => null);
                      final evening = routines
                          .where((r) => r.name == 'Evening Routine')
                          .cast<RoutineModel?>()
                          .firstWhere((r) => r != null, orElse: () => null);
                      final others = routines
                          .where((r) =>
                              r.name != 'Morning Routine' &&
                              r.name != 'Evening Routine')
                          .toList();

                      return ListView(
                        children: [
                          _RoutineCard(
                            title: 'Morning Routine',
                            description:
                                'Start your day with intention and energy.',
                            routine: morning,
                            onCreate: () => _openCreate(
                              context,
                              initialName: 'Morning Routine',
                              openDetailAfterCreate: true,
                            ),
                            onOpen: () {
                              if (morning != null) {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => BlocProvider.value(
                                      value: context.read<RoutineBloc>(),
                                      child: RoutineDetailPage(
                                          routineId: morning.id),
                                    ),
                                  ),
                                );
                              }
                            },
                          ),
                          const SizedBox(height: 8),
                          _RoutineCard(
                            title: 'Evening Routine',
                            description:
                                'Wind down, reflect, and prepare for tomorrow.',
                            routine: evening,
                            onCreate: () => _openCreate(
                              context,
                              initialName: 'Evening Routine',
                              openDetailAfterCreate: true,
                            ),
                            onOpen: () {
                              if (evening != null) {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => BlocProvider.value(
                                      value: context.read<RoutineBloc>(),
                                      child: RoutineDetailPage(
                                          routineId: evening.id),
                                    ),
                                  ),
                                );
                              }
                            },
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Other routines',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (others.isEmpty)
                            const Padding(
                              padding: EdgeInsets.only(top: 12.0),
                              child: Text(
                                'No other routines yet',
                                style: TextStyle(color: Colors.white70),
                              ),
                            ),
                          ...others.map(
                            (r) => Padding(
                              padding: const EdgeInsets.only(bottom: 8.0),
                              child: Card(
                                color: Colors.white,
                                child: ListTile(
                                  title: Text(r.name),
                                  subtitle: r.description != null
                                      ? Text(r.description!)
                                      : null,
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => BlocProvider.value(
                                          value: context.read<RoutineBloc>(),
                                          child: RoutineDetailPage(
                                            routineId: r.id,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                  trailing: IconButton(
                                    icon: const Icon(Icons.delete),
                                    onPressed: () => context
                                        .read<RoutineBloc>()
                                        .add(DeleteRoutineEvent(r.id)),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoutineCard extends StatelessWidget {
  final String title;
  final String description;
  final RoutineModel? routine;
  final VoidCallback onCreate;
  final VoidCallback onOpen;

  const _RoutineCard({
    required this.title,
    required this.description,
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
        side: BorderSide(
          color: isSet ? Colors.transparent : Colors.white24,
        ),
      ),
      child: ListTile(
        title: Text(
          title,
          style: TextStyle(
            color: isSet ? Colors.black87 : Colors.white70,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          isSet ? (routine!.description ?? description) : description,
          style: TextStyle(
            color: isSet ? Colors.black54 : Colors.white54,
          ),
        ),
        trailing: isSet
            ? const Icon(Icons.chevron_right)
            : const Icon(Icons.radio_button_unchecked, color: Colors.white38),
        onTap: isSet ? onOpen : onCreate,
      ),
    );
  }
}
