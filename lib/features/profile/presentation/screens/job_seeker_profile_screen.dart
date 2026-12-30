import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../authentication/domain/models/user.dart';
import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../domain/models/job_seeker_profile.dart';
import '../providers/profile_provider.dart';

class JobSeekerProfileScreen extends ConsumerWidget {
  const JobSeekerProfileScreen({super.key});

  Future<void> _editProfile(
    BuildContext context,
    WidgetRef ref,
    JobSeekerProfile profile,
  ) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _EditProfileDialog(
        profile: profile,
        onSave: ref.read(updateProfileProvider),
      ),
    );

    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully.')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final profileAsync = ref.watch(profileProvider);

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Please log in to view your profile.')),
      );
    }

    if (user.role != UserRole.jobSeeker) {
      return const Scaffold(
        body: Center(
          child: Text('This profile is available to job seekers.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
      ),
      body: profileAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (error, stackTrace) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Unable to load your profile.'),
              TextButton(
                onPressed: () => ref.invalidate(profileProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (profile) {
          final currentProfile = profile ?? JobSeekerProfile(userId: user.id);

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Center(
                child: CircleAvatar(
                  radius: 42,
                  child: Text(
                    user.fullName.isNotEmpty
                        ? user.fullName[0].toUpperCase()
                        : '?',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  user.fullName,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Center(
                child: Text(
                  user.email,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () => _editProfile(
                  context,
                  ref,
                  currentProfile,
                ),
                icon: const Icon(Icons.edit),
                label: const Text('Edit Profile'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => context.push('/profile/cv'),
                icon: const Icon(Icons.description_outlined),
                label: const Text('View My CV'),
              ),
              const SizedBox(height: 24),
              _ProfileSection(
                title: 'Contact Information',
                icon: Icons.contact_phone_outlined,
                children: [
                  _ProfileText(
                    label: 'Phone',
                    value: currentProfile.phone,
                  ),
                ],
              ),
              _ProfileSection(
                title: 'About Me',
                icon: Icons.person_outline,
                children: [
                  Text(
                    currentProfile.bio?.isNotEmpty == true
                        ? currentProfile.bio!
                        : 'No bio added yet.',
                  ),
                ],
              ),
              _ProfileSection(
                title: 'Skills',
                icon: Icons.code,
                children: [
                  _ProfileList(items: currentProfile.skills),
                ],
              ),
              _ProfileSection(
                title: 'Education',
                icon: Icons.school_outlined,
                children: [
                  _ProfileList(items: currentProfile.education),
                ],
              ),
              _ProfileSection(
                title: 'Experience',
                icon: Icons.work_outline,
                children: [
                  _ProfileList(items: currentProfile.experience),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _EditProfileDialog extends StatefulWidget {
  const _EditProfileDialog({
    required this.profile,
    required this.onSave,
  });

  final JobSeekerProfile profile;
  final Future<void> Function(JobSeekerProfile) onSave;

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  late final TextEditingController _phoneController;
  late final TextEditingController _bioController;
  late final TextEditingController _skillsController;
  late final TextEditingController _educationController;
  late final TextEditingController _experienceController;
  String? _errorMessage;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _phoneController = TextEditingController(
      text: widget.profile.phone ?? '',
    );
    _bioController = TextEditingController(
      text: widget.profile.bio ?? '',
    );
    _skillsController = TextEditingController(
      text: widget.profile.skills.join(', '),
    );
    _educationController = TextEditingController(
      text: widget.profile.education.join('\n'),
    );
    _experienceController = TextEditingController(
      text: widget.profile.experience.join('\n'),
    );
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _bioController.dispose();
    _skillsController.dispose();
    _educationController.dispose();
    _experienceController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _errorMessage = null;
      _isSaving = true;
    });

    final updatedProfile = widget.profile.copyWith(
      phone: _phoneController.text.trim().isEmpty
          ? null
          : _phoneController.text.trim(),
      bio: _bioController.text.trim().isEmpty
          ? null
          : _bioController.text.trim(),
      skills: _skillsController.text
          .split(',')
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList(),
      education: _educationController.text
          .split('\n')
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList(),
      experience: _experienceController.text
          .split('\n')
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList(),
    );

    try {
      await widget.onSave(updatedProfile);
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Unable to update profile. Try again.';
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Profile'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ProfileInput(
              controller: _phoneController,
              label: 'Phone number',
            ),
            _ProfileInput(
              controller: _bioController,
              label: 'Bio',
              maxLines: 3,
            ),
            _ProfileInput(
              controller: _skillsController,
              label: 'Skills',
              hint: 'Separate skills with commas',
              maxLines: 2,
            ),
            _ProfileInput(
              controller: _educationController,
              label: 'Education',
              hint: 'Enter each qualification on a new line',
              maxLines: 3,
            ),
            _ProfileInput(
              controller: _experienceController,
              label: 'Experience',
              hint: 'Enter each experience on a new line',
              maxLines: 3,
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: const Text('Save Changes'),
        ),
      ],
    );
  }
}

class _ProfileSection extends StatelessWidget {
  const _ProfileSection({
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
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _ProfileText extends StatelessWidget {
  const _ProfileText({
    required this.label,
    required this.value,
  });

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium,
        ),
        const SizedBox(height: 4),
        Text(value?.isNotEmpty == true ? value! : 'Not provided'),
      ],
    );
  }
}

class _ProfileList extends StatelessWidget {
  const _ProfileList({required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Text('Nothing added yet.');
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

class _ProfileInput extends StatelessWidget {
  const _ProfileInput({
    required this.controller,
    required this.label,
    this.hint,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        stylusHandwritingEnabled: false,
        controller: controller,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: const OutlineInputBorder(),
          alignLabelWithHint: maxLines > 1,
        ),
      ),
    );
  }
}
