// lib/core/network/api_client.dart
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Holds the current server address (defaulting to localhost)
final serverUrlProvider =
    StateProvider<String>((ref) => "http://127.0.0.1:8000");

final apiClientProvider = Provider<ApiClient>((ref) {
  final baseUrl = ref.watch(serverUrlProvider);
  return ApiClient(baseUrl);
});

class ApiClient {
  final Dio dio;

  ApiClient(String baseUrl)
      : dio = Dio(
          BaseOptions(
            baseUrl: baseUrl,
            connectTimeout: const Duration(seconds: 5),
            receiveTimeout: const Duration(seconds: 5),
            headers: {'Content-Type': 'application/json'},
          ),
        ) {
    if (kDebugMode) {
      dio.interceptors
          .add(LogInterceptor(responseBody: false, requestBody: true));
    }
  }

  Future<bool> checkConnection() async {
    try {
      final res = await dio.get('/docs');
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
