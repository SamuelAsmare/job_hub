import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:job_hub/core/network/api_client.dart';
import 'package:job_hub/core/providers/api_client_provider.dart';
import 'package:job_hub/features/applications/presentation/screens/apply_job_screen.dart';
import 'package:job_hub/features/applications/presentation/widgets/resume_review_dialog.dart';
import 'package:job_hub/features/applications/domain/models/resume_review_result.dart';
import 'package:job_hub/features/jobs/domain/models/job.dart';

void main() {
  late Job testJob;

  setUp(() {
    testJob = Job(
      id: 'job-1',
      title: 'Flutter Developer',
      companyName: 'JobHub',
      location: 'Addis Ababa',
      description: 'Develop mobile applications.',
      requirements: const ['Flutter', 'Dart'],
      employmentType: 'Full-time',
      postedAt: DateTime(2026, 11, 26),
      employerId: 'employer-1',
    );
  });

  Widget createTestApp() {
    return ProviderScope(
      overrides: [
        apiClientProvider.overrideWith((ref) {
          final client = ApiClient(
            baseUrl: 'https://example.com/api',
            httpClient: MockClient(
              (_) async => http.Response('{}', 500),
            ),
          );
          ref.onDispose(client.close);
          return client;
        }),
      ],
      child: MaterialApp(
        home: ApplyJobScreen(
          job: testJob,
          applicantId: 'applicant-1',
        ),
      ),
    );
  }

  Future<void> pumpScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(createTestApp());
  }

  group('ApplyJobScreen', () {
    testWidgets('displays the selected job information', (tester) async {
      await pumpScreen(tester);

      expect(find.text('Flutter Developer'), findsOneWidget);
      expect(find.text('JobHub'), findsOneWidget);
      expect(find.text('Apply for Job'), findsOneWidget);
    });

    testWidgets('shows an error when cover letter is empty', (tester) async {
      await pumpScreen(tester);

      await tester.tap(find.text('Submit Application'));
      await tester.pump();

      expect(find.text('Please write a cover letter.'), findsOneWidget);
    });

    testWidgets('rejects a cover letter shorter than 30 characters',
        (tester) async {
      await pumpScreen(tester);

      await tester.enterText(
        find.byType(TextFormField),
        'I want this job.',
      );

      await tester.tap(find.text('Submit Application'));
      await tester.pump();

      expect(
        find.text(
          'Your cover letter must contain at least 30 characters.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('requires a CV before submitting', (tester) async {
      await pumpScreen(tester);

      await tester.enterText(
        find.byType(TextFormField),
        'I am interested in this position and believe my skills are suitable.',
      );

      await tester.tap(find.text('Submit Application'));
      await tester.pump();

      expect(find.text('Please select your CV.'), findsOneWidget);
    });

    testWidgets('opens AI review and requires consent and resume text',
        (tester) async {
      await pumpScreen(tester);
      await tester.ensureVisible(find.text('AI resume review'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('AI resume review'));
      await tester.pumpAndSettle();
      expect(find.text('I agree to send my resume text to Groq for review.'),
          findsOneWidget);
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Review resume'));
      await tester.pumpAndSettle();
      expect(find.text('Paste your resume text first.'), findsOneWidget);
    });

    testWidgets('shows tailored feedback after consent', (tester) async {
      String? submitted;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ResumeReviewDialog(onReview: (text) async {
            submitted = text;
            return const ResumeReviewResult(
              summary: 'Relevant experience',
              strengths: ['Flutter experience'],
              improvements: ['Add project outcomes'],
              tailoredTips: ['Highlight mobile work'],
            );
          }),
        ),
      ));
      expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull);
      await tester.enterText(find.byType(TextField), 'My resume');
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Review resume'));
      await tester.pumpAndSettle();
      expect(submitted, 'My resume');
      expect(find.text('Add project outcomes'), findsNothing);
      expect(find.text('• Add project outcomes'), findsOneWidget);
      expect(find.text('• Highlight mobile work'), findsOneWidget);
    });
  });
}
