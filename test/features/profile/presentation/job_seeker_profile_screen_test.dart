import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_hub/features/authentication/domain/models/user.dart';
import 'package:job_hub/features/authentication/presentation/providers/auth_provider.dart';
import 'package:job_hub/features/profile/domain/models/job_seeker_profile.dart';
import 'package:job_hub/features/profile/presentation/providers/profile_provider.dart';
import 'package:job_hub/features/profile/presentation/screens/job_seeker_profile_screen.dart';

void main() {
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
