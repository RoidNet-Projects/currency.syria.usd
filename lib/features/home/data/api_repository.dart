import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../domain/models/snapshot.dart';
import '../../../core/config/app_config.dart';

class ApiRepository {
  final Dio _dio;

  ApiRepository() : _dio = Dio();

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
