import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:job_hub/core/errors/api_exception.dart';
import 'package:job_hub/core/providers/api_client_provider.dart';
import 'package:job_hub/core/widgets/data_load_error.dart';
import 'package:job_hub/core/widgets/scrollable_center.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../../../core/router/route_names.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../profile/data/datasources/cv_storage_data_source.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../data/datasources/application_remote_datasource.dart';
import '../../domain/models/application.dart';
import '../providers/application_provider.dart';

class MyApplicationsScreen extends ConsumerWidget {
  const MyApplicationsScreen({
    required this.applicantId,
    super.key,
  });

  final String applicantId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final applicationsAsync =
        ref.watch(applicationsByApplicantProvider(applicantId));

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(RouteNames.jobSeekerHome);
            }
          },
        ),
        title: const Text('My Applications'),
        centerTitle: true,
      ),
      body: applicationsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (error, stackTrace) => DataLoadError(
          error: error,
          onRetry: () =>
              ref.invalidate(applicationsByApplicantProvider(applicantId)),
        ),
        data: (applications) {
          if (applications.isEmpty) {
            return const ScrollableCenter(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.description_outlined, size: 64),
                  SizedBox(height: 16),
                  Text(
                    'No applications yet',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text('Your submitted job applications will appear here.'),
                ],
              ),
            );
          }

          final sortedApplications = [...applications]
            ..sort((a, b) => b.appliedAt.compareTo(a.appliedAt));

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(
                applicationsByApplicantProvider(applicantId),
              );
              await ref.read(
                applicationsByApplicantProvider(applicantId).future,
              );
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: sortedApplications.length,
              separatorBuilder: (_, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final application = sortedApplications[index];

                return _ApplicationCard(application: application);
              },
            ),
          );
        },
      ),
    );
  }
}

class _ApplicationCard extends ConsumerStatefulWidget {
  const _ApplicationCard({required this.application});

  final Application application;

  @override
  ConsumerState<_ApplicationCard> createState() => _ApplicationCardState();
}

class _ApplicationCardState extends ConsumerState<_ApplicationCard> {
  bool _isWorking = false;

  Future<void> _viewCv() async {
    if (_isWorking) return;
    setState(() => _isWorking = true);
    try {
      final source = ApplicationRemoteDataSource(ref.read(apiClientProvider));
      final bytes = await source.downloadCv(widget.application.id);
      if (bytes.isEmpty) {
        throw const FormatException('The downloaded CV is empty.');
      }

      final tempDirectory = await getTemporaryDirectory();
      final safeId =
          widget.application.id.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final safeName = widget.application.cvFileName
          .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final file = File(p.join(tempDirectory.path, '${safeId}_$safeName'));
      await file.writeAsBytes(bytes, flush: true);

      final result = await OpenFilex.open(file.path);
      if (result.type != ResultType.done && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('Could not open the downloaded CV: ${result.message}'),
          ),
        );
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      final message = (error.code == 'CV_UNAVAILABLE' ||
              error.type == ApiErrorType.notFound)
          ? 'CV unavailable, please upload again'
          : error.message;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open this CV: $error')),
      );
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  Future<void> _reuploadCv() async {
    if (_isWorking) return;
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'docx'],
      );
      if (files.isEmpty) return;

      final file = files.first;
      setState(() => _isWorking = true);
      final cvReference =
          await ref.read(cvStorageDataSourceProvider).upload(file);
      await ApplicationRemoteDataSource(ref.read(apiClientProvider))
          .updateApplicationCv(
        widget.application.id,
        cvReference: cvReference,
        cvFileName: file.name,
      );
      ref.invalidate(
          applicationsByApplicantProvider(widget.application.applicantId));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Updated CV: ${file.name}')),
      );
    } on FormatException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('CV upload failed: ${error.message}')),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('CV upload failed: ${error.message}')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('CV upload failed: $error')),
      );
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final application = widget.application;
    final theme = Theme.of(context);
    final hasValidCv = CvStorageDataSource.isValidStorageReference(
      application.cvReference,
      application.applicantId,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CircleAvatar(
                  child: Icon(Icons.business_outlined),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        application.jobTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        application.companyName,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                _StatusChip(status: application.status),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                const Icon(Icons.calendar_today_outlined, size: 16),
                const SizedBox(width: 8),
                Text(
                  'Applied on ${_formatDate(application.appliedAt)}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.attach_file, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    hasValidCv
                        ? application.cvFileName
                        : 'CV unavailable, please upload again',
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: hasValidCv ? null : theme.colorScheme.error,
                    ),
                  ),
                ),
                TextButton(
                  onPressed:
                      _isWorking ? null : (hasValidCv ? _viewCv : _reuploadCv),
                  child: Text(hasValidCv ? 'View CV' : 'Re-upload CV'),
                ),
              ],
            ),
            if (application.messagingEnabled) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () =>
                    context.push(RouteNames.chatPath(application.id)),
                icon: const Icon(Icons.chat_bubble_outline),
                label: const Text('Message employer'),
              ),
            ] else ...[
              const SizedBox(height: 12),
              const Text('Messaging opens when the employer enables it.'),
            ],
            if (application.employerFeedback != null &&
                application.employerFeedback!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Employer feedback',
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: 4),
              Text(application.employerFeedback!),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final ApplicationStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      ApplicationStatus.pending => ('Pending', Colors.orange),
      ApplicationStatus.reviewed => ('Reviewed', Colors.blue),
      ApplicationStatus.shortlisted => ('Shortlisted', Colors.purple),
      ApplicationStatus.accepted => ('Accepted', Colors.green),
      ApplicationStatus.rejected => ('Rejected', Colors.red),
    };

    return Chip(
      label: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
      backgroundColor: color.withValues(alpha: 0.12),
      side: BorderSide.none,
      visualDensity: VisualDensity.compact,
    );
  }
}
