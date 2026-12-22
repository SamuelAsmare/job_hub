import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:job_hub/core/router/route_names.dart';
import 'package:job_hub/features/employer/domain/models/employer_profile.dart';
import 'package:job_hub/features/employer/presentation/providers/employer_provider.dart';
import 'package:job_hub/features/employer/presentation/screens/vacancy_details_screen.dart';
import 'package:job_hub/features/jobs/domain/models/job.dart';

void main() {
  testWidgets('back from a directly opened vacancy returns to employer home', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: RouteNames.vacancyDetailsPath('job_1'),
      routes: [
        GoRoute(
          path: RouteNames.employerDashboard,
          builder: (context, state) => const Scaffold(
            body: Text('Employer Home'),
          ),
        ),
        GoRoute(
          path: RouteNames.vacancyDetails,
          builder: (context, state) => VacancyDetailsScreen(
            vacancyId: state.pathParameters['vacancyId']!,
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          employerIdProvider.overrideWithValue('emp_1'),
          employerProfileProvider('emp_1').overrideWith(
            (ref) async => const EmployerProfile(
              employerId: 'emp_1',
              companyName: 'Test Company',
              industry: 'Technology',
              description: 'Test profile',
            ),
          ),
          employerVacancyProvider((
            employerId: 'emp_1',
            vacancyId: 'job_1',
          )).overrideWith(
            (ref) async => Job(
              id: 'job_1',
              title: 'Flutter Developer',
              companyName: 'Test Company',
              location: 'Remote',
              description: 'Build Flutter apps',
              requirements: const [],
              employmentType: 'Full-time',
              postedAt: DateTime.utc(2026, 12, 22),
              employerId: 'emp_1',
            ),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Flutter Developer'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Employer Home'), findsOneWidget);

    router.go(RouteNames.vacancyDetailsPath('job_1'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.text('Employer Home'), findsOneWidget);
  });
}
