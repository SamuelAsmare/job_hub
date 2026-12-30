import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../constants/app_constants.dart';
import '../config/app_environment.dart';
import '../errors/api_exception.dart';
import 'api_response.dart';

typedef ApiTokenProvider = Future<String?> Function();
typedef ApiDecoder<T> = T Function(Object? json);

class ApiClient {
  ApiClient({
    http.Client? httpClient,
    ApiTokenProvider? tokenProvider,
    String? baseUrl,
    Duration? timeout,
  })  : _httpClient = httpClient ?? http.Client(),
        _ownsHttpClient = httpClient == null,
        _tokenProvider = tokenProvider ?? _firebaseIdToken,
        _baseUri = _parseBaseUri(baseUrl ?? defaultBaseUrl),
        _timeout = timeout ??
            const Duration(seconds: AppConstants.networkTimeoutSeconds);

  static String get defaultBaseUrl => AppEnvironment.apiBaseUrl;

  final http.Client _httpClient;
  final bool _ownsHttpClient;
  final ApiTokenProvider _tokenProvider;
  final Uri _baseUri;
  final Duration _timeout;

  static Future<String?> _firebaseIdToken() async {
    final user = FirebaseAuth.instance.currentUser;
    return user?.getIdToken();
  }

  static Uri _parseBaseUri(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw ArgumentError.value(
        value,
        'baseUrl',
        'Must be an HTTP(S) URL without a query or fragment.',
      );
    }

    final path = uri.path.replaceFirst(RegExp(r'/+$'), '');
    return uri.replace(path: '$path/');
  }

  Future<ApiResponse<T>> get<T>(
    String path, {
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
    ApiDecoder<T>? decode,
  }) {
    return request<T>(
      'GET',
      path,
      queryParameters: queryParameters,
      headers: headers,
      requiresAuth: requiresAuth,
      decode: decode,
    );
  }

  Future<Uint8List> getBytes(
    String path, {
    Map<String, String>? headers,
    bool requiresAuth = true,
  }) async {
    final request = http.Request('GET', _buildUri(path, null));
    request.headers['Accept'] = 'application/octet-stream';
    request.headers.addAll(headers ?? const {});

    if (requiresAuth) {
      final token = await _getIdToken();
      request.headers.removeWhere(
        (name, value) => name.toLowerCase() == 'authorization',
      );
      request.headers['Authorization'] = 'Bearer $token';
    }

    try {
      final streamedResponse =
          await _httpClient.send(request).timeout(_timeout);
      final response =
          await http.Response.fromStream(streamedResponse).timeout(_timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        Object? decoded;
        try {
          decoded = jsonDecode(response.body);
        } on FormatException {
          decoded = null;
        }
        throw _httpException(response.statusCode, decoded);
      }
      return response.bodyBytes;
    } on TimeoutException {
      throw const ApiException(
        type: ApiErrorType.network,
        message: 'The request timed out. Check your connection and try again.',
        code: 'NETWORK_ERROR',
      );
    } on SocketException {
      throw const ApiException(
        type: ApiErrorType.network,
        message:
            'Unable to reach the server. Check your connection and try again.',
        code: 'NETWORK_ERROR',
      );
    } on http.ClientException {
      throw const ApiException(
        type: ApiErrorType.network,
        message:
            'Unable to reach the server. Check your connection and try again.',
        code: 'NETWORK_ERROR',
      );
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
        type: ApiErrorType.unknown,
        message: 'The download failed unexpectedly.',
        code: 'UNKNOWN_ERROR',
      );
    }
  }

  Future<Uint8List> getExternalBytes(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      throw const FormatException('Invalid download URL.');
    }
    final request = http.Request('GET', uri);
    request.headers['Accept'] = 'application/octet-stream';

    try {
      final streamedResponse =
          await _httpClient.send(request).timeout(_timeout);
      final response =
          await http.Response.fromStream(streamedResponse).timeout(_timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw _httpException(response.statusCode, null);
      }
      return response.bodyBytes;
    } on TimeoutException {
      throw const ApiException(
        type: ApiErrorType.network,
        message: 'The request timed out. Check your connection and try again.',
        code: 'NETWORK_ERROR',
      );
    } on SocketException {
      throw const ApiException(
        type: ApiErrorType.network,
        message:
            'Unable to reach the server. Check your connection and try again.',
        code: 'NETWORK_ERROR',
      );
    } on http.ClientException {
      throw const ApiException(
        type: ApiErrorType.network,
        message:
            'Unable to reach the server. Check your connection and try again.',
        code: 'NETWORK_ERROR',
      );
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
        type: ApiErrorType.unknown,
        message: 'The download failed unexpectedly.',
        code: 'UNKNOWN_ERROR',
      );
    }
  }

  Future<ApiResponse<T>> postBytes<T>(
    String path, {
    required Uint8List bytes,
    required String contentType,
    Map<String, String>? headers,
    bool requiresAuth = true,
    ApiDecoder<T>? decode,
  }) async {
    final request = http.Request('POST', _buildUri(path, null));
    request.headers['Accept'] = 'application/json';
    request.headers.addAll(headers ?? const {});
    request.headers['Content-Type'] = contentType;
    request.bodyBytes = bytes;

    if (requiresAuth) {
      final token = await _getIdToken();
      request.headers.removeWhere(
        (name, value) => name.toLowerCase() == 'authorization',
      );
      request.headers['Authorization'] = 'Bearer $token';
    }

    final http.Response response;
    try {
      final streamedResponse =
          await _httpClient.send(request).timeout(_timeout);
      response =
          await http.Response.fromStream(streamedResponse).timeout(_timeout);
    } on TimeoutException {
      throw const ApiException(
        type: ApiErrorType.network,
        message: 'The request timed out. Check your connection and try again.',
        code: 'NETWORK_ERROR',
      );
    } on SocketException {
      throw const ApiException(
        type: ApiErrorType.network,
        message:
            'Unable to reach the server. Check your connection and try again.',
        code: 'NETWORK_ERROR',
      );
    } on http.ClientException {
      throw const ApiException(
        type: ApiErrorType.network,
        message:
            'Unable to reach the server. Check your connection and try again.',
        code: 'NETWORK_ERROR',
      );
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
        type: ApiErrorType.unknown,
        message: 'The upload failed unexpectedly.',
        code: 'UNKNOWN_ERROR',
      );
    }

    return _parseResponse<T>(response, decode);
  }

  Future<ApiResponse<T>> post<T>(
    String path, {
    Object? body,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
    ApiDecoder<T>? decode,
  }) {
    return request<T>(
      'POST',
      path,
      body: body,
      queryParameters: queryParameters,
      headers: headers,
      requiresAuth: requiresAuth,
      decode: decode,
    );
  }

  Future<ApiResponse<T>> put<T>(
    String path, {
    Object? body,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
    ApiDecoder<T>? decode,
  }) {
    return request<T>(
      'PUT',
      path,
      body: body,
      queryParameters: queryParameters,
      headers: headers,
      requiresAuth: requiresAuth,
      decode: decode,
    );
  }

  Future<ApiResponse<T>> patch<T>(
    String path, {
    Object? body,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
    ApiDecoder<T>? decode,
  }) {
    return request<T>(
      'PATCH',
      path,
      body: body,
      queryParameters: queryParameters,
      headers: headers,
      requiresAuth: requiresAuth,
      decode: decode,
    );
  }

  Future<ApiResponse<T>> delete<T>(
    String path, {
    Object? body,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
    ApiDecoder<T>? decode,
  }) {
    return request<T>(
      'DELETE',
      path,
      body: body,
      queryParameters: queryParameters,
      headers: headers,
      requiresAuth: requiresAuth,
      decode: decode,
    );
  }

  Future<ApiResponse<T>> request<T>(
    String method,
    String path, {
    Object? body,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
    ApiDecoder<T>? decode,
  }) async {
    final request = http.Request(method, _buildUri(path, queryParameters));
    request.headers['Accept'] = 'application/json';
    request.headers.addAll(headers ?? const {});
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      try {
        request.body = jsonEncode(body);
      } catch (_) {
        throw const ApiException(
          type: ApiErrorType.unknown,
          message: 'The request body could not be encoded.',
          code: 'UNKNOWN_ERROR',
        );
      }
    }

    if (requiresAuth) {
      final token = await _getIdToken();
      request.headers.removeWhere(
        (name, value) => name.toLowerCase() == 'authorization',
      );
      request.headers['Authorization'] = 'Bearer $token';
    }

    final http.Response response;
    try {
      final streamedResponse =
          await _httpClient.send(request).timeout(_timeout);
      response =
          await http.Response.fromStream(streamedResponse).timeout(_timeout);
    } on TimeoutException {
      throw const ApiException(
        type: ApiErrorType.network,
        message: 'The request timed out. Check your connection and try again.',
        code: 'NETWORK_ERROR',
      );
    } on SocketException {
      throw const ApiException(
        type: ApiErrorType.network,
        message:
            'Unable to reach the server. Check your connection and try again.',
        code: 'NETWORK_ERROR',
      );
    } on http.ClientException {
      throw const ApiException(
        type: ApiErrorType.network,
        message:
            'Unable to reach the server. Check your connection and try again.',
        code: 'NETWORK_ERROR',
      );
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
        type: ApiErrorType.unknown,
        message: 'The request failed unexpectedly.',
        code: 'UNKNOWN_ERROR',
      );
    }

    return _parseResponse<T>(response, decode);
  }

  Future<String> _getIdToken() async {
    try {
      final token = await _tokenProvider().timeout(_timeout);
      if (token == null || token.trim().isEmpty) {
        throw const ApiException(
          type: ApiErrorType.unauthorized,
          message: 'Sign in is required to access this resource.',
          code: 'UNAUTHORIZED',
        );
      }
      return token;
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        type: ApiErrorType.network,
        message: 'Timed out while checking your authentication.',
        code: 'NETWORK_ERROR',
      );
    } on SocketException {
      throw const ApiException(
        type: ApiErrorType.network,
        message:
            'Unable to refresh your authentication. Check your connection.',
        code: 'NETWORK_ERROR',
      );
    } on FirebaseAuthException catch (error) {
      if (error.code == 'network-request-failed') {
        throw const ApiException(
          type: ApiErrorType.network,
          message:
              'Unable to refresh your authentication. Check your connection.',
          code: 'NETWORK_ERROR',
        );
      }
      throw ApiException(
        type: ApiErrorType.unauthorized,
        message: 'Your session has expired. Sign in again to continue.',
        code: error.code,
      );
    } catch (_) {
      throw const ApiException(
        type: ApiErrorType.unknown,
        message: 'Unable to obtain an authentication token.',
        code: 'UNKNOWN_ERROR',
      );
    }
  }

  Uri _buildUri(String path, Map<String, String>? queryParameters) {
    final relativePath = path.startsWith('/') ? path.substring(1) : path;
    final uri = _baseUri.resolve(relativePath);
    if (queryParameters == null || queryParameters.isEmpty) {
      return uri;
    }
    return uri.replace(
      queryParameters: {...uri.queryParameters, ...queryParameters},
    );
  }

  ApiResponse<T> _parseResponse<T>(
    http.Response response,
    ApiDecoder<T>? decode,
  ) {
    Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw _httpException(response.statusCode, null);
      }
      throw ApiException(
        type: ApiErrorType.unknown,
        message: 'The server returned an invalid response.',
        statusCode: response.statusCode,
        code: 'UNKNOWN_ERROR',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _httpException(response.statusCode, decoded);
    }

    if (decoded is! Map) {
      throw ApiException(
        type: ApiErrorType.unknown,
        message: 'The server returned an invalid response.',
        statusCode: response.statusCode,
        code: 'UNKNOWN_ERROR',
      );
    }

    final envelope = Map<String, dynamic>.from(decoded);
    if (envelope['success'] != true || !envelope.containsKey('data')) {
      final error = envelope['error'];
      final errorBody = error is Map ? Map<String, dynamic>.from(error) : null;
      throw ApiException(
        type: ApiErrorType.unknown,
        message: _errorMessage(
            errorBody, 'The server returned an invalid response.'),
        statusCode: response.statusCode,
        code: _errorCode(errorBody) ?? 'UNKNOWN_ERROR',
        details: errorBody?['details'],
      );
    }

    final rawMeta = envelope['meta'];
    if (rawMeta != null && rawMeta is! Map) {
      throw ApiException(
        type: ApiErrorType.unknown,
        message: 'The server returned invalid response metadata.',
        statusCode: response.statusCode,
        code: 'UNKNOWN_ERROR',
      );
    }

    try {
      final data =
          decode == null ? envelope['data'] as T : decode(envelope['data']);
      final meta =
          rawMeta == null ? null : Map<String, dynamic>.from(rawMeta as Map);
      return ApiResponse<T>(data: data, meta: meta);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(
        type: ApiErrorType.unknown,
        message: 'The server response could not be parsed.',
        statusCode: response.statusCode,
        code: 'UNKNOWN_ERROR',
      );
    }
  }

  ApiException _httpException(int statusCode, Object? decoded) {
    final envelope = decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    final rawError = envelope?['error'];
    final error = rawError is Map ? Map<String, dynamic>.from(rawError) : null;
    final (type, defaultCode, defaultMessage) = switch (statusCode) {
      401 => (
          ApiErrorType.unauthorized,
          'UNAUTHORIZED',
          'Your session has expired or is not authorized.',
        ),
      403 => (
          ApiErrorType.forbidden,
          'FORBIDDEN',
          'You do not have permission to access this resource.',
        ),
      404 => (
          ApiErrorType.notFound,
          'NOT_FOUND',
          'The requested resource was not found.',
        ),
      400 || 409 || 422 => (
          ApiErrorType.validation,
          'VALIDATION_ERROR',
          'The request contains invalid or conflicting data.',
        ),
      >= 500 => (
          ApiErrorType.server,
          'INTERNAL_ERROR',
          'The server could not complete the request.',
        ),
      _ => (
          ApiErrorType.unknown,
          'UNKNOWN_ERROR',
          'The request failed with status $statusCode.',
        ),
    };

    return ApiException(
      type: type,
      message: _errorMessage(error, defaultMessage),
      statusCode: statusCode,
      code: _errorCode(error) ?? defaultCode,
      details: error?['details'],
    );
  }

  String? _errorCode(Map<String, dynamic>? error) {
    final code = error?['code'];
    return code is String && code.isNotEmpty ? code : null;
  }

  String _errorMessage(Map<String, dynamic>? error, String fallback) {
    final message = error?['message'];
    return message is String && message.isNotEmpty ? message : fallback;
  }

  void close() {
    if (_ownsHttpClient) {
      _httpClient.close();
    }
  }
}
