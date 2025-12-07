import 'package:drift/drift.dart';

import '../app_database.dart';

part 'routine_dao.g.dart';

class RoutineWithItems {
  RoutineWithItems({
    required this.routine,
    required this.items,
  });

  final Routine routine;
  final List<RoutineItem> items;
}

class RoutineItemDetail {
  RoutineItemDetail({
    required this.routine,
    required this.item,
  });

  final Routine routine;
  final RoutineItem item;
}

@DriftAccessor(tables: [Routines, RoutineItems])
class RoutineDao extends DatabaseAccessor<AppDatabase> with _$RoutineDaoMixin {
  RoutineDao(AppDatabase db) : super(db);

  Future<int> createRoutine({
    required String userId,
    required String name,
    String? description,
    String? icon,
    String? color,
    String? scheduledTime,
    required List<String> activities,
    required List<int> activityDurations,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    return transaction(() async {
      final routineId = await into(routines).insert(
        RoutinesCompanion(
          userId: Value(userId),
          name: Value(name),
          description: Value(description),
          icon: Value(icon),
          color: Value(color),
          scheduledTime: Value(scheduledTime),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      for (var i = 0; i < activities.length; i++) {
        final title = activities[i].trim();
        if (title.isEmpty) continue;
        final duration = i < activityDurations.length
            ? activityDurations[i]
            : activityDurations.isNotEmpty
                ? activityDurations.last
                : 5;
        await into(routineItems).insert(
          RoutineItemsCompanion(
            routineId: Value(routineId),
            title: Value(title),
            isOptional: const Value(false),
            position: Value(i),
            createdAt: Value(now),
            durationMinutes: Value(duration),
          ),
        );
      }

      return routineId;
    });
  }

  Stream<List<RoutineWithItems>> watchRoutines(String userId) {
    final query = select(routines)..where((tbl) => tbl.userId.equals(userId));
    return query.watch().asyncMap((rows) async {
      final result = <RoutineWithItems>[];
      for (final routine in rows) {
        final itemsQuery = (select(routineItems)
              ..where((tbl) => tbl.routineId.equals(routine.id))
              ..orderBy(
                [(tbl) => OrderingTerm(expression: tbl.position)],
              ))
            .get();
        final items = await itemsQuery;
        result.add(RoutineWithItems(routine: routine, items: items));
      }
      return result;
    });
  }

  Future<RoutineWithItems?> getRoutine(int id) async {
    final routine =
        await (select(routines)..where((tbl) => tbl.id.equals(id))).getSingleOrNull();
    if (routine == null) return null;
    final items = await (select(routineItems)
          ..where((tbl) => tbl.routineId.equals(id))
          ..orderBy([(tbl) => OrderingTerm(expression: tbl.position)]))
        .get();
    return RoutineWithItems(routine: routine, items: items);
  }

  Future<RoutineItemDetail?> getRoutineItemDetail(
    int routineId,
    int itemId,
  ) async {
    final routine =
        await (select(routines)..where((tbl) => tbl.id.equals(routineId)))
            .getSingleOrNull();
    if (routine == null) return null;
    final item = await (select(routineItems)
          ..where(
            (tbl) => tbl.id.equals(itemId) & tbl.routineId.equals(routineId),
          ))
        .getSingleOrNull();
    if (item == null) return null;
    return RoutineItemDetail(routine: routine, item: item);
  }

  Future<void> deleteRoutine(int id) async {
    return transaction(() async {
      await (delete(routineItems)..where((tbl) => tbl.routineId.equals(id))).go();
      await (delete(routines)..where((tbl) => tbl.id.equals(id))).go();
    });
  }
}
