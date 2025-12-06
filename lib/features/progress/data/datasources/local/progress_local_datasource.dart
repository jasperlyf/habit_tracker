import 'package:habit_tracker/core/database/app_database.dart';

abstract class ProgressLocalDataSource {
  Future<HistoryStat?> statForDay(String dayKey, String userId);
  Future<void> upsertStat(HistoryStatsCompanion entry);
  Future<List<HistoryStat>> statsBetween({
    required String userId,
    required String startDay,
    required String endDay,
  });
}
