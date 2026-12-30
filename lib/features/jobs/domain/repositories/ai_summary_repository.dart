import '../models/ai_job_summary.dart';

abstract interface class AiSummaryRepository {
  Future<AiJobSummary> summarize({
    required String jobId,
    required String title,
    required String description,
    required List<String> requirements,
  });
}
