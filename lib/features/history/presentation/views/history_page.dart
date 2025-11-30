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
                      padding: const EdgeInsets.all(16),
                      itemCount: data.length,
                      itemBuilder: (context, index) {
                        final log = data[index];
                        final created = DateFormat.yMMMd()
                            .add_jm()
                            .format(log.createdAt.toLocal());
                        final type = _humanizeLogType(log.logType);
                        final title = log.title ?? '';
                        final isCompleted =
                            log.logType == 'habit_checkin' && log.habitId != null;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            color: const Color(0xFF1F2229),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    type,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 16,
                                    ),
                                  ),
                                  if (isCompleted)
                                    const Icon(Icons.check_circle,
                                        color: Color(0xFF34C759)),
                                ],
                              ),
                              if (title.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    title,
                                    style: const TextStyle(color: Colors.white70),
                                  ),
                                ),
                              if (log.habitId != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    'Habit id: ${log.habitId}',
                                    style: const TextStyle(color: Colors.white54),
                                  ),
                                ),
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  'Routine id: ${log.routineId ?? '-'}',
                                  style: const TextStyle(color: Colors.white54),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  'Logged $created',
                                  style: const TextStyle(
                                    color: Colors.white38,
                                    fontSize: 12,
                                  ),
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
          padding: const EdgeInsets.all(20),
          color: const Color(0xFF1C1F27),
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
              const SizedBox(height: 4),
              Text(
                '$completed completed check-ins this month',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Detailed habit recap coming soon',
                style: TextStyle(color: Colors.white54),
              ),
            ],
          ),
        );
      },
    );
  }
}
