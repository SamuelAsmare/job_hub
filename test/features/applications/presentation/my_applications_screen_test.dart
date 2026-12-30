import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_hub/core/errors/api_exception.dart';
import 'package:job_hub/features/applications/domain/models/application.dart';
import 'package:job_hub/features/applications/presentation/providers/application_provider.dart';
import 'package:job_hub/features/applications/presentation/screens/my_applications_screen.dart';

void main() {
  testWidgets('renders loading state while applications load', (tester) async {
    final completer = Completer<List<Application>>();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          applicationsByApplicantProvider('seeker_1')
              .overrideWith((ref) => completer.future),
        ],
        child: const MaterialApp(
          home: MyApplicationsScreen(applicantId: 'seeker_1'),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('renders empty state when user has no applications',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          applicationsByApplicantProvider('seeker_1')
              .overrideWith((ref) async => const []),
        ],
        child: const MaterialApp(
          home: MyApplicationsScreen(applicantId: 'seeker_1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No applications yet'), findsOneWidget);
    expect(
      find.text('Your submitted job applications will appear here.'),
      findsOneWidget,
    );
  });

  testWidgets('renders error state with offline guidance and retry action',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          applicationsByApplicantProvider('seeker_1').overrideWithValue(
            AsyncValue.error(
              const ApiException(
                type: ApiErrorType.network,
                message: 'Offline',
              ),
              StackTrace.current,
            ),
          ),
        ],
        child: const MaterialApp(
          home: MyApplicationsScreen(applicantId: 'seeker_1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Unable to connect. Check your connection and try again.'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets(
      'shows CV unavailable and Re-upload CV for legacy local-path application',
      (tester) async {
    final legacyApplication = Application(
      id: 'job_1_seeker_1',
      jobId: 'job_1',
      jobTitle: 'Flutter Developer',
      companyName: 'Acme',
      applicantId: 'seeker_1',
      cvReference: '/data/data/com.smny.job_hub/cache/file_picker/old_cv.pdf',
      cvFileName: 'old_cv.pdf',
      coverLetter: 'Cover letter text',
      appliedAt: DateTime(2026, 12, 20),
      status: ApplicationStatus.pending,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          applicationsByApplicantProvider('seeker_1').overrideWith(
            (ref) async => [legacyApplication],
          ),
        ],
        child: const MaterialApp(
          home: MyApplicationsScreen(applicantId: 'seeker_1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('CV unavailable, please upload again'), findsOneWidget);
    expect(find.text('Re-upload CV'), findsOneWidget);
  });
}
