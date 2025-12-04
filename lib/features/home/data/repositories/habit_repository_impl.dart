import 'package:habit_tracker/core/constants.dart' as core;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/habit.dart';
import '../../domain/repositories/habit_repository.dart';
import '../models/habit_model.dart';
import 'package:habit_tracker/features/history/data/supabase_history_service.dart';

class HabitRepositoryImpl implements HabitRepository {
  HabitRepositoryImpl({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client,
        _historyService = SupabaseHistoryService(client: client);

  final SupabaseClient _client;
  final _uuid = const Uuid();
  final List<Habit> _localStore = [];
  final SupabaseHistoryService _historyService;

  DateTime _defaultStartTime() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, 12, 0);
  }

  DateTime _defaultEndTime(DateTime start) => start.add(const Duration(minutes: 30));

  DateTime? _parseTimeField(dynamic raw) {
    if (raw == null) return null;
    final iso = raw.toString();
    try {
      return DateTime.parse(iso).toLocal();
    } catch (_) {
      return null;
    }
  }

  HabitModel _fromDb(Map<String, dynamic> map) {
    final id = map['id'].toString();
    final lastCheckRaw = map['last_check_at'];
    DateTime? lastCheckAt;
    if (lastCheckRaw != null) {
      try {
        lastCheckAt = DateTime.parse(lastCheckRaw.toString()).toLocal();
      } catch (_) {}
    }
    final now = DateTime.now();
    final completedToday =
        lastCheckAt != null && _isSameDay(lastCheckAt, now);
    final parsedStart = _parseTimeField(map['start_time']);
    final parsedEnd = _parseTimeField(map['end_time']);
    final startTime = parsedStart ?? _defaultStartTime();
    final endTime = parsedEnd ?? _defaultEndTime(startTime);
    return HabitModel(
      id: id,
      name: (map['title'] ?? map['name'] ?? '').toString(),
      cue: map['cue']?.toString() ?? '',
      craving: map['craving']?.toString() ?? '',
      response: map['response']?.toString() ?? '',
      reward: map['reward']?.toString() ?? '',
      frequency: _parseFrequency(map['frequency']),
      completions: (map['completions'] as int?) ?? 0,
      streak: (map['streak'] as int?) ?? 0,
      isFocused: map['is_focused'] == true,
      isLooseHabit: map['is_loose'] == true,
      routineId: map['routine_id']?.toString(),
      completedToday: completedToday,
      lastCheckAt: lastCheckAt,
      masteryTarget: (map['mastery_target'] as int?) ?? 21,
      startTime: startTime,
      endTime: endTime,
      mood: map['mood']?.toString(),
      notificationEnabled: map['notification_enabled'] == true,
      createdAt: DateTime.parse(map['created_at'].toString()),
      updatedAt: DateTime.parse(map['updated_at'].toString()),
    );
  }

  core.Frequency _parseFrequency(dynamic raw) {
    final idx = (raw is int) ? raw : int.tryParse(raw?.toString() ?? '');
    if (idx == null || idx < 0 || idx >= core.Frequency.values.length) {
      return core.Frequency.daily;
    }
    return core.Frequency.values[idx];
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Map<String, dynamic> _toDb(Habit habit) {
    final start = habit.startTime ?? _defaultStartTime();
    final end = habit.endTime ?? _defaultEndTime(start);
    return {
      'id': habit.id,
      'user_id': _client.auth.currentUser?.id,
      'title': habit.name,
      'cue': habit.cue,
      'craving': habit.craving,
      'response': habit.response,
      'reward': habit.reward,
      'frequency': habit.frequency.index,
      'completions': habit.completions,
      'streak': habit.streak,
      'is_focused': habit.isFocused,
      'is_loose': habit.isLooseHabit,
      'routine_id': habit.routineId,
      'last_check_at': habit.lastCheckAt?.toUtc().toIso8601String(),
      'mastery_target': habit.masteryTarget,
      'start_time': start.toUtc().toIso8601String(),
      'end_time': end.toUtc().toIso8601String(),
      'mood': habit.mood,
      'notification_enabled': habit.notificationEnabled,
      'created_at': habit.createdAt.toIso8601String(),
      'updated_at': habit.updatedAt.toIso8601String(),
    };
  }

  Habit _normalizeHabitTimes(Habit habit) {
    final start = habit.startTime ?? _defaultStartTime();
    final end = habit.endTime ?? _defaultEndTime(start);
    return habit.copyWith(startTime: start, endTime: end);
  }

  @override
  Future<List<Habit>> getHabits() async {
    final user = _client.auth.currentUser;
    if (user == null) return List.unmodifiable(_localStore);
    final res = await _client
        .from('habits')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false);
    return (res as List)
        .map((e) => _fromDb(Map<String, dynamic>.from(e as Map)))
        .toList(growable: false);
  }

  @override
  Future<void> addHabit(Habit habit) async {
    final user = _client.auth.currentUser;
    final normalized = _normalizeHabitTimes(habit);
    if (user == null) {
      _localStore.add(normalized);
      return;
    }
    final payload = _toDb(normalized.copyWith(
      id: habit.id.isEmpty ? _uuid.v4() : habit.id,
      createdAt: habit.createdAt,
      updatedAt: DateTime.now(),
    ));
    await _client.from('habits').insert(payload);
    final newId = payload['id']?.toString() ?? habit.id;
    await _historyService.logHabitCreate(newId, title: habit.name);
  }

  @override
  Future<void> updateHabit(Habit habit) async {
    final user = _client.auth.currentUser;
    final normalized = _normalizeHabitTimes(habit);
    if (user == null) {
      final index = _localStore.indexWhere((h) => h.id == habit.id);
      if (index != -1) _localStore[index] = normalized;
      return;
    }
    final payload = _toDb(normalized.copyWith(updatedAt: DateTime.now()));
    await _client
        .from('habits')
        .update(payload)
        .eq('id', habit.id)
        .eq('user_id', user.id);
    await _historyService.logHabitUpdate(habit.id, title: habit.name);
  }

  @override
  Future<void> deleteHabit(String id) async {
    final user = _client.auth.currentUser;
    String? title;
    if (user != null) {
      final maybe = await _client
          .from('habits')
          .select('title')
          .eq('id', id)
          .eq('user_id', user.id)
          .maybeSingle();
      title = maybe?['title']?.toString();
    }
    if (user == null) {
      _localStore.removeWhere((h) => h.id == id);
      return;
    }
    await _historyService.logHabitDelete(id, title: title);
    await _historyService.detachHabitLogs(id);
    await _client.from('habits').delete().eq('id', id).eq('user_id', user.id);
  }

  @override
  Future<void> markComplete(String id) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      final index = _localStore.indexWhere((h) => h.id == id);
      if (index != -1) {
        final h = _localStore[index];
        if (h.completedToday) {
          final now = DateTime.now();
          _localStore[index] = h.copyWith(
            completions: (h.completions - 1).clamp(0, h.completions),
            streak: (h.streak - 1).clamp(0, h.streak),
            completedToday: false,
            lastCheckAt: null,
            updatedAt: DateTime.now(),
          );
        } else {
          final now = DateTime.now();
          _localStore[index] = h.copyWith(
            completions: h.completions + 1,
            streak: h.streak + 1,
            completedToday: true,
            lastCheckAt: now,
            updatedAt: DateTime.now(),
          );
        }
      }
      return;
    }
    final maybe = await _client
        .from('habits')
        .select('completions, streak, title, last_check_at')
        .eq('id', id)
        .eq('user_id', user.id)
        .maybeSingle();
    final current = (maybe?['completions'] as int?) ?? 0;
    final previousStreak = (maybe?['streak'] as int?) ?? 0;
    DateTime? lastCheckAt;
    final lastRaw = maybe?['last_check_at'];
    if (lastRaw != null) {
      try {
        lastCheckAt = DateTime.parse(lastRaw.toString()).toLocal();
      } catch (_) {}
    }
    final nowLocal = DateTime.now();
    final checkedToday =
        lastCheckAt != null && _isSameDay(lastCheckAt, nowLocal);
    if (checkedToday) {
      await _undoCompleteOnline(
        userId: user.id,
        habitId: id,
        currentCompletions: current,
        currentStreak: previousStreak,
      );
      return;
    }
    final nowUtc = DateTime.now().toUtc();
    final nowIso = nowUtc.toIso8601String();
    final nextStreak = previousStreak + 1;
    await _client.from('habit_logs').insert({
      'id': _uuid.v4(),
      'habit_id': id,
      'user_id': user.id,
      'completed_at': nowIso,
      'created_at': nowIso,
    });
    await _client
        .from('habits')
        .update({
          'completions': current + 1,
          'streak': nextStreak,
          'last_check_at': nowIso,
          'updated_at': nowIso,
        })
        .eq('id', id)
        .eq('user_id', user.id);
    final title = maybe?['title']?.toString();
    await _historyService.logHabitCheckin(id, title: title);
  }

  Future<void> _undoCompleteOnline({
    required String userId,
    required String habitId,
    required int currentCompletions,
    required int currentStreak,
  }) async {
    final now = DateTime.now().toUtc();
    final start = DateTime.utc(now.year, now.month, now.day);
    final logs = await _client
        .from('habit_logs')
        .select('id')
        .eq('habit_id', habitId)
        .eq('user_id', userId)
        .gte('completed_at', start.toIso8601String())
        .order('completed_at', ascending: false);
    final ids = (logs as List?)
        ?.map((e) => (e as Map)['id']?.toString())
        .whereType<String>()
        .toList();
    if (ids == null || ids.isEmpty) return;
    final nowIso = DateTime.now().toIso8601String();
    final quoted = ids.map((id) => '"$id"').join(',');
    await _client
        .from('habit_logs')
        .delete()
        .filter('id', 'in', '($quoted)');
    final newCompletions =
        (currentCompletions - 1).clamp(0, currentCompletions);
    final newStreak = (currentStreak - 1).clamp(0, currentStreak);
    await _client
        .from('habits')
        .update({
          'completions': newCompletions,
          'streak': newStreak,
          'last_check_at': null,
          'updated_at': nowIso,
        })
        .eq('id', habitId)
        .eq('user_id', userId);
  }

  @override
  Future<List<Habit>> getFocusedHabits() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return _localStore.where((h) => h.isFocused).toList(growable: false);
    }
    final res = await _client
        .from('habits')
        .select()
        .eq('user_id', user.id)
        .eq('is_focused', true);
    return (res as List)
        .map((e) => _fromDb(Map<String, dynamic>.from(e as Map)))
        .toList(growable: false);
  }

  @override
  Future<List<Habit>> getLooseHabits() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return _localStore.where((h) => h.isLooseHabit).toList(growable: false);
    }
    final res = await _client
        .from('habits')
        .select()
        .eq('user_id', user.id)
        .eq('is_loose', true);
    return (res as List)
        .map((e) => _fromDb(Map<String, dynamic>.from(e as Map)))
        .toList(growable: false);
  }
}
