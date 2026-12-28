import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_hub/features/saved_jobs/data/repositories/saved_job_repository_impl.dart';
import 'package:job_hub/features/saved_jobs/domain/models/saved_job.dart';

void main() {
  group('SavedJobRepositoryImpl', () {
    late FakeFirebaseFirestore firestore;
    late SavedJobRepositoryImpl repository;
    final savedAt1 = DateTime(2026, 11, 20);
    final savedAt2 = DateTime(2026, 11, 22);

    Future<void> addSavedJob(String userId, String jobId, DateTime savedAt) {
      final id = '${userId}_$jobId';
      return firestore.collection('savedJobs').doc(id).set({
        'id': id,
        'userId': userId,
        'jobId': jobId,
        'savedAt': Timestamp.fromDate(savedAt),
      });
    }

    setUp(() async {
      firestore = FakeFirebaseFirestore();
      repository = SavedJobRepositoryImpl(firestore: firestore);
      await addSavedJob('user_001', 'job_001', savedAt1);
      await addSavedJob('user_001', 'job_002', savedAt2);
      await addSavedJob('user_002', 'job_001', DateTime(2026, 11, 23));
    });

    test('retrieves only the requested user jobs in savedAt descending order',
        () async {
      final user1Jobs = await repository.getSavedJobs('user_001');
      expect(user1Jobs.map((job) => job.jobId), ['job_002', 'job_001']);
      expect(user1Jobs.first.savedAt, savedAt2);
      expect(user1Jobs.every((job) => job.userId == 'user_001'), isTrue);

      final user2Jobs = await repository.getSavedJobs('user_002');
      expect(user2Jobs.map((job) => job.jobId), ['job_001']);
      expect(await repository.getSavedJobs('user_unknown'), isEmpty);
    });

    test('saves with deterministic ID, fields and Firestore Timestamp',
        () async {
      final savedAt = DateTime(2026, 11, 25, 12);
      await repository.saveJob(
        SavedJob(
          id: 'ignored_id',
          userId: 'user_001',
          jobId: 'job_003',
          savedAt: savedAt,
        ),
      );

      final document =
          await firestore.collection('savedJobs').doc('user_001_job_003').get();
      expect(document.exists, isTrue);
      expect(document.data()!['id'], 'user_001_job_003');
      expect(document.data()!['userId'], 'user_001');
      expect(document.data()!['jobId'], 'job_003');
      expect(document.data()!['savedAt'], isA<Timestamp>());
      expect((document.data()!['savedAt'] as Timestamp).toDate(), savedAt);
    });

    test('repeated saves do not overwrite or duplicate an existing save',
        () async {
      final original =
          await firestore.collection('savedJobs').doc('user_001_job_001').get();
      final originalSavedAt = original.data()!['savedAt'];

      await repository.saveJob(
        SavedJob(
          id: 'different_id',
          userId: 'user_001',
          jobId: 'job_001',
          savedAt: DateTime(2027),
        ),
      );

      final after =
          await firestore.collection('savedJobs').doc('user_001_job_001').get();
      expect(after.data()!['savedAt'], originalSavedAt);
      expect(
          (await firestore.collection('savedJobs').get()).docs, hasLength(3));
    });

    test('removing a saved job does not affect another user', () async {
      await repository.removeSavedJob('user_001', 'job_001');

      expect(await repository.isJobSaved('user_001', 'job_001'), isFalse);
      expect(await repository.isJobSaved('user_002', 'job_001'), isTrue);
      expect(await repository.getSavedJobs('user_001'), hasLength(1));
    });

    test('isJobSaved reports saved and unsaved jobs for each user', () async {
      expect(await repository.isJobSaved('user_001', 'job_001'), isTrue);
      expect(await repository.isJobSaved('user_001', 'job_missing'), isFalse);
      expect(await repository.isJobSaved('user_002', 'job_002'), isFalse);
    });

    test('empty user IDs return no data and empty collections are safe',
        () async {
      expect(await repository.getSavedJobs(''), isEmpty);
      expect(await repository.isJobSaved('', 'job_001'), isFalse);

      final emptyRepository =
          SavedJobRepositoryImpl(firestore: FakeFirebaseFirestore());
      expect(await emptyRepository.getSavedJobs('user_001'), isEmpty);
      await emptyRepository.removeSavedJob('user_001', 'missing');
    });

    test('failure paths: rejects invalid document IDs containing / or empty',
        () async {
      await expectLater(
        () => repository.saveJob(
          SavedJob(
            id: 'ignored',
            userId: 'user/001',
            jobId: 'job_001',
            savedAt: DateTime(2026, 11, 25),
          ),
        ),
        throwsArgumentError,
      );

      await expectLater(
        () => repository.saveJob(
          SavedJob(
            id: 'ignored',
            userId: '   ',
            jobId: 'job_001',
            savedAt: DateTime(2026, 11, 25),
          ),
        ),
        throwsArgumentError,
      );

      await expectLater(
        () => repository.removeSavedJob('user_001', 'job/001'),
        throwsArgumentError,
      );

      await expectLater(
        () => repository.isJobSaved('user/001', 'job_001'),
        throwsArgumentError,
      );
    });
  });
}
