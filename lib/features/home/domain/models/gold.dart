import 'package:hive/hive.dart';

@HiveType(typeId: 2)
class GoldPrice {
  @HiveField(0)
  final double syp;
  @HiveField(1)
  final double usd;
  @HiveField(2)
  final double eur;

  GoldPrice({required this.syp, required this.usd, required this.eur});

  factory GoldPrice.fromJson(Map<String, dynamic> json) {
    return GoldPrice(
      syp: (json['syp'] as num).toDouble(),
      usd: (json['usd'] as num).toDouble(),
      eur: (json['eur'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {'syp': syp, 'usd': usd, 'eur': eur};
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

  Gold({
    required this.k21,
    required this.k22,
    required this.k18,
    required this.k24,
  });

  factory Gold.fromJson(Map<String, dynamic> json) {
    return Gold(
      k21: GoldPrice.fromJson(json['21k'] as Map<String, dynamic>),
      k22: GoldPrice.fromJson(json['22k'] as Map<String, dynamic>),
      k18: GoldPrice.fromJson(json['18k'] as Map<String, dynamic>),
      k24: GoldPrice.fromJson(json['24k'] as Map<String, dynamic>),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '21k': k21.toJson(),
      '22k': k22.toJson(),
      '18k': k18.toJson(),
      '24k': k24.toJson(),
    };
  }
}
