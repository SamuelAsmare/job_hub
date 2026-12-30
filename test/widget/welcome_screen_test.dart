import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_hub/features/authentication/presentation/screens/welcome_screen.dart';

void main() {
  group('WelcomeScreen', () {
    testWidgets('renders headline, description, and action buttons', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: WelcomeScreen(
            onLogin: () {},
            onRegister: () {},
            onBrowseJobs: () {},
          ),
        ),
      );

      expect(find.text('Find Your Next Opportunity'), findsOneWidget);
      expect(find.text('Create Account'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('Browse jobs as guest'), findsOneWidget);
    });

    testWidgets('invokes callbacks when buttons are tapped', (tester) async {
      var loginTapped = 0;
      var registerTapped = 0;
      var browseTapped = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: WelcomeScreen(
            onLogin: () => loginTapped++,
            onRegister: () => registerTapped++,
            onBrowseJobs: () => browseTapped++,
          ),
        ),
      );

      await tester.ensureVisible(find.text('Create Account'));
      await tester.tap(find.text('Create Account'));
      await tester.ensureVisible(find.text('Sign In'));
      await tester.tap(find.text('Sign In'));
      await tester.ensureVisible(find.text('Browse jobs as guest'));
      await tester.tap(find.text('Browse jobs as guest'));
      await tester.pump();

      expect(registerTapped, 1);
      expect(loginTapped, 1);
      expect(browseTapped, 1);
    });
  });
}
