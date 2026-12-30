import 'dart:async';

import 'package:flutter/material.dart' hide Notification;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_hub/core/providers/app_providers.dart';
import 'package:job_hub/features/jobs/domain/models/job.dart';
import 'package:job_hub/features/jobs/presentation/providers/job_provider.dart';
import 'package:job_hub/features/jobs/presentation/screens/job_seeker_home_screen.dart';
import 'package:job_hub/features/notifications/domain/models/notification.dart';
import 'package:job_hub/features/notifications/presentation/providers/notification_provider.dart';

void main() {
  final sampleJob = Job(
    id: 'job_1',
    title: 'Mobile Engineer',
    companyName: 'Shega Labs',
    location: 'Addis Ababa',
    description: 'Build Flutter products.',
    requirements: const ['Flutter'],
    employmentType: 'Full-time',
    postedAt: DateTime(2026, 12, 20),
    employerId: 'emp_1',
  );

  group('JobSeekerHomeScreen', () {
    testWidgets('renders loading state while jobs load', (tester) async {
      final completer = Completer<List<Job>>();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserIdProvider.overrideWithValue('user_1'),
            liveNotificationsProvider.overrideWith((_) => Stream.value(const <Notification>[])),
            jobsProvider.overrideWith((_) => completer.future),
          ],
          child: const MaterialApp(home: JobSeekerHomeScreen()),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('renders featured jobs when data is available', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserIdProvider.overrideWithValue('user_1'),
            liveNotificationsProvider.overrideWith((_) => Stream.value(const <Notification>[])),
            jobsProvider.overrideWith((_) async => [sampleJob]),
          ],
          child: const MaterialApp(home: JobSeekerHomeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mobile Engineer'), findsOneWidget);
      expect(find.text('Shega Labs'), findsOneWidget);
    });

    testWidgets('renders empty state when no jobs are returned', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserIdProvider.overrideWithValue('user_1'),
            liveNotificationsProvider.overrideWith((_) => Stream.value(const <Notification>[])),
            jobsProvider.overrideWith((_) async => const []),
          ],
          child: const MaterialApp(home: JobSeekerHomeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No jobs available yet.'), findsOneWidget);
    });

    testWidgets('renders error state and shows retry action', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserIdProvider.overrideWithValue('user_1'),
            liveNotificationsProvider.overrideWith((_) => Stream.value(const <Notification>[])),
            jobsProvider.overrideWithValue(
              AsyncValue.error(Exception('jobs unavailable'), StackTrace.current),
            ),
          ],
          child: const MaterialApp(home: JobSeekerHomeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Try again'), findsOneWidget);
    });
  });
}
