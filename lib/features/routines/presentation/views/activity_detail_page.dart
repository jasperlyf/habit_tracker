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
    final duration = _formatDuration();
    final routineLabel =
        widget.activity['routine_name']?.toString() ?? 'Part of routine';
    final completed = widget.activity['completed_count'] ??
        widget.activity['times_completed'] ??
        widget.activity['check_ins'] ??
        0;

    return Scaffold(
      backgroundColor: const Color(0xFF0F1114),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F1114),
        elevation: 0,
        foregroundColor: Colors.white,
        title: const Text('Activity Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: widget.onUpdateInfo == null
                ? null
                : () => _showUpdateSheet(context),
          ),
          if (widget.onDelete != null)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () async => widget.onDelete?.call(),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _ActivityHeroBanner(
            name: _name,
            subtitle: routineLabel,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.timer_outlined,
                  label: 'Duration',
                  value: duration,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  icon: Icons.task_alt,
                  label: 'Completed',
                  value: '$completed times',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _InfoGroupCard(
            title: 'Schedule',
            children: [
              _ScheduleValues(
                startLabel: _start.format(context),
                endLabel: _end.format(context),
                durationLabel: duration,
              ),
            ],
          ),
          const SizedBox(height: 16),
          _InfoGroupCard(
            title: 'Description',
            children: [
              Text(
                _description.isEmpty
                    ? 'No description yet. Add one when editing.'
                    : _description,
                style: const TextStyle(color: Colors.white70),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (widget.previousActivity != null || widget.nextActivity != null)
            _InfoGroupCard(
              title: 'Flow',
              children: [
                if (widget.previousActivity != null)
                  _InfoRow(
                    label: 'Before this',
                    value: _describeNeighbor(
                      widget.previousActivity,
                      context,
                    ),
                  ),
                if (widget.nextActivity != null)
                  _InfoRow(
                    label: 'After this',
                    value: _describeNeighbor(
                      widget.nextActivity,
                      context,
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 16),
          _InfoGroupCard(
            title: 'Activity type',
            children: [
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
            ],
          ),
          const SizedBox(height: 16),
          _InfoGroupCard(
            title: 'Convert to habit',
            children: [
              _CupertinoCheckTile(
                label: 'Track as habit',
                subtitle: 'Create a habit entry from this activity.',
                value: _isWorkOn,
                onChanged: widget.onToggleWorkOn == null || _busyWork
                    ? null
                    : (value) => _handleWorkOnChange(value),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (widget.onDelete != null)
            _DangerZoneCard(onDelete: () async => widget.onDelete?.call()),
        ],
      ),
    );
  }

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

class _ActivityHeroBanner extends StatelessWidget {
  final String name;
  final String subtitle;

  const _ActivityHeroBanner({
    required this.name,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [Color(0xFF2A2C42), Color(0xFF161620)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: Colors.white12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.35),
            blurRadius: 24,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.bolt, color: Colors.white70),
          const SizedBox(height: 12),
          Text(
            name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: const TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: const Color(0xFF181B22),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white60, size: 18),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: Colors.white54)),
        ],
      ),
    );
  }
}

class _InfoGroupCard extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final Widget? action;

  const _InfoGroupCard({
    required this.title,
    required this.children,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: const Color(0xFF1A1C23),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
              if (action != null) action!,
            ],
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String? value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final display = (value ?? '').isEmpty ? '—' : value!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white54,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              display,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleValues extends StatelessWidget {
  final String startLabel;
  final String endLabel;
  final String durationLabel;

  const _ScheduleValues({
    required this.startLabel,
    required this.endLabel,
    required this.durationLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _ScheduleChip(label: 'Start', value: startLabel)),
        const SizedBox(width: 12),
        Expanded(child: _ScheduleChip(label: 'End', value: endLabel)),
        const SizedBox(width: 12),
        Expanded(child: _ScheduleChip(label: 'Duration', value: durationLabel)),
      ],
    );
  }
}

class _ScheduleChip extends StatelessWidget {
  final String label;
  final String value;

  const _ScheduleChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: const Color(0xFF20232C),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 12)),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _DangerZoneCard extends StatelessWidget {
  final Future<void> Function()? onDelete;

  const _DangerZoneCard({required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: const Color(0xFF2B1418),
        border: Border.all(color: const Color(0xFFFF453A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Danger zone',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Removing this activity will delete it from the routine.',
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF453A),
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: onDelete == null ? null : () => onDelete?.call(),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Remove from routine'),
            ),
          ),
        ],
      ),
    );
  }
}

class _CupertinoCheckTile extends StatelessWidget {
  final String label;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  const _CupertinoCheckTile({
    required this.label,
    this.subtitle,
    required this.value,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    return GestureDetector(
      onTap: enabled ? () => onChanged!(!value) : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: const Color(0xFF1C1C1E),
          border: Border.all(
            color: value ? const Color(0xFF0A84FF) : Colors.white12,
            width: 1.5,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      letterSpacing: 0.2,
                    ),
                  ),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        subtitle!,
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 13,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: value ? const Color(0xFF0A84FF) : Colors.transparent,
                border: Border.all(
                  color: value ? const Color(0xFF0A84FF) : Colors.white54,
                  width: 2,
                ),
              ),
              child: value
                  ? const Icon(Icons.check, size: 16, color: Colors.white)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
