import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:habit_tracker/core/theme/app_theme.dart';
import 'package:habit_tracker/core/theme/app_theme.dart';
import '../../data/models/routine_model.dart';
import '../bloc/routine_bloc.dart';
import '../bloc/routine_event.dart';
import 'package:uuid/uuid.dart';

class CreateRoutinePage extends StatefulWidget {
  final String? initialName;
  const CreateRoutinePage({Key? key, this.initialName}) : super(key: key);

  @override
  State<CreateRoutinePage> createState() => _CreateRoutinePageState();
}

class _CreateRoutinePageState extends State<CreateRoutinePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _activityCtrl = TextEditingController();
  final List<String> _activities = [];
  final _uuid = const Uuid();

  String _timeToIso(TimeOfDay t) {
    final now = DateTime.now();
    final dt = DateTime(now.year, now.month, now.day, t.hour, t.minute);
    return dt.toUtc().toIso8601String();
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialName != null) {
      _nameCtrl.text = widget.initialName!;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _activityCtrl.dispose();
    super.dispose();
  }

  void _addActivity() {
    final text = _activityCtrl.text.trim();
    if (text.isEmpty) return;
    final now = TimeOfDay.now();
    final end = TimeOfDay(
      hour: (now.hour + ((now.minute + 15) ~/ 60)) % 24,
      minute: (now.minute + 15) % 60,
    );
    setState(() {
      _activities.add(text);
      _activityCtrl.clear();
    });
    // store metadata in activities list at submit time
    // (only title list kept here)
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final name = _nameCtrl.text.trim();
    final desc = _descCtrl.text.trim();
    final now = DateTime.now();
    final routine = RoutineModel(
      id: _uuid.v4(), // temporary; Supabase will return its own on reload
      name: name,
      description: desc.isEmpty ? null : desc,
      createdAt: now,
      activities: _activities
          .asMap()
          .entries
          .map(
            (entry) => {
              'id': _uuid.v4(),
              'habitId': null,
              'name': entry.value,
              'position': entry.key + 1,
              'start_time': _timeToIso(TimeOfDay.now()),
              'end_time': _timeToIso(
                TimeOfDay(
                  hour:
                      (TimeOfDay.now().hour +
                          ((TimeOfDay.now().minute + 15) ~/ 60)) %
                      24,
                  minute: (TimeOfDay.now().minute + 15) % 60,
                ),
              ),
              'isGood': true,
              'workOn': false,
              'minutes': 15,
              'description': '',
            },
          )
          .toList(),
    );

    if (!mounted) return;
    context.read<RoutineBloc>().add(AddRoutineEvent(routine));
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Create Routine')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _RoutineCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Routine name', style: AppTheme.cardSubtitle),
                      TextFormField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          hintText: 'e.g. Morning routine',
                          border: InputBorder.none,
                        ),
                        style: AppTheme.cardTitle,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Name required'
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _RoutineCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Description', style: AppTheme.cardSubtitle),
                      TextFormField(
                        controller: _descCtrl,
                        decoration: const InputDecoration(
                          hintText: 'Optional description',
                          border: InputBorder.none,
                        ),
                        maxLines: 3,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _RoutineCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text('Activities', style: AppTheme.cardTitle),
                          const Spacer(),
                          Text(
                            '${_activities.length} added',
                            style: AppTheme.cardSubtitle,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_activities.isEmpty)
                        const Text(
                          'Add at least one activity to your routine.',
                          style: AppTheme.cardSubtitle,
                        )
                      else
                        ReorderableListView(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          onReorder: (oldIndex, newIndex) {
                            setState(() {
                              if (newIndex > oldIndex) newIndex -= 1;
                              final item = _activities.removeAt(oldIndex);
                              _activities.insert(newIndex, item);
                            });
                          },
                          children: _activities
                              .asMap()
                              .entries
                              .map(
                                (entry) => Container(
                                  key: ValueKey(entry.value),
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    color: AppTheme.background,
                                    border: Border.all(color: Colors.white12),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.drag_indicator,
                                        color: Colors.white54,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          entry.value,
                                          style: AppTheme.cardTitle,
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.close,
                                          color: Colors.white54,
                                        ),
                                        onPressed: () => setState(
                                          () => _activities.removeAt(entry.key),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _activityCtrl,
                        decoration: const InputDecoration(
                          hintText: 'Activity name',
                          border: InputBorder.none,
                        ),
                        onSubmitted: (_) => _addActivity(),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: OutlinedButton.icon(
                          onPressed: _addActivity,
                          icon: const Icon(Icons.add),
                          label: const Text('Add activity'),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Activities will be completed in order. Drag to reorder.',
                        style: AppTheme.cardSubtitle,
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'You can fill in full activity details after creating the routine.',
                        style: AppTheme.cardSubtitle,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('Create Routine'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoutineCard extends StatelessWidget {
  final Widget child;
  const _RoutineCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppTheme.cardPadding,
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: AppTheme.cardRadius,
        border: Border.all(color: Colors.white12),
      ),
      child: child,
    );
  }
}
