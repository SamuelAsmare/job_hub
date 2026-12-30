import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:job_hub/core/errors/api_exception.dart';
import 'package:job_hub/core/network/api_client.dart';
import 'package:job_hub/features/profile/data/datasources/cv_storage_data_source.dart';

final class _FakePlatformFile extends PlatformFile {
  _FakePlatformFile({
    required this.name,
    required Uint8List bytes,
    String? extension,
  })  : _bytes = bytes,
        _extension = extension;

  final Uint8List _bytes;
  final String? _extension;

  @override
  final String name;

  @override
  String? get extension {
    if (_extension != null) return _extension;
    final dot = name.lastIndexOf('.');
    return dot >= 0 && dot < name.length - 1 ? name.substring(dot + 1) : null;
  }

  @override
  Uri get uri => Uri.file(name);

  @override
  int? lengthSync() => _bytes.length;

  @override
  Future<int?> length() async => _bytes.length;

  @override
  Future<Uint8List> readAsBytes() async => _bytes;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('CvStorageDataSource', () {
    test('uploads PDF bytes to backend and returns Supabase object path',
        () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/applications/cv');
        expect(request.headers['Authorization'], 'Bearer test-token');
        expect(request.headers['Content-Type'], startsWith('application/pdf'));
        expect(request.headers['X-File-Name'], 'abebe_cv.pdf');
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'cvReference': 'seeker_1/1234_abebe_cv.pdf',
              'cvFileName': 'abebe_cv.pdf',
            },
          }),
          201,
        );
      });

      final apiClient = ApiClient(
        httpClient: client,
        baseUrl: 'https://api.example.com',
        tokenProvider: () async => 'test-token',
      );
      final source = CvStorageDataSource(apiClient: apiClient);

      final result = await source.upload(
        _FakePlatformFile(
          name: 'abebe_cv.pdf',
          bytes: Uint8List.fromList(utf8.encode('%PDF-1.4!!')),
        ),
      );

      expect(result, 'seeker_1/1234_abebe_cv.pdf');
    });

    test('rejects unsupported file extension before network call', () async {
      final apiClient = ApiClient(
        httpClient: MockClient((_) async => throw UnimplementedError()),
        baseUrl: 'https://api.example.com',
        tokenProvider: () async => 'test-token',
      );
      final source = CvStorageDataSource(apiClient: apiClient);

      await expectLater(
        () => source.upload(
          _FakePlatformFile(
            name: 'notes.txt',
            bytes: Uint8List.fromList(utf8.encode('hello')),
          ),
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('rejects files larger than 5 MB', () async {
      final apiClient = ApiClient(
        httpClient: MockClient((_) async => throw UnimplementedError()),
        baseUrl: 'https://api.example.com',
        tokenProvider: () async => 'test-token',
      );
      final source = CvStorageDataSource(apiClient: apiClient);
      final oversized = Uint8List(CvStorageDataSource.maxCvBytes + 1);

      await expectLater(
        () => source.upload(
          _FakePlatformFile(
            name: 'huge.pdf',
            bytes: oversized,
          ),
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('throws ApiException when backend upload fails', () async {
      final client = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'success': false,
            'error': {
              'code': 'CV_UPLOAD_FAILED',
              'message': 'Could not upload CV right now. Please try again.',
            },
          }),
          502,
        );
      });
      final apiClient = ApiClient(
        httpClient: client,
        baseUrl: 'https://api.example.com',
        tokenProvider: () async => 'test-token',
      );
      final source = CvStorageDataSource(apiClient: apiClient);

      await expectLater(
        () => source.upload(
          _FakePlatformFile(
            name: 'cv.pdf',
            bytes: Uint8List.fromList(utf8.encode('%PDF-1.4')),
          ),
        ),
        throwsA(isA<ApiException>()),
      );
    });

    test('isValidStorageReference distinguishes Supabase paths from local paths',
        () {
      expect(
        CvStorageDataSource.isValidStorageReference(
          '/data/data/com.smny.job_hub/cache/file_picker/123/cv.pdf',
          'seeker_1',
        ),
        isFalse,
      );
      expect(
        CvStorageDataSource.isValidStorageReference(
          'seeker_1/123_cv.pdf',
          'seeker_1',
        ),
        isTrue,
      );
      expect(
        CvStorageDataSource.isValidStorageReference(
          'cvs/seeker_1/123_cv.pdf',
          'seeker_1',
        ),
        isTrue,
      );
    });
  });
}
