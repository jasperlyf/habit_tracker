import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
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
    final dt = DateTime(
      now.year,
      now.month,
      now.day,
      t.hour,
      t.minute,
    ).toLocal();
    return dt.toIso8601String();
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
      backgroundColor: const Color(0xFF0F1114),
      appBar: AppBar(title: const Text('Create Routine')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Routine name'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Name required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              const Text(
                'Activities',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _activityCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Activity name',
                      ),
                      onSubmitted: (_) => _addActivity(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _addActivity,
                    child: const Icon(Icons.add),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_activities.isEmpty)
                const Text(
                  'Add at least one activity to your routine.',
                  style: TextStyle(color: Colors.white70),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _activities.asMap().entries.map((entry) {
                    final i = entry.key;
                    final text = entry.value;
                    return Chip(
                      label: Text(text),
                      deleteIcon: const Icon(Icons.close, size: 16),
                      onDeleted: () {
                        setState(() => _activities.removeAt(i));
                      },
                      backgroundColor: Colors.white10,
                      labelStyle: const TextStyle(color: Colors.white),
                    );
                  }).toList(),
                ),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: _submit, child: const Text('Create')),
            ],
          ),
        ),
      ),
    );
  }
}
