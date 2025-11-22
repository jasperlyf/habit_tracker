import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../bloc/routine_bloc.dart';
import '../bloc/routine_event.dart';
import '../bloc/routine_state.dart';
import '../../data/models/routine_model.dart';

class RoutinePage extends StatefulWidget {
  const RoutinePage({super.key});

  @override
  State<RoutinePage> createState() => _RoutinePageState();
}

class _RoutinePageState extends State<RoutinePage> {
  Future<void> _openCreate(BuildContext context) async {
    final created = await context.pushNamed<bool>(
      'routine-create',
      extra: {'bloc': context.read<RoutineBloc>()},
    );
    if (created == true && mounted) {
      context.read<RoutineBloc>().add(LoadRoutines());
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
                      if (routines.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.only(top: 12.0),
                          child: Text(
                            'No routines yet',
                            style: TextStyle(color: Colors.white70),
                          ),
                        );
                      }
                      return ListView.separated(
                        shrinkWrap: true,
                        itemCount: routines.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final r = routines[index];
                          return Card(
                            color: Colors.white,
                            child: ListTile(
                              title: Text(r.name),
                              subtitle: r.description != null
                                  ? Text(r.description!)
                                  : null,
                              trailing: IconButton(
                                icon: const Icon(Icons.delete),
                                onPressed: () => context
                                    .read<RoutineBloc>()
                                    .add(DeleteRoutineEvent(r.id)),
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
            ],
          ),
        ),
      ),
    );
  }
}
