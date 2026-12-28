import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/saved_job.dart';
import '../../domain/repositories/saved_job_repository.dart';

class SavedJobRepositoryImpl implements SavedJobRepository {
  SavedJobRepositoryImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  static const _collectionName = 'savedJobs';

  final FirebaseFirestore _firestore;

  @override
  Future<List<SavedJob>> getSavedJobs(String userId) async {
    if (userId.trim().isEmpty) return const [];

    final snapshot = await _firestore
        .collection(_collectionName)
        .where('userId', isEqualTo: userId)
        .orderBy('savedAt', descending: true)
        .get();

    return List<SavedJob>.unmodifiable(
      snapshot.docs
          .where((document) => document.data()['userId'] == userId)
          .map(_savedJobFromDocument),
    );
  }

  @override
  Future<void> saveJob(SavedJob savedJob) async {
    final userId = savedJob.userId;
    final jobId = savedJob.jobId;
    _validateDocumentPart(userId, 'userId');
    _validateDocumentPart(jobId, 'jobId');

    final documentId = '${userId}_$jobId';
    final collection = _firestore.collection(_collectionName);
    final document = collection.doc(documentId);
    final data = <String, Object>{
      'id': documentId,
      'userId': userId,
      'jobId': jobId,
      'savedAt': Timestamp.fromDate(savedJob.savedAt),
    };

    final existing = await collection
        .where('userId', isEqualTo: userId)
        .where('jobId', isEqualTo: jobId)
        .get();
    if (existing.docs.any((snapshot) => snapshot.id == documentId)) return;

    try {
      await document.set(data);
    } on FirebaseException catch (error) {
      if (error.code != 'permission-denied') rethrow;

      final duplicate = await collection
          .where('userId', isEqualTo: userId)
          .where('jobId', isEqualTo: jobId)
          .get();
      if (!duplicate.docs.any((snapshot) => snapshot.id == documentId)) {
        rethrow;
      }
    }
  }

  @override
  Future<void> removeSavedJob(String userId, String jobId) async {
    if (userId.trim().isEmpty || jobId.trim().isEmpty) return;
    _validateDocumentPart(userId, 'userId');
    _validateDocumentPart(jobId, 'jobId');

    final matchingJobs = await _firestore
        .collection(_collectionName)
        .where('userId', isEqualTo: userId)
        .where('jobId', isEqualTo: jobId)
        .get();
    for (final document in matchingJobs.docs) {
      await document.reference.delete();
    }
  }

  @override
  Future<bool> isJobSaved(String userId, String jobId) async {
    if (userId.trim().isEmpty || jobId.trim().isEmpty) return false;
    _validateDocumentPart(userId, 'userId');
    _validateDocumentPart(jobId, 'jobId');

    final matchingJobs = await _firestore
        .collection(_collectionName)
        .where('userId', isEqualTo: userId)
        .where('jobId', isEqualTo: jobId)
        .limit(1)
        .get();
    return matchingJobs.docs.isNotEmpty;
  }

  SavedJob _savedJobFromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    final savedAt = data['savedAt'];
    if (savedAt is! Timestamp) {
      throw StateError(
          'Saved job ${document.id} has an invalid savedAt value.');
    }

    return SavedJob(
      id: document.id,
      userId: data['userId'] as String,
      jobId: data['jobId'] as String,
      savedAt: savedAt.toDate(),
    );
  }

  void _validateDocumentPart(String value, String fieldName) {
    if (value.trim().isEmpty || value.contains('/')) {
      throw ArgumentError.value(value, fieldName, 'Must be a valid ID.');
    }
  }
}
