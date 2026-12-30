import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../../../../core/network/api_client.dart';

class CvStorageDataSource {
  CvStorageDataSource({required ApiClient apiClient}) : _apiClient = apiClient;

  static const maxCvBytes = 5 * 1024 * 1024;

  final ApiClient _apiClient;

  /// Returns true when [reference] is a valid Supabase Storage object path for [userId].
  /// Legacy local paths (e.g. `/data/data/...`) or URLs return false.
  static bool isValidStorageReference(String? reference, String userId) {
    if (reference == null) return false;
    final trimmed = reference.trim();
    if (trimmed.isEmpty ||
        trimmed.startsWith('/') ||
        trimmed.startsWith('file://') ||
        trimmed.startsWith('content://') ||
        trimmed.contains('..') ||
        RegExp(r'^[A-Za-z]:[\\/]').hasMatch(trimmed)) {
      return false;
    }
    final normalized =
        trimmed.startsWith('cvs/') ? trimmed.substring('cvs/'.length) : trimmed;
    final prefix = '$userId/';
    return normalized.startsWith(prefix) && normalized.length > prefix.length;
  }

  Future<String> upload(PlatformFile file) async {
    final extension = file.extension?.toLowerCase();
    final contentType = switch (extension) {
      'pdf' => 'application/pdf',
      'docx' =>
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      _ => null,
    };
    if (contentType == null) {
      throw const FormatException('Choose a PDF or DOCX file.');
    }

    final size = file.lengthSync() ?? await file.length();
    if (size == null || size <= 0 || size > maxCvBytes) {
      throw const FormatException('CV files must be between 1 byte and 5 MB.');
    }

    final Uint8List bytes = await file.readAsBytes();
    if (bytes.isEmpty || bytes.length > maxCvBytes) {
      throw const FormatException('CV files must be between 1 byte and 5 MB.');
    }

    final response = await _apiClient.postBytes<Map<String, dynamic>>(
      'applications/cv',
      bytes: bytes,
      contentType: contentType,
      headers: {
        'X-File-Name': Uri.encodeComponent(file.name),
      },
      decode: (json) => Map<String, dynamic>.from(json as Map),
    );

    final cvReference = response.data['cvReference'];
    if (cvReference is! String || cvReference.trim().isEmpty) {
      throw const FormatException('Invalid CV upload response from server.');
    }
    return cvReference.trim();
  }
}
