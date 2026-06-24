import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../domain/models/snapshot.dart';
import '../domain/models/crypto.dart';
import '../../../core/config/app_config.dart';

class ApiRepository {
  final Dio _dio;

  ApiRepository() : _dio = Dio();

  Future<List<CryptoCoin>> fetchCryptoCoins() async {
    try {
      final response = await _dio.get(
        'https://api.binance.com/api/v3/ticker/24hr',
        queryParameters: {
          'symbols': '["BTCUSDT","ETHUSDT","BNBUSDT","SOLUSDT","XRPUSDT","ADAUSDT","TRXUSDT","DOGEUSDT","XLMUSDT","LTCUSDT","USDCUSDT"]',
        },
        options: Options(
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 15),
        ),
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = response.data as List<dynamic>;
        return data.map((json) => CryptoCoin.fromJson(json as Map<String, dynamic>)).toList();
      } else {
        throw Exception('Failed to load crypto prices');
      }
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout) {
        throw Exception('انتهت مهلة الاتصال بخادم الأسعار');
      }
      throw Exception('Error fetching crypto prices: $e');
    } catch (e) {
      throw Exception('Error fetching crypto prices: $e');
    }
  }

  Future<Snapshot> fetchSnapshot() async {
    try {
      final response = await _dio.get(AppConfig.snapshotEndpoint);
      if (response.statusCode == 200) {
        // Use compute to parse JSON in a background isolate to keep UI 60FPS
        final jsonString = jsonEncode(response.data);
        return await compute(_parseSnapshot, jsonString);
      } else {
        throw Exception('Failed to load snapshot');
      }
    } catch (e) {
      throw Exception('Error fetching snapshot: $e');
    }
  }

  static Snapshot _parseSnapshot(String jsonString) {
    final Map<String, dynamic> jsonMap = jsonDecode(jsonString);
    final data = jsonMap['data'] as Map<String, dynamic>? ?? jsonMap;
    return Snapshot.fromJson(data);
  }
}
