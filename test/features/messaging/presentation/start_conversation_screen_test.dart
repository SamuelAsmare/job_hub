import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:job_hub/core/router/route_names.dart';
import 'package:job_hub/features/applications/domain/models/application.dart';
import 'package:job_hub/features/applications/presentation/providers/application_provider.dart';
import 'package:job_hub/features/applications/presentation/screens/my_applications_screen.dart';

void main() {
  testWidgets(
      'messaging opens from an application only after employer permission',
      (tester) async {
    final application = Application(
      id: 'job_seeker',
      jobId: 'job',
      jobTitle: 'Developer',
      companyName: 'Acme',
      applicantId: 'seeker',
      employerId: 'employer',
      cvReference: 'cv.pdf',
      cvFileName: 'cv.pdf',
      coverLetter: 'Hello',
      appliedAt: DateTime(2026),
      status: ApplicationStatus.pending,
    );
    final router = GoRouter(
      initialLocation: RouteNames.myApplications,
      routes: [
        GoRoute(
            path: RouteNames.myApplications,
            builder: (_, __) =>
                const MyApplicationsScreen(applicantId: 'seeker')),
        GoRoute(
            path: RouteNames.chat,
            builder: (_, state) => Scaffold(
                body: Text('Chat ${state.pathParameters['conversationId']}'))),
      ],
    );
    addTearDown(router.dispose);
    var enabled = false;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        applicationsByApplicantProvider('seeker').overrideWith((ref) async {
          return [application.copyWith(messagingEnabled: enabled)];
        }),
      ],
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Message employer'), findsNothing);
    expect(find.text('Messaging opens when the employer enables it.'),
        findsOneWidget);
    final container = ProviderScope.containerOf(
        tester.element(find.byType(MyApplicationsScreen)));
    enabled = true;
    container.invalidate(applicationsByApplicantProvider('seeker'));
    await tester.pumpAndSettle();
    expect(find.text('Message employer'), findsOneWidget);
    await tester.ensureVisible(find.text('Message employer'));
    await tester.tap(find.text('Message employer'));
    await tester.pumpAndSettle();
    expect(find.text('Chat job_seeker'), findsOneWidget);
  });
}
