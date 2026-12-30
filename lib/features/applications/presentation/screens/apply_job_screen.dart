import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/api_exception.dart';
import '../../../../core/router/route_names.dart';
import '../../../jobs/domain/models/job.dart';
import '../../../profile/data/datasources/cv_storage_data_source.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../domain/models/application.dart';
import '../../../../core/providers/api_client_provider.dart';
import '../../data/datasources/resume_review_remote_data_source.dart';
import '../widgets/resume_review_dialog.dart';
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
    if (!CvStorageDataSource.isValidStorageReference(
        cvUrl, widget.applicantId)) {
      return null;
    }
    return cvUrl!.trim();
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
    } on FormatException catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('CV upload failed: ${error.message}')),
      );
    } on ApiException catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Application failed: ${error.message}')),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not select CV: $error')),
      );
    }
  }

  Future<void> _reviewResume() async {
    final selected = _selectedCv;
    final source = ResumeReviewRemoteDataSource(ref.read(apiClientProvider));
    String limit(String value, int max) =>
        value.length > max ? value.substring(0, max) : value;

    setState(() => _isRequestingAiReview = true);
    try {
      await showDialog<void>(
        context: context,
        builder: (_) => ResumeReviewDialog(
          fileName: selected?.name,
          onReview: (text) async {
            List<int>? bytes;
            String? type;
            if (text == null && selected != null) {
              const maxBytes = 2 * 1024 * 1024;
              final size = selected.lengthSync() ?? await selected.length();
              if (size == null) {
                throw const FormatException('File could not be read.');
              }
              if (size > maxBytes) {
                throw const FormatException('File exceeds 2 MB.');
              }
              type = selected.extension?.toLowerCase();
              bytes = await selected.readAsBytes();
              if (bytes.length > maxBytes) {
                throw const FormatException('File exceeds 2 MB.');
              }
            }
            return source.reviewResume(
              resumeText: text,
              documentBytes: bytes,
              documentType: type,
              jobTitle: limit(widget.job.title, 180),
              jobDescription: limit(widget.job.description, 5000),
            );
          },
        ),
      );
    } finally {
      if (mounted) setState(() => _isRequestingAiReview = false);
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

      final String cvReference;
      final String cvFileName;
      if (_selectedCv != null) {
        cvReference =
            await ref.read(cvStorageDataSourceProvider).upload(_selectedCv!);
        cvFileName = _selectedCv!.name;
      } else {
        cvReference = savedCvUrl!;
        cvFileName = _fileNameFromPath(savedCvUrl);
      }

      final application = Application(
        id: '${widget.job.id}_${widget.applicantId}_'
            '${DateTime.now().microsecondsSinceEpoch}',
        jobId: widget.job.id,
        jobTitle: widget.job.title,
        companyName: widget.job.companyName,
        applicantId: widget.applicantId,
        cvReference: cvReference,
        cvFileName: cvFileName,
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
        router.go(RouteNames.myApplications);
      } else {
        Navigator.of(context).pop(true);
      }
    } on FormatException catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('CV upload failed: ${error.message}')),
      );
    } on ApiException catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Application failed: ${error.message}')),
      );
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
    final hasValidSavedCv = CvStorageDataSource.isValidStorageReference(
      profileCvUrl,
      widget.applicantId,
    );
    final hasLegacySavedCv =
        profileCvUrl != null && profileCvUrl.isNotEmpty && !hasValidSavedCv;
    final savedCvUrl =
        (_selectedCv == null && !_dismissedSavedCv && hasValidSavedCv)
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
                    tooltip: 'Remove selected CV',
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
                    tooltip: 'Remove saved CV',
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
              ] else if (hasLegacySavedCv) ...[
                const SizedBox(height: 10),
                Text(
                  'CV unavailable, please upload again',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: _isSubmitting || _isRequestingAiReview
                    ? null
                    : _reviewResume,
                icon: const Icon(Icons.auto_awesome),
                label: const Text('AI resume review'),
              ),
              Text(
                'Get feedback on your selected CV (up to 2 MB), or paste resume text.',
                style: Theme.of(context).textTheme.bodySmall,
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
                maxLength: 2000,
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
