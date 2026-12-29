import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/ai_job_summary.dart';
import '../../domain/models/job.dart';
import '../providers/ai_summary_provider.dart';

class AiSummaryCard extends ConsumerStatefulWidget {
  const AiSummaryCard({required this.job, super.key});

  final Job job;

  @override
  ConsumerState<AiSummaryCard> createState() => _AiSummaryCardState();
}

class _AiSummaryCardState extends ConsumerState<AiSummaryCard> {
  AiJobSummary? _summary;
  String? _error;
  bool _loading = false;
  bool _consented = false;

  Future<void> _requestSummary() async {
    if (!_consented) {
      final accepted = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Use AI to summarize this job?'),
          content: const Text(
            'The job title, description, and requirements will be sent to Groq through JobHub to create a summary. You can decline and keep reading the full job description.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Not now'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Continue'),
            ),
          ],
        ),
      );
      if (accepted != true || !mounted) return;
      _consented = true;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final summary = await ref.read(aiSummaryRepositoryProvider).summarize(
            jobId: widget.job.id,
            title: widget.job.title,
            description: widget.job.description,
            requirements: widget.job.requirements,
          );
      if (mounted) setState(() => _summary = summary);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.auto_awesome_outlined),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('AI Summary',
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                if (_summary == null)
                  TextButton(
                    onPressed: _loading ? null : _requestSummary,
                    child: const Text('Generate'),
                  ),
              ],
            ),
            if (_loading) ...[
              const SizedBox(height: 8),
              const LinearProgressIndicator(),
              const SizedBox(height: 8),
              const Text('Preparing a summary…'),
            ],
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _loading ? null : _requestSummary,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ),
            ],
            if (_summary case final summary?) _summaryContent(summary),
          ],
        ),
      ),
    );
  }

  Widget _summaryContent(AiJobSummary summary) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Chip(
          avatar: const Icon(Icons.auto_awesome, size: 16),
          label: Text(summary.usedFallback
              ? 'Job details summary'
              : 'AI-generated summary'),
        ),
        Text(summary.overview),
        if (summary.keyRequirements.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text('Key requirements',
              style: TextStyle(fontWeight: FontWeight.bold)),
          ...summary.keyRequirements.map((item) => _bullet(item)),
        ],
        if (summary.skills.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text('Skills', style: TextStyle(fontWeight: FontWeight.bold)),
          Text(summary.skills.join(' • ')),
        ],
        if (summary.usedFallback)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child:
                Text('Generated from the job details while AI is unavailable.'),
          ),
      ],
    );
  }

  Widget _bullet(String text) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('•  '),
            Expanded(child: Text(text)),
          ],
        ),
      );
}
