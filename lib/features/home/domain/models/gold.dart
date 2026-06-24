import 'package:hive/hive.dart';

@HiveType(typeId: 2)
class GoldPrice {
  @HiveField(0)
  final double buy;
  @HiveField(1)
  final double sell;
  @HiveField(2)
  final double change;

  GoldPrice({required this.buy, required this.sell, required this.change});

  factory GoldPrice.fromJson(Map<String, dynamic> json) {
    return GoldPrice(
      buy: (json['buy'] as num?)?.toDouble() ?? 0.0,
      sell: (json['sell'] as num?)?.toDouble() ?? 0.0,
      change: (json['change'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {'buy': buy, 'sell': sell, 'change': change};
  }
}

@HiveType(typeId: 3)
class Gold {
  @HiveField(0)
  final GoldPrice k21;
  @HiveField(1)
  final GoldPrice k22;
  @HiveField(2)
  final GoldPrice k18;
  @HiveField(3)
  final GoldPrice k24;
  @HiveField(4)
  final GoldPrice k14;

  Gold({
    required this.k21,
    required this.k22,
    required this.k18,
    required this.k24,
    required this.k14,
  });

  factory Gold.fromJson(Map<String, dynamic> json) {
    return Gold(
      k21: GoldPrice.fromJson(json['21k'] as Map<String, dynamic>? ?? {}),
      k22: GoldPrice.fromJson(json['22k'] as Map<String, dynamic>? ?? {}),
      k18: GoldPrice.fromJson(json['18k'] as Map<String, dynamic>? ?? {}),
      k24: GoldPrice.fromJson(json['24k'] as Map<String, dynamic>? ?? {}),
      k14: GoldPrice.fromJson(json['14k'] as Map<String, dynamic>? ?? {}),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '21k': k21.toJson(),
      '22k': k22.toJson(),
      '18k': k18.toJson(),
      '24k': k24.toJson(),
      '14k': k14.toJson(),
    };
  }
}
