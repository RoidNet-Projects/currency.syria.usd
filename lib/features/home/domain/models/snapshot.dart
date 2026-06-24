import 'package:hive/hive.dart';
import 'currency.dart';
import 'gold.dart';
import 'currency_utils.dart';

@HiveType(typeId: 4)
class Snapshot {
  @HiveField(0)
  final List<Currency> currencies;
  @HiveField(1)
  final Gold gold;
  @HiveField(2)
  final DateTime lastUpdated;

  Snapshot({
    required this.currencies,
    required this.gold,
    required this.lastUpdated,
  });

  Snapshot copyWith({
    List<Currency>? currencies,
    Gold? gold,
    DateTime? lastUpdated,
  }) {
    return Snapshot(
      currencies: currencies ?? this.currencies,
      gold: gold ?? this.gold,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }

  factory Snapshot.fromJson(Map<String, dynamic> json) {
    final currenciesMap = json['currencies'] as Map<String, dynamic>? ?? {};
    final goldMap = json['gold'] as Map<String, dynamic>? ?? {};

    final Set<String> currencyCodes = currenciesMap.keys.map((e) => e.split(':')[0]).toSet();

    final List<Currency> currenciesList = currencyCodes.map((code) {
      final damascusKey = '$code:damascus';
      final hassakahKey = '$code:alhasakah';

      final damascusData = currenciesMap[damascusKey] as Map<String, dynamic>? ?? {};
      final hassakahData = currenciesMap[hassakahKey] as Map<String, dynamic>? ?? {};

      double change24h = 0.0;
      if (damascusData['change'] != null) {
        change24h = (damascusData['change'] as num).toDouble();
      }

      String direction = 'stable';
      if (change24h > 0) {
        direction = 'up';
      } else if (change24h < 0) {
        direction = 'down';
      }

      return Currency(
        code: code,
        nameAr: CurrencyUtils.getNameAr(code),
        flag: CurrencyUtils.getFlag(code),
        damascus: CurrencyRate.fromJson(damascusData),
        hassakah: CurrencyRate.fromJson(hassakahData),
        change24h: change24h,
        direction: direction,
      );
    }).toList();

    return Snapshot(
      currencies: currenciesList,
      gold: Gold(
        k21: GoldPrice.fromJson(goldMap['21k:damascus'] as Map<String, dynamic>? ?? {}),
        k22: GoldPrice.fromJson(goldMap['22k:damascus'] as Map<String, dynamic>? ?? {}),
        k18: GoldPrice.fromJson(goldMap['18k:damascus'] as Map<String, dynamic>? ?? {}),
        k24: GoldPrice.fromJson(goldMap['24k:damascus'] as Map<String, dynamic>? ?? {}),
        k14: GoldPrice.fromJson(goldMap['14k:damascus'] as Map<String, dynamic>? ?? {}),
      ),
      lastUpdated: DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'currencies': currencies.map((e) => e.toJson()).toList(),
      'gold': gold.toJson(),
      'last_updated': lastUpdated.toIso8601String(),
    };
  }
}
