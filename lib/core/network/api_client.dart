import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../constants/app_constants.dart';
import 'api_error.dart';

typedef IdTokenProvider = Future<String?> Function();

/// Core REST client (PR 3 contract interface) for calling the Express backend.
class ApiClient {
  ApiClient({
    http.Client? httpClient,
    String? baseUrl,
    IdTokenProvider? tokenProvider,
  })  : _httpClient = httpClient ?? http.Client(),
        _baseUrl = _normalizeBaseUrl(
          baseUrl ??
              const String.fromEnvironment(
                'API_BASE_URL',
                defaultValue: 'http://10.0.2.2:5001/jobhub-smny/us-central1/api',
              ),
        ),
        _tokenProvider = tokenProvider ?? _defaultTokenProvider;

  final http.Client _httpClient;
  final String _baseUrl;
  final IdTokenProvider _tokenProvider;

  static String _normalizeBaseUrl(String raw) {
    return raw.endsWith('/') ? raw.substring(0, raw.length - 1) : raw;
  }

  static Future<String?> _defaultTokenProvider() async {
    return FirebaseAuth.instance.currentUser?.getIdToken();
  }

  Uri _buildUri(String path) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$_baseUrl$normalizedPath');
  }

  Future<Map<String, String>> _buildHeaders() async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    final token = await _tokenProvider();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Future<dynamic> get(String path) async {
    return _send(
      () async => _httpClient
          .get(_buildUri(path), headers: await _buildHeaders())
          .timeout(const Duration(seconds: AppConstants.networkTimeoutSeconds)),
    );
  }

  Future<dynamic> post(String path, {Map<String, dynamic>? body}) async {
    return _send(
      () async => _httpClient
          .post(
            _buildUri(path),
            headers: await _buildHeaders(),
            body: body == null ? null : jsonEncode(body),
          )
          .timeout(const Duration(seconds: AppConstants.networkTimeoutSeconds)),
    );
  }

  Future<dynamic> put(String path, {Map<String, dynamic>? body}) async {
    return _send(
      () async => _httpClient
          .put(
            _buildUri(path),
            headers: await _buildHeaders(),
            body: body == null ? null : jsonEncode(body),
          )
          .timeout(const Duration(seconds: AppConstants.networkTimeoutSeconds)),
    );
  }

  Future<dynamic> patch(String path, {Map<String, dynamic>? body}) async {
    return _send(
      () async => _httpClient
          .patch(
            _buildUri(path),
            headers: await _buildHeaders(),
            body: body == null ? null : jsonEncode(body),
          )
          .timeout(const Duration(seconds: AppConstants.networkTimeoutSeconds)),
    );
  }

  Future<dynamic> delete(String path) async {
    return _send(
      () async => _httpClient
          .delete(_buildUri(path), headers: await _buildHeaders())
          .timeout(const Duration(seconds: AppConstants.networkTimeoutSeconds)),
    );
  }

  Future<dynamic> _send(Future<http.Response> Function() requestFn) async {
    try {
      final response = await requestFn();
      return _parseResponse(response);
    } catch (error) {
      throw mapNetworkException(error);
    }
  }

  dynamic _parseResponse(http.Response response) {
    Map<String, dynamic>? decoded;
    if (response.body.isNotEmpty) {
      try {
        final raw = jsonDecode(response.body);
        if (raw is Map<String, dynamic>) {
          decoded = raw;
        }
      } on FormatException {
        throw ApiException(
          type: response.statusCode >= 500
              ? ApiErrorType.server
              : ApiErrorType.unknown,
          code: response.statusCode >= 500 ? 'INTERNAL_ERROR' : 'UNKNOWN_ERROR',
          message: 'Invalid JSON response from server.',
          statusCode: response.statusCode,
        );
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded != null && decoded.containsKey('data')) {
        return decoded['data'];
      }
      return decoded;
    }

    final errorMap = decoded?['error'] as Map<String, dynamic>?;
    final details = errorMap?['details'];
    throw mapHttpStatusToApiException(
      statusCode: response.statusCode,
      code: errorMap?['code'] as String?,
      message: errorMap?['message'] as String?,
      details: details is Map<String, dynamic> ? details : null,
    );
  }
}

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient();
});
