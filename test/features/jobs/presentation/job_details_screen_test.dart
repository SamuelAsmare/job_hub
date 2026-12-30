import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_hub/core/providers/app_providers.dart' as core_providers;
import 'package:job_hub/features/jobs/domain/models/job.dart';
import 'package:job_hub/features/jobs/presentation/providers/job_provider.dart';
import 'package:job_hub/features/jobs/presentation/screens/job_details_screen.dart';
import 'package:job_hub/features/saved_jobs/domain/models/saved_job.dart';
import 'package:job_hub/features/saved_jobs/presentation/providers/saved_job_provider.dart';

class _EmptySavedJobsNotifier extends SavedJobsNotifier {
  @override
  Future<List<SavedJob>> build() async => const [];
}

void main() {
  final sampleJob = Job(
    id: 'job_1',
    title: 'Senior Flutter Developer',
    companyName: 'Addis Tech',
    location: 'Addis Ababa',
    description: 'Build cross-platform mobile apps.',
    requirements: const ['Dart', 'Riverpod'],
    employmentType: 'Full-time',
    postedAt: DateTime(2026, 12, 20),
    employerId: 'emp_1',
  );

  group('JobDetailsScreen', () {
    testWidgets('renders loading state while job loads', (tester) async {
      final completer = Completer<Job?>();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            core_providers.currentUserIdProvider.overrideWithValue('user_1'),
            savedJobsProvider.overrideWith(_EmptySavedJobsNotifier.new),
            jobByIdProvider('job_1').overrideWith((_) => completer.future),
          ],
          child: const MaterialApp(home: JobDetailsScreen(jobId: 'job_1')),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('renders job details when data is available', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            core_providers.currentUserIdProvider.overrideWithValue('user_1'),
            savedJobsProvider.overrideWith(_EmptySavedJobsNotifier.new),
            jobByIdProvider('job_1').overrideWith((_) async => sampleJob),
          ],
          child: const MaterialApp(home: JobDetailsScreen(jobId: 'job_1')),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Senior Flutter Developer'), findsOneWidget);
      expect(find.text('Addis Tech'), findsOneWidget);
      expect(find.text('Apply Now'), findsOneWidget);
    });

    testWidgets('renders empty state when job is not found', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            core_providers.currentUserIdProvider.overrideWithValue('user_1'),
            savedJobsProvider.overrideWith(_EmptySavedJobsNotifier.new),
            jobByIdProvider('job_1').overrideWith((_) async => null),
          ],
          child: const MaterialApp(home: JobDetailsScreen(jobId: 'job_1')),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Job not found.'), findsOneWidget);
    });

    testWidgets('renders error state and shows retry action', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            core_providers.currentUserIdProvider.overrideWithValue('user_1'),
            savedJobsProvider.overrideWith(_EmptySavedJobsNotifier.new),
            jobByIdProvider('job_1').overrideWithValue(
              AsyncValue.error(Exception('failed to load job'), StackTrace.current),
            ),
          ],
          child: const MaterialApp(home: JobDetailsScreen(jobId: 'job_1')),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Try again'), findsOneWidget);
    });
  });
}
