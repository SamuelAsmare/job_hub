import 'package:flutter_test/flutter_test.dart';
import 'package:job_hub/features/applications/domain/services/offline_resume_checker.dart';

void main() {
  const checker = OfflineResumeChecker();

  test('finds common resume sections and contact details', () {
    const resumeText = '''
      Alex Example alex@example.com
      Professional Summary: Experienced developer.
      Work Experience: Delivered projects and improved performance by 25%.
      Education: Bachelor degree in Computer Science.
      Skills: Flutter, Dart, testing, communication.
    ''';

    final findings = checker.review(resumeText);

    expect(
      findings
          .where((finding) => finding.passed)
          .map((finding) => finding.title),
      containsAll([
        'Email address',
        'Professional summary',
        'Work experience',
        'Education',
        'Skills',
        'Measurable achievements',
      ]),
    );
  });

  test('suggests missing resume details', () {
    final findings = checker.review('I am looking for a new opportunity.');

    expect(findings, hasLength(7));
    expect(findings.every((finding) => !finding.passed), isTrue);
  });
}
