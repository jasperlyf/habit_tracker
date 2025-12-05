import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:habit_tracker/core/theme/app_theme.dart';
import 'package:habit_tracker/features/home/domain/entities/habit.dart';
import 'package:habit_tracker/features/home/presentation/bloc/habits_event.dart';
import 'package:habit_tracker/features/home/presentation/bloc/habits_bloc.dart';
import 'package:habit_tracker/core/constants.dart' as core;
import 'package:habit_tracker/features/auth/data/supabase_profile_service.dart';
import 'package:habit_tracker/core/widgets/app_pickers.dart';

class CreateHabitPage extends StatefulWidget {
  const CreateHabitPage({super.key});

  @override
  State<CreateHabitPage> createState() => _CreateHabitPageState();
}

class _CreateHabitPageState extends State<CreateHabitPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _responseCtrl = TextEditingController();
  core.Frequency _frequency = core.Frequency.daily;
  bool _isFocused = false;
  int _masteryTarget = 21;
  bool _loadingProfile = false;
  TimeOfDay _startTime = const TimeOfDay(hour: 12, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 13, minute: 0);

  @override
  void initState() {
    super.initState();
    _loadProfileTarget();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _responseCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProfileTarget() async {
    setState(() => _loadingProfile = true);
    try {
      final svc = SupabaseProfileService();
      final profile = await svc.fetchCurrentProfile();
      final mt = profile?['mastery_target'];
      if (mt is int && mt > 0) {
        _masteryTarget = mt;
      }
      final startIso = profile?['default_start_time']?.toString();
      final endIso = profile?['default_end_time']?.toString();
      final parsedStart = _parseTimeOfDay(startIso);
      final parsedEnd = _parseTimeOfDay(endIso);
      if (parsedStart != null) _startTime = parsedStart;
      if (parsedEnd != null && _isAfter(parsedEnd, _startTime)) {
        _endTime = parsedEnd;
      }
    } catch (_) {
      // ignore fetch errors; keep default
    } finally {
      if (mounted) setState(() => _loadingProfile = false);
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    // Let the repository assign a proper UUID for Supabase by leaving id empty.
    const id = '';
    final now = DateTime.now();
    final habit = Habit(
      id: id,
      name: _nameCtrl.text.trim(),
      response: _responseCtrl.text.trim(),
      frequency: _frequency,
      completions: 0,
      isFocused: _isFocused,
      isLooseHabit: true,
      masteryTarget: _masteryTarget,
      startTime: _timeOfDayToDateTime(_startTime),
      endTime: _timeOfDayToDateTime(_endTime),
      createdAt: now,
      updatedAt: now,
    );

    context.read<HabitsBloc>().add(AddHabit(habit));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Create Habit')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Habit name', style: AppTheme.cardSubtitle),
                      TextFormField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          hintText: 'e.g. Morning meditation',
                          border: InputBorder.none,
                          isDense: true,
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
                _Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Behavior / Response',
                        style: AppTheme.cardSubtitle,
                      ),
                      TextFormField(
                        controller: _responseCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          hintText: 'Optional reminder text',
                          border: InputBorder.none,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Time window', style: AppTheme.cardSubtitle),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: AppTimeField(
                              label: 'Start',
                              value: _startTime.format(context),
                              onTap: () async {
                                final picked = await showAppCupertinoTimePicker(
                                  context,
                                  initialTime: _startTime,
                                );
                                if (picked != null) {
                                  setState(() {
                                    _startTime = picked;
                                    if (!_isAfter(_endTime, _startTime)) {
                                      _endTime = _addMinutes(_startTime, 30);
                                    }
                                  });
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: AppTimeField(
                              label: 'End',
                              value: _endTime.format(context),
                              onTap: () async {
                                final picked = await showAppCupertinoTimePicker(
                                  context,
                                  initialTime: _endTime,
                                );
                                if (picked != null &&
                                    _isAfter(picked, _startTime)) {
                                  setState(() => _endTime = picked);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _Card(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Mastery target',
                              style: AppTheme.cardSubtitle,
                            ),
                            const SizedBox(height: 4),
                            _loadingProfile
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    '$_masteryTarget times',
                                    style: AppTheme.cardTitle,
                                  ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _Card(
                  child: DropdownButtonFormField<core.Frequency>(
                    dropdownColor: AppTheme.surface,
                    style: AppTheme.cardTitle,
                    decoration: const InputDecoration(
                      labelText: 'Frequency',
                      border: InputBorder.none,
                    ),
                    value: _frequency,
                    items: core.Frequency.values
                        .map(
                          (f) => DropdownMenuItem(
                            value: f,
                            child: Text(_frequencyToLabel(f)),
                          ),
                        )
                        .toList(),
                    onChanged: (v) =>
                        setState(() => _frequency = v ?? core.Frequency.daily),
                  ),
                ),
                const SizedBox(height: 12),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    textStyle: AppTheme.cardTitle.copyWith(fontSize: 15),
                  ),
                  child: const Text('Create'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  TimeOfDay? _parseTimeOfDay(String? iso) {
    if (iso == null || iso.isEmpty) return null;
    final dt = DateTime.tryParse(iso);
    if (dt == null) return null;
    final local = dt.toLocal();
    return TimeOfDay(hour: local.hour, minute: local.minute);
  }

  bool _isAfter(TimeOfDay a, TimeOfDay b) {
    final ma = a.hour * 60 + a.minute;
    final mb = b.hour * 60 + b.minute;
    return ma > mb;
  }

  TimeOfDay _addMinutes(TimeOfDay time, int minutes) {
    final total = time.hour * 60 + time.minute + minutes;
    final hour = (total ~/ 60) % 24;
    final minute = total % 60;
    return TimeOfDay(hour: hour, minute: minute);
  }

  DateTime _timeOfDayToDateTime(TimeOfDay time) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, time.hour, time.minute);
  }

  static String _frequencyToLabel(core.Frequency f) {
    switch (f) {
      case core.Frequency.daily:
        return 'Daily';
      case core.Frequency.weekly:
        return 'Weekly';
      case core.Frequency.custom:
        return 'Custom';
    }
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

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
