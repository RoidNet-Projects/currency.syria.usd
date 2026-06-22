import 'package:hive/hive.dart';
import 'currency.dart';
import 'gold.dart';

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
    return Snapshot(
      currencies: (json['currencies'] as List)
          .map((e) => Currency.fromJson(e as Map<String, dynamic>))
          .toList(),
      gold: Gold.fromJson(json['gold'] as Map<String, dynamic>),
      lastUpdated: DateTime.parse(json['last_updated'] as String),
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
