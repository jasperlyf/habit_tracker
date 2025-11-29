import '../../data/models/routine_model.dart';
import '../../domain/repositories/routine_repository.dart';
import 'package:habit_tracker/features/routines/data/supabase_routine_service.dart';
import 'package:habit_tracker/features/routines/data/supabase_routine_habit_service.dart';
import 'package:habit_tracker/models/routine.dart' as supa;

class RoutineRepositoryImpl implements RoutineRepository {
  RoutineRepositoryImpl({
    SupabaseRoutineService? service,
    SupabaseRoutineHabitService? habitService,
  })  : _service = service ?? SupabaseRoutineService(),
        _habitService = habitService ?? SupabaseRoutineHabitService();

  final SupabaseRoutineService _service;
  final SupabaseRoutineHabitService _habitService;

  @override
  Future<void> addRoutine(RoutineModel routine) async {
    final created = await _service.createRoutine(
      title: routine.name,
      description: routine.description,
      icon: null,
    );
    if (created != null && routine.activities.isNotEmpty) {
      await _habitService.replaceActivities(
        routineId: created.id,
        activities: routine.activities,
      );
    }
  }

  @override
  Future<void> deleteRoutine(String id) async {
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
  }
}
