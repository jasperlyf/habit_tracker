import 'package:flutter/material.dart';
import 'package:habit_tracker/core/widgets/app_pickers.dart';

class ActivityDetailPage extends StatefulWidget {
  final Map<String, dynamic> activity;
  final Map<String, dynamic>? previousActivity;
  final Map<String, dynamic>? nextActivity;
  final Future<void> Function()? onDelete;
  final Future<void> Function(
    String name,
    String description,
    TimeOfDay start,
    TimeOfDay end,
  )?
      onUpdateInfo;
  final Future<void> Function(bool? value)? onToggleMood;
  final Future<void> Function(bool value)? onToggleWorkOn;

  const ActivityDetailPage({
    super.key,
    required this.activity,
    this.previousActivity,
    this.nextActivity,
    this.onDelete,
    this.onUpdateInfo,
    this.onToggleMood,
    this.onToggleWorkOn,
  });

  @override
  State<ActivityDetailPage> createState() => _ActivityDetailPageState();
}

class _ActivityDetailPageState extends State<ActivityDetailPage> {
  late String _name;
  late String _description;
  late TimeOfDay _start;
  late TimeOfDay _end;
  bool? _mood;
  late bool _isWorkOn;
  bool _busyMood = false;
  bool _busyWork = false;

  @override
  void initState() {
    super.initState();
    _name =
        (widget.activity['name'] ?? widget.activity['title'] ?? 'Activity')
            .toString();
    _description = (widget.activity['description'] ?? '').toString();
    _start = _parseTime(widget.activity['start_time']) ?? TimeOfDay.now();
    _end = _parseTime(widget.activity['end_time']) ?? _addMinutes(_start, 5);
    _mood = widget.activity['isGood'] is bool ? widget.activity['isGood'] as bool : null;
    _isWorkOn = widget.activity['workOn'] == true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1114),
      appBar: AppBar(
        title: Text(_name),
        backgroundColor: const Color(0xFF0F1114),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: widget.onUpdateInfo == null
                ? null
                : () => _showUpdateSheet(context),
          ),
          if (widget.onDelete != null)
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () async => widget.onDelete?.call(),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Card(
          color: const Color(0xFF1E222B),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _entry('Start time', _start.format(context)),
                _entry('End time', _end.format(context)),
                _entry('Duration', _formatDuration()),
                _entry('Description', _description.isEmpty ? '—' : _description),
                const SizedBox(height: 16),
                _neighborSection(context),
                const SizedBox(height: 16),
                const Text(
                  'Activity type',
                  style: TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Good'),
                      selected: _mood == true,
                      onSelected: widget.onToggleMood == null
                          ? null
                          : (_) => _handleMoodChange(true),
                    ),
                    ChoiceChip(
                      label: const Text('Neutral'),
                      selected: _mood == null,
                      onSelected: widget.onToggleMood == null
                          ? null
                          : (_) => _handleMoodChange(null),
                    ),
                    ChoiceChip(
                      label: const Text('Bad'),
                      selected: _mood == false,
                      onSelected: widget.onToggleMood == null
                          ? null
                          : (_) => _handleMoodChange(false),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Convert to habit',
                    style: TextStyle(color: Colors.white),
                  ),
                  subtitle: const Text(
                    'Track this activity as its own habit.',
                    style: TextStyle(color: Colors.white54),
                  ),
                  value: _isWorkOn,
                  onChanged: widget.onToggleWorkOn == null
                      ? null
                      : _handleWorkOnChange,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _entry(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 120,
              child: Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Colors.white70,
                ),
              ),
            ),
            Expanded(
              child: Text(
                value.isEmpty ? '—' : value,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      );

  Future<void> _showUpdateSheet(BuildContext context) async {
    final nameCtrl = TextEditingController(text: _name);
    final descCtrl = TextEditingController(text: _description);
    TimeOfDay start = _start;
    TimeOfDay end = _end;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E222B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            Future<void> pickStart() async {
              final picked = await showAppCupertinoTimePicker(
                ctx,
                initialTime: start,
              );
              if (picked != null) {
                setSheetState(() {
                  start = picked;
                  if (!_isAfter(end, start)) {
                    end = _addMinutes(start, 5);
                  }
                });
              }
            }

            Future<void> pickEnd() async {
              final picked = await showAppCupertinoTimePicker(
                ctx,
                initialTime: end,
              );
              if (picked != null && _isAfter(picked, start)) {
                setSheetState(() => end = picked);
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Update activity',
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
                    decoration: const InputDecoration(
                      labelText: 'Name',
                      labelStyle: TextStyle(color: Colors.white70),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      labelStyle: TextStyle(color: Colors.white70),
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: AppTimeField(
                          label: 'Start',
                          value: start.format(ctx),
                          onTap: pickStart,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AppTimeField(
                          label: 'End',
                          value: end.format(ctx),
                          onTap: pickEnd,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        final newName = nameCtrl.text.trim();
                        if (newName.isEmpty) return;
                        if (!_isAfter(end, start)) return;
                        if (widget.onUpdateInfo != null) {
                          await widget.onUpdateInfo!(
                            newName,
                            descCtrl.text.trim(),
                            start,
                            end,
                          );
                          if (mounted) {
                            setState(() {
                              _name = newName;
                              _description = descCtrl.text.trim();
                              _start = start;
                              _end = end;
                            });
                          }
                        }
                        if (context.mounted) Navigator.of(ctx).pop();
                      },
                      child: const Text('Save'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _formatDuration() {
    final startMin = _start.hour * 60 + _start.minute;
    final endMin = _end.hour * 60 + _end.minute;
    final diff = endMin - startMin;
    if (diff <= 0) return '—';
    final hours = diff ~/ 60;
    final minutes = diff % 60;
    if (hours > 0 && minutes > 0) return '${hours}h ${minutes}m';
    if (hours > 0) return '${hours}h';
    return '${minutes}m';
  }

  bool _isAfter(TimeOfDay a, TimeOfDay b) {
    final ma = a.hour * 60 + a.minute;
    final mb = b.hour * 60 + b.minute;
    return ma > mb;
  }

  TimeOfDay _addMinutes(TimeOfDay base, int minutes) {
    final total = base.hour * 60 + base.minute + minutes;
    final h = (total ~/ 60) % 24;
    final m = total % 60;
    return TimeOfDay(hour: h, minute: m);
  }

  TimeOfDay? _parseTime(dynamic iso) {
    if (iso is String) {
      try {
        final dt = DateTime.parse(iso);
        return TimeOfDay.fromDateTime(dt.toLocal());
      } catch (_) {}
    }
    return null;
  }

  Future<void> _handleMoodChange(bool? value) async {
    if (_busyMood || widget.onToggleMood == null) return;
    setState(() => _busyMood = true);
    try {
      await widget.onToggleMood!(value);
      if (mounted) setState(() => _mood = value);
    } finally {
      if (mounted) setState(() => _busyMood = false);
    }
  }

  Widget _neighborSection(BuildContext context) {
    final beforeLabel = _describeNeighbor(widget.previousActivity, context);
    final afterLabel = _describeNeighbor(widget.nextActivity, context);
    if (beforeLabel == null && afterLabel == null) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (beforeLabel != null)
          _entry('Before this', beforeLabel),
        if (afterLabel != null)
          _entry('After this', afterLabel),
      ],
    );
  }

  String? _describeNeighbor(Map<String, dynamic>? activity, BuildContext context) {
    if (activity == null) return null;
    final name = activity['name']?.toString() ??
        activity['title']?.toString() ??
        'Activity';
    final start = _parseTime(activity['start_time']);
    final end = _parseTime(activity['end_time']);
    final startLabel = start != null ? start.format(context) : null;
    final endLabel = end != null ? end.format(context) : null;
    if (startLabel != null && endLabel != null) {
      return '$name • $startLabel - $endLabel';
    }
    return name;
  }

  Future<void> _handleWorkOnChange(bool value) async {
    if (_busyWork || widget.onToggleWorkOn == null) return;
    setState(() => _busyWork = true);
    try {
      await widget.onToggleWorkOn!(value);
      if (mounted) setState(() => _isWorkOn = value);
    } finally {
      if (mounted) setState(() => _busyWork = false);
    }
  }
}
