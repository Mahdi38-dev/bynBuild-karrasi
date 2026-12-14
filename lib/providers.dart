import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'database_service.dart';
import 'models.dart';
import 'utils.dart';

final dbProvider = Provider<DatabaseService>((ref) => DatabaseService.instance);

/// يزيد كل ما تتغير البيانات عشان تتحدث كل الشاشات
final versionProvider = StateProvider<int>((ref) => 0);

void refreshData(WidgetRef ref) =>
    ref.read(versionProvider.notifier).state++;

final customersProvider = FutureProvider<List<Customer>>((ref) {
  ref.watch(versionProvider);
  return ref.read(dbProvider).customers();
});

final customerProvider = FutureProvider.family<Customer?, int>((ref, id) {
  ref.watch(versionProvider);
  return ref.read(dbProvider).customer(id);
});

final txnsProvider = FutureProvider.family<List<Txn>, int>((ref, id) {
  ref.watch(versionProvider);
  return ref.read(dbProvider).transactions(id);
});

final statsProvider = FutureProvider<DayStats>((ref) {
  ref.watch(versionProvider);
  return ref.read(dbProvider).stats(dateKey(DateTime.now()));
});
