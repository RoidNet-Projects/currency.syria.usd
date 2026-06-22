import 'package:hive_flutter/hive_flutter.dart';
import '../domain/models/snapshot.dart';
import '../domain/models/currency.dart';
import '../domain/models/gold.dart';
import '../domain/models/hive_adapters.dart';

class CacheRepository {
  static const String snapshotBoxName = 'snapshotBox';
  static const String snapshotKey = 'latestSnapshot';

  Future<void> init() async {
    Hive.registerAdapter(CurrencyRateAdapter());
    Hive.registerAdapter(CurrencyAdapter());
    Hive.registerAdapter(GoldPriceAdapter());
    Hive.registerAdapter(GoldAdapter());
    Hive.registerAdapter(SnapshotAdapter());

    await Hive.openBox<Snapshot>(snapshotBoxName);
  }

  Snapshot? getCachedSnapshot() {
    final box = Hive.box<Snapshot>(snapshotBoxName);
    return box.get(snapshotKey);
  }

  Future<void> saveSnapshot(Snapshot snapshot) async {
    final box = Hive.box<Snapshot>(snapshotBoxName);
    await box.put(snapshotKey, snapshot);
  }
}
