import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_hub/features/authentication/domain/models/user.dart';
import 'package:job_hub/features/authentication/presentation/providers/auth_provider.dart';
import 'package:job_hub/features/profile/domain/models/job_seeker_profile.dart';
import 'package:job_hub/features/profile/presentation/providers/profile_provider.dart';
import 'package:job_hub/features/profile/presentation/screens/my_cv_screen.dart';

void main() {
  const seeker = User(
    id: 'seeker_1',
    fullName: 'Abebe Kebede',
    email: 'abebe@example.com',
    role: UserRole.jobSeeker,
  );

  testWidgets('MyCvScreen shows Upload CV when no CV is saved', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(seeker),
          profileProvider.overrideWith(
            (ref) async => const JobSeekerProfile(
              userId: 'seeker_1',
              bio: 'Flutter engineer',
            ),
          ),
        ],
        child: const MaterialApp(home: MyCvScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No CV file attached'), findsOneWidget);
    expect(find.text('Upload CV'), findsOneWidget);
  });

  testWidgets('MyCvScreen shows filename and Replace CV when CV is saved',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(seeker),
          profileProvider.overrideWith(
            (ref) async => const JobSeekerProfile(
              userId: 'seeker_1',
              bio: 'Flutter engineer',
              cvUrl: 'cvs/seeker_1/abebe_cv.pdf',
            ),
          ),
        ],
        child: const MaterialApp(home: MyCvScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('abebe_cv.pdf'), findsOneWidget);
    expect(find.text('Replace CV'), findsOneWidget);
    expect(find.text('Automatically attached when applying'), findsOneWidget);
  });

  testWidgets('MyCvScreen shows unavailable message for legacy local path',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(seeker),
          profileProvider.overrideWith(
            (ref) async => const JobSeekerProfile(
              userId: 'seeker_1',
              bio: 'Flutter engineer',
              cvUrl: '/data/data/com.smny.job_hub/cache/file_picker/old.pdf',
            ),
          ),
        ],
        child: const MaterialApp(home: MyCvScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('CV unavailable, please upload again'), findsOneWidget);
    expect(find.text('Upload CV'), findsOneWidget);
  });
}
