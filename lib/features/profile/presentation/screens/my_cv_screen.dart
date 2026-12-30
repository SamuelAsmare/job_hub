import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/api_exception.dart';
import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../data/datasources/cv_storage_data_source.dart';
import '../../domain/models/job_seeker_profile.dart';
import '../providers/profile_provider.dart';

class MyCvScreen extends ConsumerStatefulWidget {
  const MyCvScreen({super.key});

  @override
  ConsumerState<MyCvScreen> createState() => _MyCvScreenState();
}

class _MyCvScreenState extends ConsumerState<MyCvScreen> {
  bool _isSavingCv = false;

  String _fileNameFromPath(String path) {
    final segments = path.split(RegExp(r'[/\\]'));
    return segments.isNotEmpty && segments.last.isNotEmpty
        ? segments.last
        : path;
  }

  Future<void> _pickAndSaveCv(JobSeekerProfile profile) async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'docx'],
      );
      if (files.isEmpty) return;

      final file = files.first;
      setState(() => _isSavingCv = true);
      final reference =
          await ref.read(cvStorageDataSourceProvider).upload(file);
      await ref.read(updateProfileProvider)(
        profile.copyWith(cvUrl: reference),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved CV: ${file.name}')),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } on FormatException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } on StateError catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to update CV right now. Try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSavingCv = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final profileAsync = ref.watch(profileProvider);

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Please log in to view your CV.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My CV'),
      ),
      body: profileAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (error, stackTrace) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(profileProvider),
            child: const Text('Unable to load CV. Tap to retry.'),
          ),
        ),
        data: (profile) {
          if (profile == null) {
            return const Center(
              child: Text('No CV information available.'),
            );
          }

          final savedCv = profile.cvUrl?.trim();
          final hasSavedCv =
              CvStorageDataSource.isValidStorageReference(savedCv, user.id);
          final hasLegacyCv =
              savedCv != null && savedCv.isNotEmpty && !hasSavedCv;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.description_outlined,
                        size: 48,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Curriculum Vitae',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        hasSavedCv
                            ? _fileNameFromPath(savedCv!)
                            : hasLegacyCv
                                ? 'CV unavailable, please upload again'
                                : 'No CV file attached',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Chip(
                        avatar: Icon(
                          hasSavedCv
                              ? Icons.check_circle_outline
                              : Icons.info_outline,
                          size: 18,
                        ),
                        label: Text(
                          hasSavedCv
                              ? 'Automatically attached when applying'
                              : 'Upload a PDF or DOCX to reuse on applications',
                        ),
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed:
                            _isSavingCv ? null : () => _pickAndSaveCv(profile),
                        icon: _isSavingCv
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.upload_file),
                        label: Text(hasSavedCv ? 'Replace CV' : 'Upload CV'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _CvSection(
                title: 'Personal Information',
                icon: Icons.person_outline,
                children: [
                  _CvItem(label: 'Name', value: user.fullName),
                  _CvItem(label: 'Email', value: user.email),
                  _CvItem(
                    label: 'Phone',
                    value: profile.phone ?? 'Not provided',
                  ),
                ],
              ),
              _CvSection(
                title: 'Professional Summary',
                icon: Icons.badge_outlined,
                children: [
                  Text(profile.bio ?? 'No professional summary added.'),
                ],
              ),
              _CvSection(
                title: 'Skills',
                icon: Icons.code,
                children: [
                  _CvList(items: profile.skills),
                ],
              ),
              _CvSection(
                title: 'Education',
                icon: Icons.school_outlined,
                children: [
                  _CvList(items: profile.education),
                ],
              ),
              _CvSection(
                title: 'Work Experience',
                icon: Icons.work_outline,
                children: [
                  _CvList(items: profile.experience),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CvSection extends StatelessWidget {
  const _CvSection({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _CvItem extends StatelessWidget {
  const _CvItem({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium,
          ),
          const SizedBox(height: 3),
          Text(value),
        ],
      ),
    );
  }
}

class _CvList extends StatelessWidget {
  const _CvList({required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Text('No information added yet.');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: items
          .map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('•  '),
                  Expanded(child: Text(item)),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}
