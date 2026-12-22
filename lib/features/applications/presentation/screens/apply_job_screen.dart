import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../jobs/domain/models/job.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../domain/models/application.dart';
import '../../domain/services/offline_resume_checker.dart';
import '../providers/application_provider.dart';

class ApplyJobScreen extends ConsumerStatefulWidget {
  const ApplyJobScreen({
    required this.job,
    required this.applicantId,
    super.key,
  });

  final Job job;
  final String applicantId;

  @override
  ConsumerState<ApplyJobScreen> createState() => _ApplyJobScreenState();
}

class _ApplyJobScreenState extends ConsumerState<ApplyJobScreen> {
  final _formKey = GlobalKey<FormState>();
  final _coverLetterController = TextEditingController();

  PlatformFile? _selectedCv;
  bool _dismissedSavedCv = false;
  bool _isSubmitting = false;
  bool _isRequestingAiReview = false;

  String? _activeSavedCvUrl() {
    if (_selectedCv != null || _dismissedSavedCv) return null;
    final cvUrl = ref.read(profileProvider).value?.cvUrl;
    if (cvUrl == null || cvUrl.trim().isEmpty) return null;
    return cvUrl.trim();
  }

  String _fileNameFromPath(String path) {
    final segments = path.split(RegExp(r'[/\\]'));
    return segments.isNotEmpty && segments.last.isNotEmpty
        ? segments.last
        : path;
  }

  @override
  void dispose() {
    _coverLetterController.dispose();
    super.dispose();
  }

  Future<void> _pickCv() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'docx'],
      );

      if (!mounted || files.isEmpty) {
        return;
      }

      setState(() {
        _selectedCv = files.first;
      });
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not select CV: $error')),
      );
    }
  }

  Future<void> _openOfflineResumeReview() async {
    setState(() {
      _isRequestingAiReview = true;
    });

    final completed = await showDialog<bool>(
      context: context,
      builder: (_) => const _OfflineResumeReviewDialog(),
    );

    if (!mounted) return;

    setState(() {
      _isRequestingAiReview = false;
    });

    if (completed == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Offline resume checklist completed.'),
        ),
      );
    }
  }

  Future<void> _submitApplication() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final savedCvUrl = _activeSavedCvUrl();
    if (_selectedCv == null && savedCvUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select your CV.')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final repository = ref.read(applicationRepositoryProvider);

      final alreadyApplied = await repository.hasAlreadyApplied(
        widget.job.id,
        widget.applicantId,
      );

      if (alreadyApplied) {
        throw Exception('You have already applied for this job.');
      }

      final application = Application(
        id: '${widget.job.id}_${widget.applicantId}_'
            '${DateTime.now().microsecondsSinceEpoch}',
        jobId: widget.job.id,
        jobTitle: widget.job.title,
        companyName: widget.job.companyName,
        applicantId: widget.applicantId,
        cvReference: _selectedCv != null
            ? (_selectedCv!.path ?? _selectedCv!.name)
            : savedCvUrl!,
        cvFileName: _selectedCv != null
            ? _selectedCv!.name
            : _fileNameFromPath(savedCvUrl!),
        coverLetter: _coverLetterController.text.trim(),
        appliedAt: DateTime.now(),
        status: ApplicationStatus.pending,
      );

      await ref.read(applicationActionsProvider).submitApplication(application);

      ref.invalidate(applicationsProvider);
      ref.invalidate(applicationsByApplicantProvider(widget.applicantId));
      ref.invalidate(
        hasAlreadyAppliedProvider(
          ApplicationCheckParams(
            jobId: widget.job.id,
            applicantId: widget.applicantId,
          ),
        ),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Application submitted successfully!'),
        ),
      );

      final router = GoRouter.maybeOf(context);
      if (router != null) {
        if (router.canPop()) router.pop(true);
      } else {
        Navigator.of(context).pop(true);
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Application failed: $error')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileCvUrl = ref.watch(profileProvider).value?.cvUrl?.trim();
    final savedCvUrl = (_selectedCv == null &&
            !_dismissedSavedCv &&
            profileCvUrl != null &&
            profileCvUrl.isNotEmpty)
        ? profileCvUrl
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Apply for Job'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.job.title,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                widget.job.companyName,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 28),
              Text(
                'Your CV / Resume',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _isSubmitting ? null : _pickCv,
                icon: const Icon(Icons.upload_file),
                label: const Text('Choose PDF or DOCX'),
              ),
              if (_selectedCv != null) ...[
                const SizedBox(height: 10),
                ListTile(
                  leading: const Icon(Icons.description),
                  title: Text(_selectedCv!.name),
                  subtitle: const Text('Selected CV'),
                  trailing: IconButton(
                    onPressed: _isSubmitting
                        ? null
                        : () {
                            setState(() {
                              _selectedCv = null;
                            });
                          },
                    icon: const Icon(Icons.close),
                  ),
                ),
              ] else if (savedCvUrl != null) ...[
                const SizedBox(height: 10),
                ListTile(
                  leading: const Icon(Icons.description),
                  title: Text(_fileNameFromPath(savedCvUrl)),
                  subtitle: const Text('Saved CV from My CV'),
                  trailing: IconButton(
                    onPressed: _isSubmitting
                        ? null
                        : () {
                            setState(() {
                              _dismissedSavedCv = true;
                            });
                          },
                    icon: const Icon(Icons.close),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Text(
                'Offline Resume Checklist (No API)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              const Text(
                'Paste your resume text for a basic checklist that runs on this '
                'device. This is not generative AI, and the selected file is '
                'not read or uploaded for this check.',
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _isSubmitting || _isRequestingAiReview
                    ? null
                    : _openOfflineResumeReview,
                icon: const Icon(Icons.auto_awesome),
                label: const Text('Check resume text'),
              ),
              const SizedBox(height: 24),
              Text(
                'Cover Letter',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _coverLetterController,
                maxLines: 8,
                maxLength: 3000,
                decoration: const InputDecoration(
                  hintText: 'Explain why you are interested in this position '
                      'and why you are a good fit...',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please write a cover letter.';
                  }

                  if (value.trim().length < 30) {
                    return 'Your cover letter must contain at least 30 characters.';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitApplication,
                  child: _isSubmitting
                      ? const CircularProgressIndicator()
                      : const Text('Submit Application'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OfflineResumeReviewDialog extends StatefulWidget {
  const _OfflineResumeReviewDialog();

  @override
  State<_OfflineResumeReviewDialog> createState() =>
      _OfflineResumeReviewDialogState();
}

class _OfflineResumeReviewDialogState
    extends State<_OfflineResumeReviewDialog> {
  final _resumeController = TextEditingController();
  final _checker = const OfflineResumeChecker();
  List<ResumeReviewFinding>? _findings;
  String? _errorMessage;

  @override
  void dispose() {
    _resumeController.dispose();
    super.dispose();
  }

  void _review() {
    if (_resumeController.text.trim().isEmpty) {
      setState(() {
        _errorMessage = 'Paste your resume text to run the checklist.';
        _findings = null;
      });
      return;
    }

    setState(() {
      _errorMessage = null;
      _findings = _checker.review(_resumeController.text);
    });
  }

  @override
  Widget build(BuildContext context) {
    final findings = _findings;
    return AlertDialog(
      title: const Text('Offline Resume Checklist'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Paste resume text below. It is checked on this device with '
                'simple rules; no AI model, API, or network request is used.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _resumeController,
                minLines: 5,
                maxLines: 9,
                decoration: const InputDecoration(
                  labelText: 'Resume text',
                  hintText: 'Paste the text from your resume here',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 8),
                Text(
                  _errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              if (findings != null) ...[
                const SizedBox(height: 16),
                Text(
                  '${findings.where((finding) => finding.passed).length} of '
                  '${findings.length} checklist items found.',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                ...findings.map(
                  (finding) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      finding.passed
                          ? Icons.check_circle_outline
                          : Icons.info_outline,
                      color: finding.passed
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.tertiary,
                    ),
                    title: Text(finding.title),
                    subtitle: finding.passed ? null : Text(finding.suggestion),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, findings != null),
          child: Text(findings == null ? 'Close' : 'Done'),
        ),
        if (findings == null)
          FilledButton(
            onPressed: _review,
            child: const Text('Run checklist'),
          )
        else
          FilledButton(
            onPressed: _review,
            child: const Text('Check again'),
          ),
      ],
    );
  }
}
