import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_hub/features/authentication/domain/models/user.dart';
import 'package:job_hub/features/authentication/presentation/providers/auth_provider.dart';
import 'package:job_hub/features/profile/domain/models/job_seeker_profile.dart';
import 'package:job_hub/features/profile/presentation/providers/profile_provider.dart';
import 'package:job_hub/features/profile/presentation/screens/job_seeker_profile_screen.dart';

void main() {
  const testSeeker = User(
    id: 'seeker_1',
    fullName: 'Test Seeker',
    email: 'seeker@example.com',
    role: UserRole.jobSeeker,
  );

  testWidgets('renders loading state while profile loads', (tester) async {
    final completer = Completer<JobSeekerProfile?>();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(testSeeker),
          profileProvider.overrideWith((ref) => completer.future),
        ],
        child: const MaterialApp(home: JobSeekerProfileScreen()),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('renders default empty profile when backend returns null',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(testSeeker),
          profileProvider.overrideWith((ref) async => null),
        ],
        child: const MaterialApp(home: JobSeekerProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Test Seeker'), findsOneWidget);
    expect(find.text('Edit Profile'), findsOneWidget);
  });

  testWidgets('renders error state with Retry action on profile load failure',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(testSeeker),
          profileProvider.overrideWithValue(
            AsyncValue.error(Exception('profile fetch failed'), StackTrace.current),
          ),
        ],
        child: const MaterialApp(home: JobSeekerProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Unable to load your profile.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('renders role and auth guards for unauthenticated or employer user',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(null),
        ],
        child: const MaterialApp(home: JobSeekerProfileScreen()),
      ),
    );
    expect(find.text('Please log in to view your profile.'), findsOneWidget);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(
            const User(
              id: 'emp_1',
              fullName: 'Acme HR',
              email: 'hr@acme.test',
              role: UserRole.employer,
            ),
          ),
        ],
        child: const MaterialApp(home: JobSeekerProfileScreen()),
      ),
    );
    expect(find.text('This profile is available to job seekers.'), findsOneWidget);
  });

  testWidgets('saving profile keeps dialog controllers valid through rebuild', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(
            const User(
              id: 'seeker_1',
              fullName: 'Test Seeker',
              email: 'seeker@example.com',
              role: UserRole.jobSeeker,
            ),
          ),
          profileProvider.overrideWith(
            (ref) async => const JobSeekerProfile(userId: 'seeker_1'),
          ),
          updateProfileProvider.overrideWith(
            (ref) => (profile) async {
              ref.invalidate(profileProvider);
            },
          ),
        ],
        child: const MaterialApp(home: JobSeekerProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Edit Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Profile updated successfully.'), findsOneWidget);
  });
}
