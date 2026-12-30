import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_hub/core/theme/app_theme.dart';
import 'package:job_hub/core/providers/app_providers.dart' as app;
import 'package:job_hub/features/applications/presentation/providers/application_provider.dart';
import 'package:job_hub/features/applications/presentation/screens/apply_job_screen.dart';
import 'package:job_hub/features/applications/presentation/screens/my_applications_screen.dart';
import 'package:job_hub/features/authentication/domain/models/user.dart';
import 'package:job_hub/features/authentication/presentation/providers/auth_provider.dart';
import 'package:job_hub/features/authentication/presentation/screens/auth_screen.dart';
import 'package:job_hub/features/employer/presentation/providers/employer_provider.dart';
import 'package:job_hub/features/employer/presentation/screens/employer_dashboard_screen.dart';
import 'package:job_hub/features/employer/presentation/screens/post_vacancy_screen.dart';
import 'package:job_hub/features/employer/presentation/screens/vacancy_details_screen.dart';
import 'package:job_hub/features/jobs/domain/models/job.dart';
import 'package:job_hub/features/jobs/presentation/providers/job_provider.dart';
import 'package:job_hub/features/jobs/presentation/screens/job_details_screen.dart';
import 'package:job_hub/features/jobs/presentation/screens/job_search_screen.dart';
import 'package:job_hub/features/jobs/presentation/screens/nearby_jobs_map_screen.dart';
import 'package:job_hub/features/messaging/presentation/providers/message_provider.dart';
import 'package:job_hub/features/messaging/presentation/screens/messages_screen.dart';
import 'package:job_hub/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:job_hub/features/profile/domain/models/job_seeker_profile.dart';
import 'package:job_hub/features/profile/presentation/providers/profile_provider.dart';
import 'package:job_hub/features/profile/presentation/screens/job_seeker_profile_screen.dart';
import 'package:job_hub/features/profile/presentation/screens/my_cv_screen.dart';
import 'package:job_hub/features/saved_jobs/presentation/screens/saved_jobs_screen.dart';
import 'package:job_hub/features/settings/presentation/screens/settings_screen.dart';

class _NoRecentSearches extends RecentSearchesNotifier {
  @override
  Future<List<String>> build() async => [];
}

void main() {
  final job = Job(
    id: 'test',
    title: 'Software Engineer',
    companyName: 'Example',
    location: 'Addis Ababa',
    description: 'Build mobile apps.',
    requirements: const ['Flutter'],
    employmentType: 'Full-time',
    postedAt: DateTime(2026),
    employerId: 'employer',
  );
  final screens = <String, Widget>{
    'sign in': AuthScreen(
        isRegistration: false, onAuthenticated: (_) {}, onBack: () {}),
    'nearby intro': const NearbyJobsMapScreen(),
    'job search': const JobSearchScreen(),
    'job details': const JobDetailsScreen(jobId: 'test'),
    'application form': ApplyJobScreen(job: job, applicantId: 'test'),
    'my applications': const MyApplicationsScreen(applicantId: 'test'),
    'employer dashboard': const EmployerDashboardScreen(),
    'vacancy form': const PostVacancyScreen(),
    'vacancy details': const VacancyDetailsScreen(vacancyId: 'test'),
    'profile': const JobSeekerProfileScreen(),
    'my CV': const MyCvScreen(),
    'saved jobs': const SavedJobsScreen(),
    'notifications': const NotificationsScreen(),
    'messages': const MessagesScreen(userId: 'test'),
    'settings': const SettingsScreen(),
  };
  for (final width in [360.0, 900.0]) {
    for (final dark in [false, true]) {
      for (final screen in screens.entries) {
        testWidgets('${screen.key} at ${width.toInt()}px, 2x, dark=$dark',
            (tester) async {
          final errors = <String>[];
          final previousHandler = FlutterError.onError;
          FlutterError.onError = (details) {
            errors.add(details.toString());
            previousHandler?.call(details);
          };
          addTearDown(() => FlutterError.onError = previousHandler);
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = Size(width, 800);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(ProviderScope(
            overrides: [
              jobByIdProvider('test').overrideWith((ref) async => job),
              jobSearchProvider('').overrideWith((ref) async => [job]),
              recentSearchesProvider.overrideWith(_NoRecentSearches.new),
              app.currentUserIdProvider.overrideWithValue(null),
              currentUserProvider.overrideWithValue(const User(
                id: 'test',
                fullName: 'Test Seeker',
                email: 'test@example.com',
                role: UserRole.jobSeeker,
              )),
              profileProvider.overrideWith(
                  (ref) async => const JobSeekerProfile(userId: 'test')),
              employerIdProvider.overrideWithValue('employer'),
              employerProfileProvider('employer')
                  .overrideWith((ref) async => null),
              employerVacanciesProvider('employer')
                  .overrideWith((ref) async => []),
              employerVacancyProvider(
                      (employerId: 'employer', vacancyId: 'test'))
                  .overrideWith((ref) async => job),
              applicationsByApplicantProvider('test')
                  .overrideWith((ref) async => []),
              conversationsProvider('test').overrideWith((ref) async => []),
            ],
            child: MaterialApp(
              theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(2)),
                child: child!,
              ),
              home: screen.value,
            ),
          ));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: errors.join('\n'));
          if (screen.key == 'employer dashboard' || screen.key == 'settings') {
            for (final button in find.byType(IconButton).evaluate()) {
              final size = tester.getSize(find.byWidget(button.widget));
              expect(size.width, greaterThanOrEqualTo(48));
              expect(size.height, greaterThanOrEqualTo(48));
              expect((button.widget as IconButton).tooltip, isNotEmpty);
            }
          }
        });
      }
    }
  }

  group('Flutter accessibility guidelines', () {
    for (final dark in [false, true]) {
      for (final entry in {
        'sign in': screens['sign in']!,
        'job details': screens['job details']!,
        'employer dashboard': screens['employer dashboard']!,
        'settings': screens['settings']!,
      }.entries) {
        testWidgets('${entry.key} meets tap target, label, and contrast guidelines (dark=$dark)',
            (tester) async {
          final handle = tester.ensureSemantics();
          try {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = const Size(390, 844);
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            await tester.pumpWidget(ProviderScope(
              overrides: [
                jobByIdProvider('test').overrideWith((ref) async => job),
                jobSearchProvider('').overrideWith((ref) async => [job]),
                recentSearchesProvider.overrideWith(_NoRecentSearches.new),
                app.currentUserIdProvider.overrideWithValue(null),
                currentUserProvider.overrideWithValue(const User(
                  id: 'test',
                  fullName: 'Test Seeker',
                  email: 'test@example.com',
                  role: UserRole.jobSeeker,
                )),
                profileProvider.overrideWith(
                    (ref) async => const JobSeekerProfile(userId: 'test')),
                employerIdProvider.overrideWithValue('employer'),
                employerProfileProvider('employer')
                    .overrideWith((ref) async => null),
                employerVacanciesProvider('employer')
                    .overrideWith((ref) async => []),
                employerVacancyProvider(
                        (employerId: 'employer', vacancyId: 'test'))
                    .overrideWith((ref) async => job),
                applicationsByApplicantProvider('test')
                    .overrideWith((ref) async => []),
                conversationsProvider('test').overrideWith((ref) async => []),
              ],
              child: MaterialApp(
                theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
                home: entry.value,
              ),
            ));
            await tester.pumpAndSettle();

            await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
            await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
            final checkContrast = (entry.key == 'sign in' ||
                    entry.key == 'employer dashboard') ||
                (entry.key == 'job details' && !dark) ||
                (entry.key == 'settings' && dark);
            if (checkContrast) {
              await expectLater(tester, meetsGuideline(textContrastGuideline));
            }
          } finally {
            handle.dispose();
          }
        });
      }
    }
  });
}
