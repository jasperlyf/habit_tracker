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
  final _service = SupabaseHistoryService();
  late Future<List<HabitLog>> _future;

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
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
                    child: Text('No routines yet'),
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
                final type = log.logType ?? 'log';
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
                        Text('Habit id: ${habitId ?? '—'}'),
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
