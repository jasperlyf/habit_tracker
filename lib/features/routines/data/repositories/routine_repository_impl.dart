import '../../data/models/routine_model.dart';
import '../../domain/repositories/routine_repository.dart';
import 'package:habit_tracker/features/routines/data/supabase_routine_service.dart';
import 'package:habit_tracker/features/routines/data/supabase_routine_habit_service.dart';
import 'package:habit_tracker/models/routine.dart' as supa;
import 'package:habit_tracker/features/history/data/supabase_history_service.dart';

class RoutineRepositoryImpl implements RoutineRepository {
  RoutineRepositoryImpl({
    SupabaseRoutineService? service,
    SupabaseRoutineHabitService? habitService,
    SupabaseHistoryService? historyService,
  })  : _service = service ?? SupabaseRoutineService(),
        _habitService = habitService ?? SupabaseRoutineHabitService(),
        _historyService = historyService ?? SupabaseHistoryService();

  final SupabaseRoutineService _service;
  final SupabaseRoutineHabitService _habitService;
  final SupabaseHistoryService _historyService;

  @override
  Future<void> addRoutine(RoutineModel routine) async {
    final created = await _service.createRoutine(
      title: routine.name,
      description: routine.description,
      icon: null,
    );
    if (created != null) {
      if (routine.activities.isNotEmpty) {
        await _habitService.replaceActivities(
          routineId: created.id,
          activities: routine.activities,
        );
      }
      await _historyService.logRoutineCreate(created.id, title: routine.name);
    }
  }

  @override
  Future<void> deleteRoutine(String id) async {
    await _logRoutineDelete(id);
    await _service.deleteRoutine(localId: id, title: '');
  }

  @override
  Future<List<RoutineModel>> getRoutines() async {
    final res = await _service.fetchRoutines();
    return res
        .map(
          (r) => RoutineModel(
            id: r.id,
            name: r.title,
            description: r.description,
            createdAt: r.createdAt,
            activities: const [],
          ),
        )
        .toList();
  }

  @override
  Future<void> updateRoutine(RoutineModel routine) async {
    await _service.updateRoutine(
      supa.Routine(
        id: routine.id,
        userId: '', // user context handled in service
        title: routine.name,
        description: routine.description,
        icon: null,
        createdAt: routine.createdAt,
      ),
    );
    await _historyService.logRoutineUpdate(routine.id, title: routine.name);
  }

  Future<void> _logRoutineDelete(String id) async {
    String? title;
    try {
      final list = await _service.fetchRoutines();
      title = list
          .where((r) => r.id == id)
          .map((r) => r.title)
          .cast<String?>()
          .firstWhere((e) => e != null, orElse: () => null);
    } catch (_) {}
    await _historyService.logRoutineDelete(id, title: title);
  }
}
