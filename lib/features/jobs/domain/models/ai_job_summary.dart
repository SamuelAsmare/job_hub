class AiJobSummary {
  const AiJobSummary({
    required this.overview,
    required this.keyRequirements,
    required this.skills,
    required this.usedFallback,
  });

  final String overview;
  final List<String> keyRequirements;
  final List<String> skills;
  final bool usedFallback;

  factory AiJobSummary.fromJson(Map<String, dynamic> json) {
    return AiJobSummary(
      overview: json['overview'] as String,
      keyRequirements: (json['keyRequirements'] as List<dynamic>).cast<String>(),
      skills: (json['skills'] as List<dynamic>).cast<String>(),
      usedFallback: json['fallback'] == true,
    );
  }
}
