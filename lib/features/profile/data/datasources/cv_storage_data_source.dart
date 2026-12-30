import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';

class CvStorageDataSource {
  CvStorageDataSource({
    FirebaseStorage? storage,
    FirebaseAuth? auth,
  })  : _storage = storage ?? FirebaseStorage.instance,
        _auth = auth ?? FirebaseAuth.instance;

  static const maxCvBytes = 10 * 1024 * 1024;

  final FirebaseStorage _storage;
  final FirebaseAuth _auth;

  Future<String> upload(PlatformFile file) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      throw StateError('Sign in before uploading a CV.');
    }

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
      throw const FormatException('CV files must be between 1 byte and 10 MB.');
    }

    final bytes = await file.readAsBytes();
    if (bytes.isEmpty || bytes.length > maxCvBytes) {
      throw const FormatException('CV files must be between 1 byte and 10 MB.');
    }

    final safeName = file.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final storageRef = _storage.ref().child(
          'cvs/$userId/${DateTime.now().microsecondsSinceEpoch}_$safeName',
        );
    await storageRef.putData(
      bytes,
      SettableMetadata(contentType: contentType),
    );
    return storageRef.fullPath;
  }
}
