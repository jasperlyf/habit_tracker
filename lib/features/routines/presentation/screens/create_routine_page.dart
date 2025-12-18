import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:habit_tracker/app/app_theme.dart';
import 'package:habit_tracker/core/database/daos/routine_dao.dart';
import 'package:habit_tracker/core/database/database_provider.dart';
import 'package:habit_tracker/core/widgets/app_pickers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CreateRoutinePage extends StatefulWidget {
  const CreateRoutinePage({super.key});

  @override
  State<CreateRoutinePage> createState() => _CreateRoutinePageState();
}

class _CreateRoutinePageState extends State<CreateRoutinePage> {
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _iconController = TextEditingController();
  final List<TextEditingController> _activityControllers = [
    TextEditingController(),
  ];
  final List<TextEditingController> _durationControllers = [
    TextEditingController(text: '5'),
  ];
  static const List<String> _scheduleOptions = [
    'Daily',
    'Weekdays',
    'Weekends',
    'Custom',
  ];
  String _scheduleOption = _scheduleOptions.first;
  TimeOfDay? _scheduledTime;
  int _lastTemplateIndex = -1;
  late final RoutineDao _routineDao;
  bool _saving = false;
  final Set<String> _existingRoutineNames = {};
  StreamSubscription<List<RoutineWithItems>>? _routineSub;

  bool get _canSubmit {
    if (_nameController.text.trim().isEmpty) return false;
    if (_scheduledTime == null) return false;
    return _activityControllers.any(
      (controller) => controller.text.trim().isNotEmpty,
    );
  }

  @override
  void initState() {
    super.initState();
    _routineDao = RoutineDao(DatabaseProvider.instance);
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      _routineSub = _routineDao.watchRoutines(user.id).listen((routines) {
        _existingRoutineNames
          ..clear()
          ..addAll(routines.map((r) => r.routine.name.toLowerCase()));
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _iconController.dispose();
    for (final controller in _activityControllers) {
      controller.dispose();
    }
    for (final controller in _durationControllers) {
      controller.dispose();
    }
    _routineSub?.cancel();
    super.dispose();
  }

  void _addActivity() {
    setState(() {
      _activityControllers.add(TextEditingController());
      _durationControllers.add(TextEditingController(text: '5'));
    });
  }

  void _removeActivity(int index) {
    if (_activityControllers.length == 1) return;
    setState(() {
      _activityControllers.removeAt(index).dispose();
      _durationControllers.removeAt(index).dispose();
    });
  }

  Future<void> _submit() async {
    if (!_canSubmit || _saving) return;
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to save routines')),
      );
      return;
    }
    final name = _nameController.text.trim();
    final description = _descriptionController.text.trim();
    final activities = _activityControllers
        .map((controller) => controller.text.trim())
        .where((value) => value.isNotEmpty)
        .toList();
    final durations = _durationControllers
        .map((controller) => int.tryParse(controller.text.trim()) ?? 5)
        .toList();
    if (_scheduledTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pick a start time for your routine')),
      );
      return;
    }
    if (activities.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one activity')),
      );
      return;
    }

    setState(() => _saving = true);
    FocusScope.of(context).unfocus();
    try {
      await _routineDao.createRoutine(
        userId: user.id,
        name: name,
        description: description.isEmpty ? null : description,
        icon: _iconController.text.trim().isEmpty
            ? null
            : _iconController.text.trim(),
        color: null,
        scheduledTime: _serializeTimeOfDay(_scheduledTime!),
        activities: activities,
        activityDurations: durations,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Routine "$name" created')));
      context.pop();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to save routine: $error')));
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  void _applyTemplate(_RoutineTemplate template) {
    _nameController.text = template.name;
    _descriptionController.text = template.description;
    if (_iconController.text.trim().isEmpty && template.icon != null) {
      _iconController.text = template.icon!;
    }
    for (final controller in _activityControllers) {
      controller.dispose();
    }
    for (final controller in _durationControllers) {
      controller.dispose();
    }
    _activityControllers
      ..clear()
      ..addAll(template.activities.map((a) => TextEditingController(text: a)));
    _durationControllers
      ..clear()
      ..addAll(
        template.durations.map((d) => TextEditingController(text: '$d')),
      );
    _scheduledTime = _guessStartTime(template);
    setState(() {});
  }

  _RoutineTemplate _pickTemplate({bool advance = false}) {
    final list = _RoutineTemplates.library;
    final query = _nameController.text.toLowerCase();
    final usedNames = _existingRoutineNames;

    List<int> indices = [];
    if (!advance && query.isNotEmpty) {
      for (var i = 0; i < list.length; i++) {
        final candidate = list[i];
        if (candidate.keywords.any((keyword) => query.contains(keyword))) {
          indices.add(i);
        }
      }
    }
    if (indices.isEmpty) {
      indices = List.generate(
        list.length,
        (offset) => (_lastTemplateIndex + 1 + offset) % list.length,
      );
    }
    for (final idx in indices) {
      final candidate = list[idx];
      if (!usedNames.contains(candidate.name.toLowerCase())) {
        _lastTemplateIndex = idx;
        return candidate;
      }
    }
    final fallback = indices.first;
    _lastTemplateIndex = fallback;
    return list[fallback];
  }

  void _suggestRoutine() {
    final isEmpty = _nameController.text.trim().isEmpty;
    final template = _pickTemplate(advance: isEmpty);
    _applyTemplate(template);
    final guessed = _scheduledTime;
    final suffix = guessed == null ? '' : ' • ${guessed.format(context)} start';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('AI drafted your ${template.name.toLowerCase()}$suffix'),
      ),
    );
  }

  void _polishDescription() {
    final text = _descriptionController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Add a description first')));
      return;
    }
    final polished =
        'This routine helps me $text. Each activity builds momentum '
        'so I can finish the day feeling grounded and focused.';
    setState(() {
      _descriptionController.text = polished;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('AI polished the description')),
    );
  }

  void _suggestActivities() {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name your routine before asking AI')),
      );
      return;
    }
    final match = _pickTemplate();
    final existing = _activityControllers.map((c) => c.text.trim()).toSet();
    final additions = <String>[];
    final additionDurations = <int>[];
    for (var i = 0; i < match.activities.length; i++) {
      final activity = match.activities[i];
      if (!existing.contains(activity)) {
        additions.add(activity);
        additionDurations.add(match.durations[i]);
      }
    }
    if (additions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('AI has no new ideas right now')),
      );
      return;
    }
    setState(() {
      for (var i = 0; i < additions.length; i++) {
        _activityControllers.add(TextEditingController(text: additions[i]));
        _durationControllers.add(
          TextEditingController(text: '${additionDurations[i]}'),
        );
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'AI suggested ${additions.length} new activit'
          'y${additions.length > 1 ? 'ies' : ''}',
        ),
      ),
    );
  }

  void _clearAll() {
    _nameController.clear();
    _descriptionController.clear();
    _iconController.clear();
    for (final controller in _activityControllers) {
      controller.dispose();
    }
    for (final controller in _durationControllers) {
      controller.dispose();
    }
    _activityControllers
      ..clear()
      ..add(TextEditingController());
    _durationControllers
      ..clear()
      ..add(TextEditingController(text: '10'));
    _scheduledTime = null;
    _lastTemplateIndex = -1;
    setState(() {});
  }

  void _reorderActivities(int oldIndex, int newIndex) {
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    final activityController = _activityControllers.removeAt(oldIndex);
    final durationController = _durationControllers.removeAt(oldIndex);
    _activityControllers.insert(newIndex, activityController);
    _durationControllers.insert(newIndex, durationController);
    setState(() {});
  }

  Future<void> _pickScheduledTime() async {
    final initial = _scheduledTime ?? const TimeOfDay(hour: 7, minute: 0);
    final picked = await showAppCupertinoTimePicker(
      context,
      initialTime: initial,
    );
    if (picked != null) {
      setState(() => _scheduledTime = picked);
    }
  }

  String _serializeTimeOfDay(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  TimeOfDay _guessStartTime(_RoutineTemplate template) {
    final combined =
        '${template.name.toLowerCase()} ${template.keywords.join(' ')}';
    if (_containsAny(combined, const ['morning', 'am', 'sunrise'])) {
      return const TimeOfDay(hour: 6, minute: 30);
    }
    if (_containsAny(combined, const ['evening', 'pm', 'night', 'wind'])) {
      return const TimeOfDay(hour: 21, minute: 0);
    }
    if (_containsAny(combined, const ['work', 'focus', 'study', 'deep'])) {
      return const TimeOfDay(hour: 9, minute: 0);
    }
    if (_containsAny(combined, const ['afternoon', 'midday', 'lunch'])) {
      return const TimeOfDay(hour: 13, minute: 0);
    }
    return const TimeOfDay(hour: 7, minute: 0);
  }

  TimeOfDay _timeSuggestionFromContext() {
    if (_scheduledTime != null) {
      final nextHour = (_scheduledTime!.hour + 1) % 24;
      return TimeOfDay(hour: nextHour == 0 ? 6 : nextHour, minute: 0);
    }
    if (_lastTemplateIndex >= 0 &&
        _lastTemplateIndex < _RoutineTemplates.library.length) {
      return _guessStartTime(_RoutineTemplates.library[_lastTemplateIndex]);
    }
    return const TimeOfDay(hour: 7, minute: 0);
  }

  bool _containsAny(String haystack, List<String> needles) {
    for (final needle in needles) {
      if (haystack.contains(needle)) return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppTheme.of(context);
    final theme = Theme.of(context);
    final activeActivities = _activityControllers
        .where((controller) => controller.text.trim().isNotEmpty)
        .length;
    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded),
                    color: theme.colorScheme.onBackground,
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/main');
                      }
                    },
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Create Routine',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(onPressed: _clearAll, child: const Text('Clear')),
                ],
              ),
              const SizedBox(height: 18),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: Container(
                    decoration: BoxDecoration(
                      color: tokens.surface,
                      borderRadius: BorderRadius.circular(36),
                      border: Border.all(color: tokens.accent.withOpacity(0.35)),
                      boxShadow: tokens.surfaceShadow,
                    ),
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Column(
                            children: [
                              Container(
                                width: 90,
                                height: 90,
                                decoration: BoxDecoration(
                                  color: tokens.inputFill,
                                  borderRadius: BorderRadius.circular(48),
                                  border: Border.all(
                                    color: tokens.accent.withOpacity(0.3),
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  _iconDisplay(),
                                  style: const TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: _editIcon,
                                child: const Text('Edit icon'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        _buildRowHeader(
                          context,
                          'Routine Name',
                          TextButton.icon(
                            onPressed: _suggestRoutine,
                            icon: const Icon(
                              Icons.auto_fix_high_outlined,
                              size: 18,
                            ),
                            label: const Text('Ask AI'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        _fieldShell(
                          context,
                          child: TextField(
                            controller: _nameController,
                            decoration: const InputDecoration.collapsed(
                              hintText: 'Morning Momentum',
                            ),
                            onChanged: (_) => setState(() {}),
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _buildRowHeader(
                          context,
                          'Description',
                          TextButton(
                            onPressed: _polishDescription,
                            child: const Text('Polish with AI'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        _fieldShell(
                          context,
                          child: TextField(
                            controller: _descriptionController,
                            minLines: 2,
                            maxLines: 4,
                            decoration: const InputDecoration.collapsed(
                              hintText: 'Optional description',
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        _buildRowHeader(
                          context,
                          'Routine start time',
                          TextButton.icon(
                            onPressed: () {
                              final suggestion = _timeSuggestionFromContext();
                              setState(() => _scheduledTime = suggestion);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Start time set to ${suggestion.format(context)}',
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.auto_fix_high_outlined,
                              size: 18,
                            ),
                            label: const Text('Ask AI'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 16,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.inputFill,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: tokens.inputBorder),
                          ),
                          child: AppTimeField(
                            label: 'Start time',
                            value: _scheduledTime == null
                                ? 'Required'
                                : _scheduledTime!.format(context),
                            onTap: _pickScheduledTime,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Schedule',
                          style: theme.textTheme.bodySmall?.copyWith(
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: _scheduleOptions
                              .map((option) =>
                                  _scheduleOptionChip(option, tokens, theme))
                              .toList(),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Activities',
                          style: theme.textTheme.bodySmall?.copyWith(
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          constraints: const BoxConstraints(minHeight: 220),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            color: tokens.inputFill,
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: tokens.accent.withOpacity(0.25),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: tokens.background.withOpacity(0.25),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              ReorderableListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                buildDefaultDragHandles: false,
                                itemCount: _activityControllers.length,
                                onReorder: _reorderActivities,
                                itemBuilder: (context, index) {
                                  return Column(
                                    key: ValueKey('activity_$index'),
                                    children: [
                                      _ActivityField(
                                        index: index,
                                        controller: _activityControllers[index],
                                        durationController:
                                            _durationControllers[index],
                                        onChanged: (_) => setState(() {}),
                                        onRemove: _activityControllers.length == 1
                                            ? null
                                            : () => _removeActivity(index),
                                      ),
                                      if (index != _activityControllers.length - 1)
                                        Divider(
                                          color: tokens.accent.withOpacity(0.25),
                                          height: 1,
                                        ),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  TextButton.icon(
                                    onPressed: _addActivity,
                                    icon: const Icon(Icons.add),
                                    label: const Text('Add activity'),
                                  ),
                                  TextButton.icon(
                                    onPressed: _suggestActivities,
                                    icon: const Icon(
                                        Icons.auto_awesome_outlined),
                                    label: const Text('Suggest with AI'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Activities will be completed in order. Drag to reorder.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: tokens.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                                const SizedBox(height: 20),
                        Text(
                          '$activeActivities activit'
                          '${activeActivities == 1 ? 'y' : 'ies'}',
                          style:
                              theme.textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _canSubmit && !_saving ? _submit : null,
                            child: _saving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Create Routine'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRowHeader(BuildContext context, String label, Widget action) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(letterSpacing: 0.4),
        ),
        action,
      ],
    );
  }

  Widget _fieldShell(BuildContext context, {required Widget child}) {
    final tokens = AppTheme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: tokens.inputFill,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: tokens.inputBorder),
      ),
      child: child,
    );
  }

  Widget _scheduleOptionChip(
    String option,
    AppThemeData tokens,
    ThemeData theme,
  ) {
    final selected = _scheduleOption == option;
    return GestureDetector(
      onTap: () => setState(() => _scheduleOption = option),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? tokens.primary.withOpacity(0.15) : tokens.inputFill,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? tokens.primary
                : tokens.accent.withOpacity(0.3),
          ),
        ),
        child: Text(
          option,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: selected ? tokens.primary : tokens.textSecondary,
          ),
        ),
      ),
    );
  }

  String _iconDisplay() {
    final setIcon = _iconController.text.trim();
    if (setIcon.isNotEmpty) return setIcon;
    final name = _nameController.text.trim();
    if (name.isNotEmpty) return name[0].toUpperCase();
    return 'A';
  }

  Future<void> _editIcon() async {
    final controller = TextEditingController(text: _iconController.text);
    final suggestions = _iconSuggestions();
    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Choose icon',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 60,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: suggestions.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final emoji = suggestions[index];
                      return GestureDetector(
                        onTap: () {
                          controller.text = emoji;
                          Navigator.of(ctx).pop(emoji);
                        },
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Theme.of(
                              context,
                            ).colorScheme.surfaceVariant.withOpacity(0.3),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            emoji,
                            style: const TextStyle(fontSize: 24),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: controller,
                  maxLength: 4,
                  decoration: const InputDecoration(
                    hintText: 'Emoji or short text',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(ctx).pop(controller.text),
                    child: const Text('Save icon'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (result != null) {
      _iconController.text = result.trim();
      if (mounted) {
        setState(() {});
      }
    }
  }

  List<String> _iconSuggestions() {
    final suggestions = <String>[];
    final name = _nameController.text.toLowerCase();
    for (final template in _RoutineTemplates.library) {
      if (template.icon == null) continue;
      if (name.isNotEmpty &&
          template.keywords.any((keyword) => name.contains(keyword))) {
        suggestions.add(template.icon!);
      }
    }
    if (suggestions.isEmpty) {
      suggestions.addAll(
        _RoutineTemplates.library
            .map((template) => template.icon)
            .whereType<String>(),
      );
    }
    suggestions.addAll(['💪', '📅', '🔥', '✅']);
    return suggestions.toSet().toList();
  }
}

class _RoutineTemplate {
  const _RoutineTemplate({
    required this.name,
    required this.description,
    required this.activities,
    required this.durations,
    required this.keywords,
    this.icon,
  });

  final String name;
  final String description;
  final List<String> activities;
  final List<int> durations;
  final List<String> keywords;
  final String? icon;
}

class _RoutineTemplates {
  static const library = [
    _RoutineTemplate(
      name: 'Morning Momentum',
      description:
          'Ease into the morning with mindful movement and a focused plan for the day.',
      activities: [
        'Drink water + light stretch',
        'Five-minute mindful breathing',
        'Review top 3 priorities',
        '15-minute intentional movement',
      ],
      durations: [5, 5, 5, 15],
      keywords: ['morning', 'am', 'sunrise'],
      icon: '☀️',
    ),
    _RoutineTemplate(
      name: 'Focused Deep Work',
      description:
          'Create a distraction-free block designed for deep and meaningful work.',
      activities: [
        'Prep workspace & block notifications',
        'Set intention for the session',
        '50-minute deep work sprint',
        '5-minute reflection + log progress',
      ],
      durations: [5, 5, 50, 5],
      keywords: ['work', 'focus', 'deep', 'study'],
      icon: '📚',
    ),
    _RoutineTemplate(
      name: 'Evening Wind Down',
      description:
          'Slowly disconnect from the day and build a steady rhythm toward sleep.',
      activities: [
        'Digital sunset + tidy workspace',
        'Light stretching or walk',
        'Gratitude or journal review',
        'Prepare for tomorrow',
      ],
      durations: [10, 10, 10, 10],
      keywords: ['evening', 'night', 'pm', 'wind'],
      icon: '🌙',
    ),
  ];
}

class _ActivityField extends StatelessWidget {
  const _ActivityField({
    required this.index,
    required this.controller,
    required this.durationController,
    this.onChanged,
    this.onRemove,
  });

  final int index;
  final TextEditingController controller;
  final TextEditingController durationController;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: tokens.accent.withOpacity(0.3),
            width: 0.6,
          ),
        ),
        child: Row(
          children: [
            ReorderableDragStartListener(
              index: index,
              child: Container(
                width: 38,
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    3,
                    (dotIndex) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Container(
                        width: 4,
                        height: 4,
                        decoration: BoxDecoration(
                          color: tokens.textSecondary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: controller,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: 'Activity name',
                  hintStyle: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                  ),
                  isCollapsed: true,
                ),
                onChanged: onChanged,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: tokens.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: tokens.background.withOpacity(0.15),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 28,
                    child: TextField(
                      controller: durationController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                        hintText: '5',
                      ),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'm',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            IconButton(
              onPressed: onRemove,
              icon: const Icon(Icons.close_rounded, size: 20),
              color: onRemove == null
                  ? tokens.textSecondary.withOpacity(0.5)
                  : tokens.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
