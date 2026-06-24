import 'package:hive/hive.dart';
import 'currency.dart';
import 'gold.dart';
import 'snapshot.dart';

class CurrencyRateAdapter extends TypeAdapter<CurrencyRate> {
  @override
  final int typeId = 0;

  @override
  CurrencyRate read(BinaryReader reader) {
    return CurrencyRate(
      buy: reader.readDouble(),
      sell: reader.readDouble(),
      change: reader.readDouble(),
    );
  }

  @override
  void write(BinaryWriter writer, CurrencyRate obj) {
    writer.writeDouble(obj.buy);
    writer.writeDouble(obj.sell);
    writer.writeDouble(obj.change);
  }
}

class CurrencyAdapter extends TypeAdapter<Currency> {
  @override
  final int typeId = 1;

  @override
  Currency read(BinaryReader reader) {
    return Currency(
      code: reader.readString(),
      nameAr: reader.readString(),
      flag: reader.readString(),
      damascus: reader.read(),
      hassakah: reader.read(),
      change24h: reader.readDouble(),
      direction: reader.readString(),
    );
  }

  @override
  void write(BinaryWriter writer, Currency obj) {
    writer.writeString(obj.code);
    writer.writeString(obj.nameAr);
    writer.writeString(obj.flag);
    writer.write(obj.damascus);
    writer.write(obj.hassakah);
    writer.writeDouble(obj.change24h);
    writer.writeString(obj.direction);
  }
}

class GoldPriceAdapter extends TypeAdapter<GoldPrice> {
  @override
  final int typeId = 2;

  @override
  GoldPrice read(BinaryReader reader) {
    return GoldPrice(
      buy: reader.readDouble(),
      sell: reader.readDouble(),
      change: reader.readDouble(),
    );
  }

  @override
  void write(BinaryWriter writer, GoldPrice obj) {
    writer.writeDouble(obj.buy);
    writer.writeDouble(obj.sell);
    writer.writeDouble(obj.change);
  }
}

class GoldAdapter extends TypeAdapter<Gold> {
  @override
  final int typeId = 3;

  @override
  Gold read(BinaryReader reader) {
    return Gold(
      k21: reader.read(),
      k22: reader.read(),
      k18: reader.read(),
      k24: reader.read(),
      k14: reader.read(),
    );
  }

  @override
  void write(BinaryWriter writer, Gold obj) {
    writer.write(obj.k21);
    writer.write(obj.k22);
    writer.write(obj.k18);
    writer.write(obj.k24);
    writer.write(obj.k14);
  }
}

class SnapshotAdapter extends TypeAdapter<Snapshot> {
  @override
  final int typeId = 4;

  @override
  Snapshot read(BinaryReader reader) {
    return Snapshot(
      currencies: (reader.readList()).cast<Currency>(),
      gold: reader.read(),
      lastUpdated: DateTime.parse(reader.readString()),
    );
  }

  @override
  void write(BinaryWriter writer, Snapshot obj) {
    writer.writeList(obj.currencies);
    writer.write(obj.gold);
    writer.writeString(obj.lastUpdated.toIso8601String());
  }
}
