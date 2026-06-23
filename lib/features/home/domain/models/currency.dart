import 'package:hive/hive.dart';
import 'currency_utils.dart';

@HiveType(typeId: 0)
class CurrencyRate {
  @HiveField(0)
  final double buy;
  @HiveField(1)
  final double sell;
  @HiveField(2)
  final double change;

  CurrencyRate({required this.buy, required this.sell, this.change = 0.0});

  CurrencyRate copyWith({
    double? buy,
    double? sell,
    double? change,
  }) {
    return CurrencyRate(
      buy: buy ?? this.buy,
      sell: sell ?? this.sell,
      change: change ?? this.change,
    );
  }

  factory CurrencyRate.fromJson(Map<String, dynamic> json) {
    return CurrencyRate(
      buy: (json['buy'] as num?)?.toDouble() ?? 0.0,
      sell: (json['sell'] as num?)?.toDouble() ?? 0.0,
      change: (json['change'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {'buy': buy, 'sell': sell, 'change': change};
  }
}

@HiveType(typeId: 1)
class Currency {
  @HiveField(0)
  final String code;
  @HiveField(1)
  final String nameAr;
  @HiveField(2)
  final String flag;
  @HiveField(3)
  final CurrencyRate damascus;
  @HiveField(4)
  final CurrencyRate hassakah;
  @HiveField(5)
  final double change24h;
  @HiveField(6)
  final String direction;

  Currency({
    required this.code,
    required this.nameAr,
    required this.flag,
    required this.damascus,
    required this.hassakah,
    required this.change24h,
    required this.direction,
  });

  Currency copyWith({
    String? code,
    String? nameAr,
    String? flag,
    CurrencyRate? damascus,
    CurrencyRate? hassakah,
    double? change24h,
    String? direction,
  }) {
    return Currency(
      code: code ?? this.code,
      nameAr: nameAr ?? this.nameAr,
      flag: flag ?? this.flag,
      damascus: damascus ?? this.damascus,
      hassakah: hassakah ?? this.hassakah,
      change24h: change24h ?? this.change24h,
      direction: direction ?? this.direction,
    );
  }

  factory Currency.fromJson(Map<String, dynamic> json) {
    return Currency(
      code: json['code'] as String,
      nameAr: json['name_ar'] as String? ?? CurrencyUtils.getNameAr(json['code'] as String),
      flag: json['flag'] as String? ?? CurrencyUtils.getFlag(json['code'] as String),
      damascus: CurrencyRate.fromJson(json['damascus'] as Map<String, dynamic>? ?? {}),
      hassakah: CurrencyRate.fromJson(json['hassakah'] as Map<String, dynamic>? ?? {}),
      change24h: (json['change_24h'] as num?)?.toDouble() ?? 0.0,
      direction: json['direction'] as String? ?? 'stable',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'code': code,
      'name_ar': nameAr,
      'flag': flag,
      'damascus': damascus.toJson(),
      'hassakah': hassakah.toJson(),
      'change_24h': change24h,
      'direction': direction,
    };
  }
}
