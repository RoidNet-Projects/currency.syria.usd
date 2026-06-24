class CryptoCoin {
  final String name;
  final String symbol;
  final double priceUsd;
  final double change24h;

  CryptoCoin({
    required this.name,
    required this.symbol,
    required this.priceUsd,
    required this.change24h,
  });

  factory CryptoCoin.fromJson(Map<String, dynamic> json) {
    final symbol = json['symbol'] as String;
    String name = symbol.replaceAll('USDT', '');
    if (symbol == 'BTCUSDT') name = 'Bitcoin';
    if (symbol == 'ETHUSDT') name = 'Ethereum';
    if (symbol == 'BNBUSDT') name = 'BNB';
    if (symbol == 'SOLUSDT') name = 'Solana';
    if (symbol == 'XRPUSDT') name = 'Ripple';
    if (symbol == 'ADAUSDT') name = 'Cardano';
    if (symbol == 'TRXUSDT') name = 'TRON';
    if (symbol == 'DOGEUSDT') name = 'Dogecoin';
    if (symbol == 'XLMUSDT') name = 'Stellar';
    if (symbol == 'LTCUSDT') name = 'Litecoin';
    if (symbol == 'USDCUSDT') name = 'USD Coin';

    return CryptoCoin(
      name: name,
      symbol: symbol.replaceAll('USDT', ''),
      priceUsd: double.tryParse(json['lastPrice'] as String? ?? '0') ?? 0.0,
      change24h: double.tryParse(json['priceChangePercent'] as String? ?? '0') ?? 0.0,
    );
  }
}
