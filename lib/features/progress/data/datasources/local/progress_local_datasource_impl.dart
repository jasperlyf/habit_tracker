import 'package:habit_tracker/core/database/app_database.dart';

import 'progress_local_datasource.dart';

class ProgressLocalDataSourceImpl implements ProgressLocalDataSource {
  ProgressLocalDataSourceImpl(this._db);

  final AppDatabase _db;

  @override
  Future<HistoryStat?> statForDay(String dayKey, String userId) {
    return (_db.select(_db.historyStats)
          ..where((tbl) => tbl.id.equals(_composeId(userId, dayKey))))
        .getSingleOrNull();
  }

  @override
  Future<void> upsertStat(HistoryStatsCompanion entry) {
    return _db.into(_db.historyStats).insertOnConflictUpdate(entry);
  }

  @override
  Future<List<HistoryStat>> statsBetween({
    required String userId,
    required String startDay,
    required String endDay,
  }) {
    return (_db.select(_db.historyStats)
          ..where((tbl) => tbl.userId.equals(userId))
          ..where((tbl) => tbl.day.isBetweenValues(startDay, endDay))
          ..orderBy([(t) => OrderingTerm.asc(t.day)]))
        .get();
  }

  String _composeId(String userId, String day) => '$userId-$day';
}
