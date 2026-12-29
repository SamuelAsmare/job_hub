import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:job_hub/core/router/route_names.dart';
import 'package:job_hub/features/employer/domain/models/employer_profile.dart';
import 'package:job_hub/features/employer/domain/repositories/employer_repository.dart';
import 'package:job_hub/features/employer/presentation/providers/employer_provider.dart';
import 'package:job_hub/features/employer/presentation/screens/post_vacancy_screen.dart';
import 'package:job_hub/features/jobs/domain/models/job.dart';
import 'package:job_hub/features/jobs/presentation/providers/job_provider.dart';

class _RecordingEmployerRepository implements EmployerRepository {
  Job? createdVacancy;

  @override
  Future<EmployerProfile?> getEmployerProfile(String employerId) async => null;

  @override
  Future<void> saveEmployerProfile(EmployerProfile profile) async {}

  @override
  Future<List<Job>> getVacancies(String employerId) async => const [];

  @override
  Future<Job?> getVacancyById({
    required String employerId,
    required String vacancyId,
  }) async =>
      null;

  @override
  Future<Job> createVacancy(Job vacancy) async {
    createdVacancy = vacancy;
    return vacancy.copyWith(id: 'created');
  }

  @override
  Future<void> updateVacancy(Job vacancy, {String? status}) async {}

  @override
  Future<void> deleteVacancy({
    required String employerId,
    required String vacancyId,
  }) async {}
}

void main() {
  testWidgets('requires a map pin before publishing a vacancy', (tester) async {
    final repository = _RecordingEmployerRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          employerIdProvider.overrideWithValue('emp_1'),
          employerRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(home: PostVacancyScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
        find.byType(TextFormField).at(0), 'Flutter Developer');
    await tester.enterText(find.byType(TextFormField).at(1), 'Test Company');
    await tester.enterText(find.byType(TextFormField).at(2), '6 Kilo');
    await tester.scrollUntilVisible(
      find.text('Job Description'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Job Description'),
      'Build apps',
    );
    await tester.scrollUntilVisible(
      find.text('Requirements (one per line)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Requirements (one per line)'),
      'Flutter',
    );
    await tester.scrollUntilVisible(
      find.text('Publish Vacancy'), 250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Publish Vacancy'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Choose the vacancy location on the map before publishing.',
      ),
      findsOneWidget,
    );
    expect(repository.createdVacancy, isNull);
  });

  testWidgets('publishes the selected map coordinates with the vacancy', (
    tester,
  ) async {
    final repository = _RecordingEmployerRepository();
    final router = GoRouter(
      initialLocation: RouteNames.postVacancy,
      routes: [
        GoRoute(
          path: RouteNames.postVacancy,
          builder: (context, state) => const PostVacancyScreen(),
        ),
        GoRoute(
          path: RouteNames.vacancyDetails,
          builder: (context, state) => const Scaffold(
            body: Text('Vacancy saved'),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          employerIdProvider.overrideWithValue('emp_1'),
          employerRepositoryProvider.overrideWithValue(repository),
          currentLocationProvider.overrideWith(
            (ref) async => Position(
              longitude: 38.787,
              latitude: 8.995,
              timestamp: DateTime(2026),
              accuracy: 0,
              altitude: 0,
              altitudeAccuracy: 0,
              heading: 0,
              headingAccuracy: 0,
              speed: 0,
              speedAccuracy: 0,
            ),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Set map location'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use device location'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use this location'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Flutter Developer',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Test Company');
    await tester.enterText(find.byType(TextFormField).at(2), '6 Kilo');
    await tester.scrollUntilVisible(
      find.text('Job Description'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Job Description'),
      'Build apps',
    );
    await tester.scrollUntilVisible(
      find.text('Requirements (one per line)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Requirements (one per line)'),
      'Flutter',
    );
    await tester.scrollUntilVisible(
      find.text('Skills (comma separated)'),
      -250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Skills (comma separated)'),
      'Flutter, Dart',
    );
    await tester
        .ensureVisible(find.text('Set application deadline (required)'));
    await tester.tap(find.text('Set application deadline (required)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Publish Vacancy'), 250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Publish Vacancy'));
    await tester.pumpAndSettle();

    expect(find.text('Vacancy saved'), findsOneWidget);
    expect(repository.createdVacancy?.latitude, 8.995);
    expect(repository.createdVacancy?.longitude, 38.787);
    expect(repository.createdVacancy?.deadline, isNotNull);
  });
}
