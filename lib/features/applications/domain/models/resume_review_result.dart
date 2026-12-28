class ResumeReviewResult {
  const ResumeReviewResult({
    required this.summary,
    required this.strengths,
    required this.improvements,
    required this.tailoredTips,
  });

  final String summary;
  final List<String> strengths;
  final List<String> improvements;
  final List<String> tailoredTips;

  factory ResumeReviewResult.fromJson(Map<String, dynamic> json) {
    String requiredString(String key) {
      final value = json[key];
      if (value is! String || value.trim().isEmpty) {
        throw FormatException('Resume review response is missing $key.');
      }
      return value.trim();
    }

    List<String> requiredStringList(String key) {
      final value = json[key];
      if (value is! List || value.any((item) => item is! String)) {
        throw FormatException('Resume review response has invalid $key.');
      }
      return value.cast<String>().map((item) => item.trim()).toList();
    }

    return ResumeReviewResult(
      summary: requiredString('summary'),
      strengths: requiredStringList('strengths'),
      improvements: requiredStringList('improvements'),
      tailoredTips: requiredStringList('tailoredTips'),
    );
  }
}
