import 'dart:convert';
import 'package:dio/dio.dart';
import '../../../core/config/app_config.dart';

class SseRepository {
  final Dio _dio;
  
  SseRepository() : _dio = Dio();

  Stream<Map<String, dynamic>> connectToLiveStream() async* {
    try {
      final response = await _dio.get<ResponseBody>(
        AppConfig.eventsEndpoint,
        options: Options(
          headers: {
            'Accept': 'text/event-stream',
            'Cache-Control': 'no-cache',
          },
          responseType: ResponseType.stream,
        ),
      );

      if (response.data != null) {
        await for (final chunk in response.data!.stream) {
          final stringChunk = utf8.decode(chunk);
          final lines = stringChunk.split('\n');
          for (final line in lines) {
            if (line.startsWith('data: ')) {
              final dataString = line.substring(6);
              if (dataString.isNotEmpty) {
                try {
                  final Map<String, dynamic> data = jsonDecode(dataString);
                  yield data;
                } catch (e) {
                  // Ignore parse errors on individual events
                }
              }
            }
          }
        }
      }
    } catch (e) {
      throw Exception('SSE Connection Error: $e');
    }
  }
}
