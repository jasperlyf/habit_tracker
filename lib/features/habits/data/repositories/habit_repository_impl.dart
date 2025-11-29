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

  HabitModel _fromDb(Map<String, dynamic> map, Set<String> completedToday) {
    final id = map['id'].toString();
    return HabitModel(
      id: id,
      name: (map['title'] ?? map['name'] ?? '').toString(),
      cue: map['cue']?.toString() ?? '',
      craving: map['craving']?.toString() ?? '',
      response: map['response']?.toString() ?? '',
      reward: map['reward']?.toString() ?? '',
      frequency: _parseFrequency(map['frequency']),
      completions: (map['completions'] as int?) ?? 0,
      isFocused: map['is_focused'] == true,
      isLooseHabit: map['is_loose'] == true,
      routineId: map['routine_id']?.toString(),
      completedToday: completedToday.contains(id),
      masteryTarget: (map['mastery_target'] as int?) ?? 21,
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

  Map<String, dynamic> _toDb(Habit habit) {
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
      'is_focused': habit.isFocused,
      'is_loose': habit.isLooseHabit,
      'routine_id': habit.routineId,
      'mastery_target': habit.masteryTarget,
      'created_at': habit.createdAt.toIso8601String(),
      'updated_at': habit.updatedAt.toIso8601String(),
    };
  }

  Future<Set<String>> _completedToday(String userId) async {
    final now = DateTime.now().toUtc();
    final start = DateTime.utc(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));
    final logs = await _client
        .from('habit_logs')
        .select('habit_id')
        .eq('user_id', userId)
        .gte('completed_at', start.toIso8601String())
        .lt('completed_at', end.toIso8601String());
    return (logs as List)
        .map((e) => (e as Map)['habit_id']?.toString())
        .whereType<String>()
        .toSet();
  }

  @override
  Future<List<Habit>> getHabits() async {
    final user = _client.auth.currentUser;
    if (user == null) return List.unmodifiable(_localStore);
    final completedToday = await _completedToday(user.id);
    final res = await _client
        .from('habits')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false);
    return (res as List)
        .map((e) => _fromDb(Map<String, dynamic>.from(e as Map), completedToday))
        .toList(growable: false);
  }

  @override
  Future<void> addHabit(Habit habit) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      _localStore.add(habit);
      return;
    }
    final payload = _toDb(habit.copyWith(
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
    if (user == null) {
      final index = _localStore.indexWhere((h) => h.id == habit.id);
      if (index != -1) _localStore[index] = habit;
      return;
    }
    final payload = _toDb(habit.copyWith(updatedAt: DateTime.now()));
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
    await _historyService.logHabitDelete(null, title: title);
    await _client.from('habits').delete().eq('id', id).eq('user_id', user.id);
    await _client.from('habit_logs').delete().eq('habit_id', id).eq('user_id', user.id);
  }

  @override
  Future<void> markComplete(String id) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      final index = _localStore.indexWhere((h) => h.id == id);
      if (index != -1) {
        final h = _localStore[index];
        _localStore[index] = h.copyWith(
          completions: h.completions + 1,
          updatedAt: DateTime.now(),
        );
      }
      return;
    }
    final completedToday = await _completedToday(user.id);
    if (completedToday.contains(id)) return;
    final maybe = await _client
        .from('habits')
        .select('completions')
        .eq('id', id)
        .eq('user_id', user.id)
        .maybeSingle();
    final current = (maybe?['completions'] as int?) ?? 0;
    final nowIso = DateTime.now().toIso8601String();
    await _client.from('habit_logs').insert({
      'id': _uuid.v4(),
      'habit_id': id,
      'user_id': user.id,
      'completed_at': nowIso,
      'created_at': nowIso,
    });
    await _client
        .from('habits')
        .update({'completions': current + 1, 'updated_at': nowIso})
        .eq('id', id)
        .eq('user_id', user.id);
    final title = maybe?['title']?.toString();
    await _historyService.logHabitCheckin(id, title: title);
  }

  @override
  Future<List<Habit>> getFocusedHabits() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return _localStore.where((h) => h.isFocused).toList(growable: false);
    }
    final completedToday = await _completedToday(user.id);
    final res = await _client
        .from('habits')
        .select()
        .eq('user_id', user.id)
        .eq('is_focused', true);
    return (res as List)
        .map((e) => _fromDb(Map<String, dynamic>.from(e as Map), completedToday))
        .toList(growable: false);
  }

  @override
  Future<List<Habit>> getLooseHabits() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return _localStore.where((h) => h.isLooseHabit).toList(growable: false);
    }
    final completedToday = await _completedToday(user.id);
    final res = await _client
        .from('habits')
        .select()
        .eq('user_id', user.id)
        .eq('is_loose', true);
    return (res as List)
        .map((e) => _fromDb(Map<String, dynamic>.from(e as Map), completedToday))
        .toList(growable: false);
  }
}
