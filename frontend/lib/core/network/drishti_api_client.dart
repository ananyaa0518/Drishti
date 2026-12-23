
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

/// Structured exception raised by [DrishtiApiClient] for network, timeout,
/// parsing, or non-2xx HTTP responses.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.code = 'API_ERROR',
  });

  final String message;
  final int? statusCode;
  final String code;

  @override
  String toString() => 'ApiException($code, status=$statusCode): $message';
}

/// Centralized HTTP client for the Drishti FastAPI backend (`/api/`).
/// Holds no API keys or third-party provider secrets.
class DrishtiApiClient {
  DrishtiApiClient({
    String? baseUrl,
    http.Client? httpClient,
    this.timeout = ApiConfig.requestTimeout,
  })  : baseUrl = (baseUrl ?? ApiConfig.baseUrl).replaceAll(RegExp(r'/+$'), ''),
        _client = httpClient ?? http.Client();

  final String baseUrl;
  final http.Client _client;
  final Duration timeout;

  Uri _buildUri(String path, [Map<String, String>? queryParameters]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$baseUrl$normalizedPath');
    if (queryParameters == null || queryParameters.isEmpty) return uri;
    return uri.replace(queryParameters: queryParameters);
  }

  Map<String, String> get _headers => const {
        'Accept': 'application/json',
        'Content-Type': 'application/json; charset=utf-8',
      };

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? queryParameters,
  }) async {
    try {
      final response = await _client
          .get(_buildUri(path, queryParameters), headers: _headers)
          .timeout(timeout);
      return _decodeResponse(response);
    } on TimeoutException {
      throw const ApiException(
        message: 'The server took too long to respond. Please try again.',
        code: 'TIMEOUT',
      );
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
        message: 'Unable to reach Drishti backend. Check your connection.',
        code: 'NETWORK_ERROR',
      );
    }
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? queryParameters,
    Duration? requestTimeout,
  }) async {
    try {
      final response = await _client
          .post(
            _buildUri(path, queryParameters),
            headers: _headers,
            body: body == null ? null : jsonEncode(body),
          )
          .timeout(requestTimeout ?? timeout);
      return _decodeResponse(response);
    } on TimeoutException {
      throw const ApiException(
        message: 'The server took too long to respond. Please try again.',
        code: 'TIMEOUT',
      );
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
        message: 'Unable to reach Drishti backend. Check your connection.',
        code: 'NETWORK_ERROR',
      );
    }
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    Map<String, dynamic>? decoded;
    if (response.body.isNotEmpty) {
      try {
        final raw = jsonDecode(response.body);
        if (raw is Map<String, dynamic>) {
          decoded = raw;
        }
      } catch (_) {
        throw ApiException(
          message: 'Received an invalid response from the server.',
          statusCode: response.statusCode,
          code: 'INVALID_JSON',
        );
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final detail = decoded?['detail']?.toString() ??
          decoded?['message']?.toString() ??
          'Request failed with status ${response.statusCode}.';
      throw ApiException(
        message: detail,
        statusCode: response.statusCode,
        code: response.statusCode == 404
            ? 'NOT_FOUND'
            : (response.statusCode == 400
                ? 'BAD_REQUEST'
                : (response.statusCode == 409
                    ? 'CONFLICT'
                    : 'HTTP_${response.statusCode}')),
      );
    }

    return decoded ?? const {};
  }

  void close() => _client.close();
}
