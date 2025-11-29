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
    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
        actions: [
          IconButton(
            onPressed: _clearing ? null : _onClearLogs,
            icon: const Icon(Icons.delete_sweep_outlined),
            tooltip: 'Clear logs',
          ),
        ],
      ),
      body: FutureBuilder<List<HabitLog>>(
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
                  Center(
                    child: Text('No logs yet'),
                  ),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: data.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final log = data[index];
                final created =
                    DateFormat.yMMMd().add_jm().format(log.createdAt.toLocal());
                final type = _humanizeLogType(log.logType);
                final routine = log.routineId ?? '-';
                final habitId = log.habitId;
                final title = log.title ?? '';
                return Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    title: Text(type,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (title.isNotEmpty) Text(title),
                        if (habitId != null) Text('Habit id: $habitId'),
                        Text('Routine id: $routine'),
                        const SizedBox(height: 4),
                        Text(
                          'Logged: $created',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
