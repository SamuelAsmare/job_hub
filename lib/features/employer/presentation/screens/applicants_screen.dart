import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../../core/errors/api_exception.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/providers/api_client_provider.dart';
import '../../../applications/presentation/providers/application_provider.dart';
import '../../../applications/domain/models/application.dart';
import '../../../applications/data/datasources/application_remote_datasource.dart';
import '../../../profile/data/datasources/cv_storage_data_source.dart';
import '../../../profile/presentation/providers/profile_provider.dart';

class ApplicantsScreen extends ConsumerStatefulWidget {
  const ApplicantsScreen({
    super.key,
    required this.vacancyId,
  });

  final String vacancyId;

  @override
  ConsumerState<ApplicantsScreen> createState() => _ApplicantsScreenState();
}

class _ApplicantsScreenState extends ConsumerState<ApplicantsScreen> {
  bool _loading = true;
  Object? _error;
  List<Application> _applications = const [];
  final Map<String, String> _applicantNames = {};
  String? _downloadingApplicationId;

  Future<void> _downloadCv(
    Application application, {
    VoidCallback? onStateChanged,
  }) async {
    if (!CvStorageDataSource.isValidStorageReference(
      application.cvReference,
      application.applicantId,
    )) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('CV unavailable, please upload again'),
          ),
        );
      }
      return;
    }

    if (_downloadingApplicationId == application.id) return;
    setState(() => _downloadingApplicationId = application.id);
    onStateChanged?.call();

    try {
      final source = ApplicationRemoteDataSource(ref.read(apiClientProvider));
      final bytes = await source.downloadCv(application.id);
      if (bytes.isEmpty) {
        throw const FormatException('The downloaded CV is empty.');
      }

      final tempDirectory = await getTemporaryDirectory();
      final safeId = application.id.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final safeName =
          application.cvFileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final file = File(p.join(tempDirectory.path, '${safeId}_$safeName'));
      await file.writeAsBytes(bytes, flush: true);

      final result = await OpenFilex.open(file.path);
      if (result.type != ResultType.done && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text('Could not open the downloaded CV: ${result.message}')),
        );
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      final message = (error.code == 'CV_UNAVAILABLE' ||
              error.type == ApiErrorType.notFound)
          ? 'CV unavailable, please upload again'
          : 'Could not download this CV: ${error.message}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not download this CV: $error')),
      );
    } finally {
      if (mounted) {
        setState(() {
          if (_downloadingApplicationId == application.id) {
            _downloadingApplicationId = null;
          }
        });
        onStateChanged?.call();
      }
    }
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadApplicants);
  }

  Future<void> _loadApplicants() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final repository = ref.read(applicationRepositoryProvider);
      final applications =
          await repository.getApplicationsByJob(widget.vacancyId);
      applications.sort((a, b) => b.appliedAt.compareTo(a.appliedAt));

      final profileDataSource = ref.read(profileRemoteDataSourceProvider);
      final names = <String, String>{};
      for (final application in applications) {
        if (names.containsKey(application.applicantId)) continue;
        try {
          final data = await profileDataSource.getSeekerProfileByUserId(
            application.applicantId,
          );
          final user = data['user'] as Map?;
          final fullName = user?['fullName'];
          names[application.applicantId] =
              fullName is String && fullName.trim().isNotEmpty
                  ? fullName
                  : application.applicantId;
        } catch (_) {
          names[application.applicantId] = application.applicantId;
        }
      }

      if (!mounted) return;
      setState(() {
        _applications = applications;
        _applicantNames
          ..clear()
          ..addAll(names);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<void> _updateStatus(
    Application application,
    ApplicationStatus status,
  ) async {
    try {
      await ref.read(applicationRepositoryProvider).updateApplicationStatus(
            application.id,
            status,
          );
      if (!mounted) return;
      await _loadApplicants();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Application status updated')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update status: $error')),
      );
    }
  }

  Future<void> _setMessaging(Application application, bool enabled) async {
    try {
      await ref.read(apiClientProvider).patch<Object?>(
        'messages/applications/${Uri.encodeComponent(application.id)}/permission',
        body: {'enabled': enabled},
      );
      if (!mounted) return;
      await _loadApplicants();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(enabled ? 'Messaging enabled' : 'Messaging disabled'),
      ));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Could not update messaging permission: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final applications = _applications;

    return Scaffold(
      appBar: AppBar(title: const Text('Applicants')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Could not load applicants: $_error'),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: _loadApplicants,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : applications.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.people_outline, size: 56),
                            SizedBox(height: 12),
                            Text(
                              'No applicants yet',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Applications for this vacancy will appear here.',
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: applications.length + 1,
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return const Padding(
                            padding: EdgeInsets.only(bottom: 12),
                            child: Text(
                                'Select an applicant to review their status or messaging permission.'),
                          );
                        }
                        final application = applications[index - 1];
                        final applicantName =
                            _applicantNames[application.applicantId] ??
                                application.applicantId;

                        return Card(
                          child: ListTile(
                            leading: const CircleAvatar(
                              child: Icon(Icons.person_outline),
                            ),
                            title: Text(applicantName),
                            subtitle: Text(
                              '${application.cvFileName}\n'
                              'Applied: ${application.appliedAt.toLocal().toString().split(' ').first}',
                            ),
                            isThreeLine: true,
                            trailing: PopupMenuButton<ApplicationStatus>(
                              tooltip: 'Update status',
                              initialValue: application.status,
                              onSelected: (status) =>
                                  _updateStatus(application, status),
                              itemBuilder: (_) => ApplicationStatus.values
                                  .map(
                                    (status) => PopupMenuItem(
                                      value: status,
                                      child: Text(status.name),
                                    ),
                                  )
                                  .toList(),
                              child: Chip(label: Text(application.status.name)),
                            ),
                            onTap: () {
                              showDialog<void>(
                                context: context,
                                builder: (dialogContext) => StatefulBuilder(
                                  builder: (dialogContext, setDialogState) {
                                    final isDownloading =
                                        _downloadingApplicationId ==
                                            application.id;
                                    return AlertDialog(
                                  title: Text(applicantName),
                                  content: SingleChildScrollView(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text('CV: ${application.cvFileName}'),
                                        const SizedBox(height: 12),
                                        const Text(
                                          'Cover Letter',
                                          style: TextStyle(
                                              fontWeight: FontWeight.bold),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(application.coverLetter),
                                        const SizedBox(height: 12),
                                        Text(
                                            'Status: ${application.status.name}'),
                                        const SizedBox(height: 12),
                                        Text(application.messagingEnabled
                                            ? 'Messaging is enabled for this applicant.'
                                            : 'Messaging is closed until you enable it.'),
                                      ],
                                    ),
                                  ),
                                  actions: [
                                    TextButton.icon(
                                      onPressed: isDownloading
                                          ? null
                                          : () => _downloadCv(
                                                application,
                                                onStateChanged: () {
                                                  if (dialogContext.mounted) {
                                                    setDialogState(() {});
                                                  }
                                                },
                                              ),
                                      icon: isDownloading
                                          ? const SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : const Icon(Icons.download),
                                      label: Text(
                                        isDownloading
                                            ? 'Downloading...'
                                            : 'Download CV',
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(dialogContext),
                                      child: const Text('Close'),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        Navigator.pop(dialogContext);
                                        _setMessaging(application,
                                            !application.messagingEnabled);
                                      },
                                      child: Text(application.messagingEnabled
                                          ? 'Disable messaging'
                                          : 'Enable messaging'),
                                    ),
                                    if (application.messagingEnabled)
                                      TextButton(
                                        onPressed: () {
                                          Navigator.pop(dialogContext);
                                          context.push(RouteNames.chatPath(
                                              application.id));
                                        },
                                        child: const Text('Open chat'),
                                      ),
                                    TextButton(
                                      onPressed: application.status ==
                                              ApplicationStatus.pending
                                          ? null
                                          : () {
                                              Navigator.pop(dialogContext);
                                              _updateStatus(application,
                                                  ApplicationStatus.pending);
                                            },
                                      child: const Text('Pending'),
                                    ),
                                    TextButton(
                                      onPressed: application.status ==
                                              ApplicationStatus.rejected
                                          ? null
                                          : () {
                                              Navigator.pop(dialogContext);
                                              _updateStatus(application,
                                                  ApplicationStatus.rejected);
                                            },
                                      child: const Text('Reject'),
                                    ),
                                    FilledButton(
                                      onPressed: application.status ==
                                              ApplicationStatus.accepted
                                          ? null
                                          : () {
                                              Navigator.pop(dialogContext);
                                              _updateStatus(application,
                                                  ApplicationStatus.accepted);
                                            },
                                      child: const Text('Accept'),
                                    ),
                                  ],
                                );
                                  },
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
    );
  }
}
