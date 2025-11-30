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
    final refreshed = await _service.fetchLogs();
    if (!mounted) return;
    setState(() {
      _clearing = false;
      _future = Future.value(refreshed);
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('History cleared')));
  }

  String _humanizeLogType(String? raw) {
    if (raw == null || raw.isEmpty) return 'Log';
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
    final titleStyle = Theme.of(context)
        .textTheme
        .titleLarge
        ?.copyWith(fontSize: 22, fontWeight: FontWeight.w700);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'History',
                      style: titleStyle,
                    ),
                  ),
                  IconButton(
                    onPressed: _clearing ? null : _onClearLogs,
                    icon: const Icon(Icons.delete_sweep_outlined),
                    tooltip: 'Clear logs',
                  ),
                ],
              ),
            ),
            _MonthlySummary(future: _future),
            const Divider(height: 1, color: Colors.white12),
            Expanded(
              child: FutureBuilder<List<HabitLog>>(
                future: _future,
                builder: (context, snapshot) {
                  final loading =
                      snapshot.connectionState == ConnectionState.waiting;
                  final data = snapshot.data ?? [];
                  if (loading && data.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (data.isEmpty) {
                    return RefreshIndicator(
                      onRefresh: _refresh,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: const [
                          SizedBox(height: 140),
                          Center(child: Text('No logs yet')),
                        ],
                      ),
                    );
                  }
                  return RefreshIndicator(
                    onRefresh: _refresh,
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 20,
                      ),
                      itemCount: data.length,
                      itemBuilder: (context, index) {
                        final log = data[index];
                        final createdLocal = log.createdAt.toLocal();
                        final type = _humanizeLogType(log.logType);
                        final title = log.title ?? '';
                        final isCompleted =
                            log.logType == 'habit_checkin' && log.habitId != null;
                        final showDateLabel = index == 0 ||
                            !_isSameDay(
                              createdLocal,
                              data[index - 1].createdAt.toLocal(),
                            );
                        final dateLabel =
                            DateFormat('EEE, MMM d').format(createdLocal);
                        final timeLabel = DateFormat.jm().format(createdLocal);
                        final showTopConnector = index != 0;
                        final showBottomConnector = index != data.length - 1;
                        return IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 82,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (showDateLabel)
                                      Padding(
                                        padding: const EdgeInsets.only(bottom: 4),
                                        child: Text(
                                          dateLabel,
                                          style: const TextStyle(
                                            color: Colors.white70,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    Text(
                                      timeLabel,
                                      style: const TextStyle(
                                        color: Colors.white38,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              _TimelineNode(
                                showTop: showTopConnector,
                                showBottom: showBottomConnector,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _HistoryEntryCard(
                                  type: type,
                                  title: title,
                                  habitId: log.habitId,
                                  routineId: log.routineId,
                                  isCompleted: isCompleted,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthlySummary extends StatelessWidget {
  final Future<List<HabitLog>> future;
  const _MonthlySummary({required this.future});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<HabitLog>>(
      future: future,
      builder: (context, snapshot) {
        final data = snapshot.data ?? [];
        final completed = data
            .where((log) => log.logType == 'habit_checkin')
            .length;
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: const LinearGradient(
              colors: [Color(0xFFFF9F0A), Color(0xFFFF453A)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Monthly recap',
                style: TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '$completed completed check-ins this month',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Keep the momentum going.',
                style: TextStyle(color: Colors.white70),
              ),
            ],
          ),
        );
      },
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
        color: const Color(0xFF1F2229),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white10),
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
                child: const Icon(Icons.history, color: Colors.white70),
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
                const Icon(Icons.check_circle, color: Color(0xFF34C759)),
            ],
          ),
          if (title.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                title,
                style: const TextStyle(color: Colors.white70),
              ),
            ),
          if (habitId != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Habit: $habitId',
                style: const TextStyle(color: Colors.white54),
              ),
            ),
          if (routineId != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Routine: $routineId',
                style: const TextStyle(color: Colors.white54),
              ),
            ),
        ],
      ),
    );
  }
}
