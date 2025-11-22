import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/routine_bloc.dart';
import '../bloc/routine_state.dart';
import '../bloc/routine_event.dart';
import '../../data/models/routine_model.dart';

class RoutineDetailPage extends StatefulWidget {
  final int routineId;
  const RoutineDetailPage({super.key, required this.routineId});

  @override
  State<RoutineDetailPage> createState() => _RoutineDetailPageState();
}

class _RoutineDetailPageState extends State<RoutineDetailPage> {
  List<RoutineActivity> _activities = [];
  bool _activitiesInitialized = false;
  String? _pendingName;
  String? _pendingDescription;
  final _nameController = TextEditingController();
  final _descController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _addActivity(BuildContext context, RoutineModel routine) async {
    final nameCtrl = TextEditingController();
    final minutesCtrl = TextEditingController(text: '5');

    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF2F2F3C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
            left: 16,
            right: 16,
            top: 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Add Activity',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Activity name',
                  labelStyle: const TextStyle(color: Colors.white70),
                  filled: true,
                  fillColor: const Color(0xFF3C4252),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: minutesCtrl,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Minutes',
                  labelStyle: const TextStyle(color: Colors.white70),
                  filled: true,
                  fillColor: const Color(0xFF3C4252),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: () {
                    final title = nameCtrl.text.trim();
                    final mins = int.tryParse(minutesCtrl.text.trim()) ?? 5;
                    if (title.isEmpty) return;
                    Navigator.of(ctx).pop({
                      'title': title,
                      'minutes': mins,
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF49526B),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Add'),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (result != null) {
      final title = result['title'] as String;
      final minutes = result['minutes'] as int;
      final updated = List<RoutineActivity>.from(_activities)
        ..add(
          RoutineActivity(
            id: DateTime.now().microsecondsSinceEpoch,
            title: title,
            minutes: minutes,
          ),
        );
      _save(routine, updated);
    }
  }

  void _save(RoutineModel routine, List<RoutineActivity> activities) {
    setState(() {
      _activities = activities;
    });
    final updated = routine.copyWith(activities: activities);
    context.read<RoutineBloc>().add(UpdateRoutineEvent(updated));
  }

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFF2F2F3C);
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text('Routine Details'),
        backgroundColor: background,
        surfaceTintColor: background,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF49526B),
        foregroundColor: Colors.white,
        onPressed: () {
          final bloc = context.read<RoutineBloc>();
          final state = bloc.state;
          if (state is RoutineLoaded) {
            final maybe = state.routines
                .where((r) => r.id == widget.routineId)
                .cast<RoutineModel?>()
                .firstWhere((r) => r != null, orElse: () => null);
            if (maybe != null) {
              _addActivity(context, maybe);
            }
          }
        },
        child: const Icon(Icons.add),
      ),
      body: BlocBuilder<RoutineBloc, RoutineState>(
        builder: (context, state) {
          if (state is RoutineLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is RoutineError) {
            return Center(
              child: Text(
                'Error: ${state.message}',
                style: const TextStyle(color: Colors.white),
              ),
            );
          }
          if (state is RoutineLoaded) {
            final routine = state.routines
                .where((r) => r.id == widget.routineId)
                .cast<RoutineModel?>()
                .firstWhere((r) => r != null, orElse: () => null);
            if (routine == null) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Routine not found',
                      style: TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Back'),
                    ),
                  ],
                ),
              );
            }
            if (!_activitiesInitialized) {
              _activities = List<RoutineActivity>.from(routine.activities);
              _activitiesInitialized = true;
              _pendingName = routine.name;
              _pendingDescription = routine.description;
            }

            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _nameController
                      ..text = _pendingName ?? routine.name,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Routine name',
                      labelStyle: const TextStyle(color: Colors.white70),
                      filled: true,
                      fillColor: const Color(0xFF3C4252),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onChanged: (v) => _pendingName = v,
                    onSubmitted: (v) {
                      final updated = routine.copyWith(
                        name: v.trim().isEmpty ? routine.name : v.trim(),
                      );
                      context
                          .read<RoutineBloc>()
                          .add(UpdateRoutineEvent(updated));
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _descController
                      ..text = _pendingDescription ?? routine.description ?? '',
                    maxLines: 2,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Description (optional)',
                      labelStyle: const TextStyle(color: Colors.white70),
                      filled: true,
                      fillColor: const Color(0xFF3C4252),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onChanged: (v) => _pendingDescription = v,
                    onSubmitted: (v) {
                      final updated = routine.copyWith(
                        description: v.trim().isEmpty ? null : v.trim(),
                      );
                      context
                          .read<RoutineBloc>()
                          .add(UpdateRoutineEvent(updated));
                    },
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Activities',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: _activities.isEmpty
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                'No activities yet',
                                style: TextStyle(color: Colors.white70),
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton.icon(
                                icon: const Icon(Icons.add),
                                label: const Text('Add your first activity'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF49526B),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () => _addActivity(context, routine),
                              ),
                            ],
                          )
                        : ReorderableListView.builder(
                            itemCount: _activities.length,
                            onReorder: (oldIndex, newIndex) {
                              setState(() {
                                if (newIndex > oldIndex) newIndex -= 1;
                                final item = _activities.removeAt(oldIndex);
                                _activities.insert(newIndex, item);
                              });
                              _save(routine, _activities);
                            },
                            itemBuilder: (context, index) {
                              final activity = _activities[index];
                              return Card(
                                key: ValueKey(activity.id),
                                color: const Color(0xFF3C4252),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: ListTile(
                                  title: Text(
                                    activity.title,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${activity.minutes} min',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                    ),
                                  ),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.white),
                                    onPressed: () {
                                      final updated = List<RoutineActivity>.from(_activities)
                                        ..removeAt(index);
                                      _save(routine, updated);
                                    },
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
