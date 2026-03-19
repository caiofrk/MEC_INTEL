// api_service.dart — Flutter-to-Backend REST Bridge
// Uses Dio with retry interceptor. All calls target localhost:8000 by default.
// The base URL is configurable via SettingsProvider for field deployment.

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../models/models.dart';

class ApiService {
  late Dio _dio;
  String _baseUrl;

  ApiService({String baseUrl = 'http://127.0.0.1:8000'}) : _baseUrl = baseUrl {
    _dio = _buildDio(baseUrl);
  }

  Dio _buildDio(String baseUrl) {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(
          minutes: 5,
        ), // LLM inference can be slow on ARM
        sendTimeout: const Duration(minutes: 2), // Large PDF upload tolerance
      ),
    );

    dio.interceptors.add(
      LogInterceptor(
        requestBody: kDebugMode,
        responseBody: kDebugMode,
        logPrint: (obj) => debugPrint('[API] $obj'),
      ),
    );

    return dio;
  }

  void updateBaseUrl(String newUrl) {
    _baseUrl = newUrl;
    _dio = _buildDio(newUrl);
  }

  String get baseUrl => _baseUrl;

  // ── Health ─────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> health() async {
    final res = await _dio.get('/health');
    return res.data as Map<String, dynamic>;
  }

  // ── Library ────────────────────────────────────────────────────────────────

  Future<List<ManualMeta>> listManuals() async {
    final res = await _dio.get('/library');
    return (res.data as List)
        .map((m) => ManualMeta.fromJson(m as Map<String, dynamic>))
        .toList();
  }

  Future<LibraryStats> getStats() async {
    final res = await _dio.get('/library/stats');
    return LibraryStats.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> deleteManual(String manualId) async {
    await _dio.delete('/library/$manualId');
  }

  // ── Ingestion ──────────────────────────────────────────────────────────────

  Future<IngestResponse> uploadManual(
    String filePath,
    String fileName, {
    void Function(int sent, int total)? onProgress,
  }) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath, filename: fileName),
    });

    final res = await _dio.post(
      '/ingest/upload',
      data: formData,
      onSendProgress: onProgress,
      options: Options(headers: {'Content-Type': 'multipart/form-data'}),
    );

    return IngestResponse.fromJson(res.data as Map<String, dynamic>);
  }

  // ── Query ──────────────────────────────────────────────────────────────────

  Future<QueryResponse> query(
    String question, {
    String? manualId,
    int topK = 5,
  }) async {
    final res = await _dio.post(
      '/query',
      data: {
        'question': question,
        if (manualId != null)
          'manual_id': manualId, // ignore: use_null_aware_elements
        'top_k': topK,
      },
    );
    return QueryResponse.fromJson(res.data as Map<String, dynamic>);
  }
}
