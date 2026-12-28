import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:job_hub/core/errors/api_exception.dart';
import 'package:job_hub/core/network/api_client.dart';

void main() {
  group('ApiClient error mapping', () {
    const expectedTypes = <int, ApiErrorType>{
      400: ApiErrorType.validation,
      401: ApiErrorType.unauthorized,
      403: ApiErrorType.forbidden,
      404: ApiErrorType.notFound,
      409: ApiErrorType.validation,
      422: ApiErrorType.validation,
      500: ApiErrorType.server,
      502: ApiErrorType.server,
      503: ApiErrorType.server,
      418: ApiErrorType.unknown,
    };

    for (final entry in expectedTypes.entries) {
      test('maps HTTP ${entry.key} to ${entry.value.name}', () async {
        final client = _clientWithResponse(
          statusCode: entry.key,
          body: _errorBody(
            code: 'BACKEND_ERROR',
            message: 'Backend rejected the request.',
          ),
        );

        await expectLater(
          client.get<Object>('/resource'),
          throwsA(
            isA<ApiException>()
                .having((error) => error.type, 'type', entry.value)
                .having((error) => error.statusCode, 'statusCode', entry.key)
                .having(
                  (error) => error.message,
                  'message',
                  'Backend rejected the request.',
                )
                .having((error) => error.code, 'code', 'BACKEND_ERROR'),
          ),
        );
        client.close();
      });
    }

    test('preserves backend error code, message, and details', () async {
      final client = _clientWithResponse(
        statusCode: 422,
        body: jsonEncode({
          'success': false,
          'error': {
            'code': 'VALIDATION_ERROR',
            'message': 'Email address is invalid.',
            'details': {
              'field': 'email',
              'reason': 'invalid_format',
            },
          },
        }),
      );

      await expectLater(
        client.get<Object>('/users'),
        throwsA(
          isA<ApiException>()
              .having((error) => error.type, 'type', ApiErrorType.validation)
              .having((error) => error.code, 'code', 'VALIDATION_ERROR')
              .having(
                (error) => error.message,
                'message',
                'Email address is invalid.',
              )
              .having(
            (error) => error.details,
            'details',
            {
              'field': 'email',
              'reason': 'invalid_format',
            },
          ),
        ),
      );
      client.close();
    });

    test('maps socket and client network failures to network errors', () async {
      final socketClient = ApiClient(
        httpClient: MockClient((_) async {
          throw const SocketException('No route to host');
        }),
        tokenProvider: () async => 'test-token',
        baseUrl: 'http://localhost/api',
      );

      await expectLater(
        socketClient.get<Object>('/resource'),
        throwsA(
          isA<ApiException>().having(
            (error) => error.type,
            'type',
            ApiErrorType.network,
          ),
        ),
      );
      socketClient.close();

      final networkClient = ApiClient(
        httpClient: MockClient((_) async {
          throw http.ClientException('Connection failed');
        }),
        tokenProvider: () async => 'test-token',
        baseUrl: 'http://localhost/api',
      );

      await expectLater(
        networkClient.get<Object>('/resource'),
        throwsA(
          isA<ApiException>().having(
            (error) => error.type,
            'type',
            ApiErrorType.network,
          ),
        ),
      );
      networkClient.close();
    });

    test('maps request timeouts to network errors', () async {
      final client = ApiClient(
        httpClient: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 25));
          return http.Response('{"success":true,"data":{}}', 200);
        }),
        tokenProvider: () async => 'test-token',
        baseUrl: 'http://localhost/api',
        timeout: const Duration(milliseconds: 1),
      );

      await expectLater(
        client.get<Object>('/resource'),
        throwsA(
          isA<ApiException>().having(
            (error) => error.type,
            'type',
            ApiErrorType.network,
          ),
        ),
      );
      client.close();
    });

    test('uses a fallback message for malformed non-success error bodies',
        () async {
      final client = _clientWithResponse(statusCode: 400, body: '{invalid');

      await expectLater(
        client.get<Object>('/resource'),
        throwsA(
          isA<ApiException>()
              .having((error) => error.type, 'type', ApiErrorType.validation)
              .having((error) => error.statusCode, 'statusCode', 400)
              .having(
                (error) => error.message,
                'message',
                'The request contains invalid or conflicting data.',
              ),
        ),
      );
      client.close();
    });

    test('maps malformed and unexpected successful bodies to unknown',
        () async {
      for (final body in [
        'not-json',
        '{"success":true}',
        '{"success":false,"error":{"message":"Unexpected envelope"}}',
      ]) {
        final client = _clientWithResponse(statusCode: 200, body: body);

        await expectLater(
          client.get<Object>('/resource'),
          throwsA(
            isA<ApiException>().having(
              (error) => error.type,
              'type',
              ApiErrorType.unknown,
            ),
          ),
        );
        client.close();
      }
    });
  });
}

ApiClient _clientWithResponse({
  required int statusCode,
  required String body,
}) {
  return ApiClient(
    httpClient: MockClient((_) async => http.Response(body, statusCode)),
    tokenProvider: () async => 'test-token',
    baseUrl: 'http://localhost/api',
  );
}

String _errorBody({required String code, required String message}) {
  return jsonEncode({
    'success': false,
    'error': {
      'code': code,
      'message': message,
    },
  });
}
