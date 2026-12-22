class ResumeReviewFinding {
  const ResumeReviewFinding({
    required this.title,
    required this.suggestion,
    required this.passed,
  });

  final String title;
  final String suggestion;
  final bool passed;
}

class OfflineResumeChecker {
  const OfflineResumeChecker();

  List<ResumeReviewFinding> review(String resumeText) {
    final normalized = resumeText.toLowerCase();
    final wordCount = resumeText
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .length;

    return [
      ResumeReviewFinding(
        title: 'Email address',
        suggestion:
            'Include a professional email address in your contact details.',
        passed: RegExp(
          r'\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}\b',
          caseSensitive: false,
        ).hasMatch(resumeText),
      ),
      ResumeReviewFinding(
        title: 'Professional summary',
        suggestion: 'Add a short profile or professional summary near the top.',
        passed: RegExp(r'\b(summary|profile|objective)\b').hasMatch(normalized),
      ),
      ResumeReviewFinding(
        title: 'Work experience',
        suggestion: 'Add a work experience or employment history section.',
        passed: RegExp(
          r'\b(experience|employment|work history)\b',
        ).hasMatch(normalized),
      ),
      ResumeReviewFinding(
        title: 'Education',
        suggestion:
            'Include an education section with relevant qualifications.',
        passed: RegExp(r'\b(education|degree|diploma)\b').hasMatch(normalized),
      ),
      ResumeReviewFinding(
        title: 'Skills',
        suggestion: 'List skills that are relevant to the roles you want.',
        passed: RegExp(r'\b(skills|technologies|technical expertise)\b')
            .hasMatch(normalized),
      ),
      ResumeReviewFinding(
        title: 'Measurable achievements',
        suggestion:
            'Where possible, describe results with numbers, percentages, or other measurable outcomes.',
        passed: RegExp(r'\b\d+(?:[.,]\d+)?\s*%?\b').hasMatch(resumeText),
      ),
      ResumeReviewFinding(
        title: 'Resume detail',
        suggestion:
            'Add more relevant detail; a resume with at least 150 words is easier to assess.',
        passed: wordCount >= 150,
      ),
    ];
  }
}
