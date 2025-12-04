import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:habit_tracker/features/history/data/supabase_history_service.dart';
import 'package:habit_tracker/models/habit_log.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  static const Map<String, String> _logTypeLabels = {
    'routine_create': 'Routine created',
    'routine_update': 'Routine updated',
    'routine_delete': 'Routine deleted',
    'habit_create': 'Habit created',
    'habit_update': 'Habit updated',
    'habit_delete': 'Habit deleted',
    'habit_checkin': 'Habit check-in',
  };

  final _service = SupabaseHistoryService();
  late Future<List<HabitLog>> _future;
  bool _clearing = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<HabitLog>> _load() => _service.fetchLogs();

  Future<void> _refresh() async {
    setState(() {
      _future = _load();
    });
  }

  Future<void> _onClearLogs() async {
    if (_clearing) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear history?'),
        content: const Text('This will remove all habit and routine logs.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _clearing = true);
    final cleared = await _service.clearLogs();
    if (!mounted) return;
    if (!cleared) {
      setState(() => _clearing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to clear history. Try again.')),
      );
      return;
    }
    setState(() {
      _clearing = false;
      _future = _load();
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('History cleared')));
  }

  String _humanizeLogType(String? raw) {
    if (raw == null || raw.isEmpty) return 'Log entry';
    final predefined = _logTypeLabels[raw];
    if (predefined != null) return predefined;
    return raw
        .split('_')
        .map(
          (word) => word.isEmpty
              ? word
              : '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0F13),
      body: SafeArea(
        child: FutureBuilder<List<HabitLog>>(
          future: _future,
          builder: (context, snapshot) {
            final logs = snapshot.data ?? [];
            final loading = snapshot.connectionState == ConnectionState.waiting;
            if (loading && logs.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                children: [
                  Row(
                    children: [
                      const Text(
                        'History',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: _clearing ? null : _onClearLogs,
                        icon: const Icon(Icons.delete_outline,
                            color: Colors.white70),
                        tooltip: 'Clear logs',
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Your habit journey',
                    style: TextStyle(color: Colors.white54),
                  ),
                  const SizedBox(height: 20),
          _ThirtyDayHeatmap(logs: logs),
          const SizedBox(height: 16),
                  if (logs.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 80),
                      child: Center(
                        child: Text(
                          'No history yet',
                          style: TextStyle(color: Colors.white54),
                        ),
                      ),
                    )
                  else
                    _TimelineList(
                      logs: logs,
                      humanizeLogType: _humanizeLogType,
                      isSameDay: _isSameDay,
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ThirtyDayHeatmap extends StatelessWidget {
  final List<HabitLog> logs;
  const _ThirtyDayHeatmap({required this.logs});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final start = now.subtract(const Duration(days: 34));
    final days = List.generate(
      35,
      (index) => DateTime(
        start.year,
        start.month,
        start.day + index,
      ),
    );
    final checkins = <DateTime, int>{};
    for (final log in logs) {
      if (log.logType != 'habit_checkin') continue;
      final key =
          DateTime(log.createdAt.year, log.createdAt.month, log.createdAt.day);
      checkins[key] = (checkins[key] ?? 0) + 1;
    }
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          colors: [Color(0xFF1C1F24), Color(0xFF111318)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Last 30 days',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1,
            ),
            itemCount: days.length,
            itemBuilder: (context, index) {
              final day = days[index];
              final key = DateTime(day.year, day.month, day.day);
              final count = checkins[key] ?? 0;
              Color color;
              if (count == 0) {
                color = const Color(0xFF1F1F23);
              } else if (count > 0 && count < 3) {
                color = const Color(0xFF44454B);
              } else {
                color = Colors.white;
              }
              return Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: color,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TimelineList extends StatelessWidget {
  final List<HabitLog> logs;
  final String Function(String?) humanizeLogType;
  final bool Function(DateTime, DateTime) isSameDay;

  const _TimelineList({
    required this.logs,
    required this.humanizeLogType,
    required this.isSameDay,
  });

  List<HabitLog> get todayLogs {
    final now = DateTime.now();
    return logs.where((log) {
      final local = log.createdAt.toLocal();
      return local.year == now.year &&
          local.month == now.month &&
          local.day == now.day;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final todays = todayLogs;
    if (todays.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 80),
          child: Text(
            'No activity today',
            style: TextStyle(color: Colors.white54),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Today',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        ...todays.map((log) {
          final type = humanizeLogType(log.logType);
          final title = log.title ?? '';
          final createdLocal = log.createdAt.toLocal();
          final timeLabel = DateFormat.jm().format(createdLocal);
          final isCompleted =
              log.logType == 'habit_checkin' && log.habitId != null;
          return _HistoryEntryCard(
            type: '$type • $timeLabel',
            title: title,
            habitId: log.habitId,
            routineId: log.routineId,
            isCompleted: isCompleted,
          );
        }),
      ],
    );
  }
}

class _TimelineNode extends StatelessWidget {
  final bool showTop;
  final bool showBottom;

  const _TimelineNode({
    required this.showTop,
    required this.showBottom,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 28,
      child: CustomPaint(
        painter: _TimelinePainter(
          showTop: showTop,
          showBottom: showBottom,
        ),
      ),
    );
  }
}

class _TimelinePainter extends CustomPainter {
  final bool showTop;
  final bool showBottom;

  _TimelinePainter({required this.showTop, required this.showBottom});

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final centerY = size.height / 2;
    const radius = 6.0;
    final linePaint = Paint()
      ..color = Colors.white12
      ..strokeWidth = 2;

    if (showTop) {
      canvas.drawLine(
        Offset(centerX, 0),
        Offset(centerX, centerY - radius),
        linePaint,
      );
    }
    if (showBottom) {
      canvas.drawLine(
        Offset(centerX, centerY + radius),
        Offset(centerX, size.height),
        linePaint,
      );
    }

    final glowPaint = Paint()
      ..color = const Color(0xFF0A84FF).withOpacity(0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(Offset(centerX, centerY), radius, glowPaint);

    final shader = ui.Gradient.linear(
      Offset(centerX, centerY - radius),
      Offset(centerX, centerY + radius),
      const [Color(0xFF0A84FF), Color(0xFF5AC8FA)],
    );
    final dotPaint = Paint()..shader = shader;
    canvas.drawCircle(Offset(centerX, centerY), radius, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _TimelinePainter oldDelegate) {
    return oldDelegate.showTop != showTop ||
        oldDelegate.showBottom != showBottom;
  }
}

class _HistoryEntryCard extends StatelessWidget {
  final String type;
  final String title;
  final String? habitId;
  final String? routineId;
  final bool isCompleted;

  const _HistoryEntryCard({
    required this.type,
    required this.title,
    required this.habitId,
    required this.routineId,
    required this.isCompleted,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF16181D),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.checklist_rounded,
                    color: Colors.white70, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  type,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (isCompleted)
                const Icon(Icons.check_circle, color: Color(0xFF30D158)),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              title.isEmpty ? 'No details provided' : title,
              style: const TextStyle(color: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }
}
