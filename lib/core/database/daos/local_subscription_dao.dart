import 'package:drift/drift.dart';

import '../app_database.dart';

part 'local_subscription_dao.g.dart';

@DriftAccessor(tables: [LocalSubscriptions])
class LocalSubscriptionDao extends DatabaseAccessor<AppDatabase>
    with _$LocalSubscriptionDaoMixin {
  LocalSubscriptionDao(AppDatabase db) : super(db);

  Future<LocalSubscription?> load() {
    return select(localSubscriptions).getSingleOrNull();
  }

  Future<LocalSubscription> upsert(LocalSubscription data) async {
    await into(localSubscriptions).insertOnConflictUpdate(data);
    return select(localSubscriptions).getSingle();
  }

  Future<LocalSubscription> createDefault() async {
    final id = await into(localSubscriptions).insert(LocalSubscriptionsCompanion(
      plan: const Value('free'),
      isPremium: const Value(false),
      lastSyncedAt: Value(DateTime.now().millisecondsSinceEpoch),
    ));
    return (select(localSubscriptions)..where((tbl) => tbl.id.equals(id))).getSingle();
  }
}
