part of 'package:habit_tracker/core/database/app_database.dart';

class HistoryStats extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get date => text()();
  TextColumn get userId => text()();
  IntColumn get completedCount => integer().withDefault(const Constant(0))();
  IntColumn get totalCount => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer()();
}
