import 'package:flutter/material.dart';

import '../../../../core/errors/api_exception.dart';
import '../../domain/models/resume_review_result.dart';

class ResumeReviewDialog extends StatefulWidget {
  const ResumeReviewDialog({
    super.key,
    required this.onReview,
    this.fileName,
  });

  final String? fileName;
  // A null text value requests review of the selected file.
  final Future<ResumeReviewResult> Function(String? text) onReview;

  @override
  State<ResumeReviewDialog> createState() => _ResumeReviewDialogState();
}

class _ResumeReviewDialogState extends State<ResumeReviewDialog> {
  final _text = TextEditingController();
  late bool _useFile = widget.fileName != null;
  bool _consent = false;
  bool _loading = false;
  String? _error;
  ResumeReviewResult? _result;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _review() async {
    if (!_consent || _loading) return;
    if (!_useFile && _text.text.trim().isEmpty) {
      setState(() => _error = 'Paste your resume text first.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _result = null;
    });
    try {
      final result = await widget.onReview(_useFile ? null : _text.text.trim());
      if (mounted) setState(() => _result = result);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
            () => _error = 'Could not review your resume. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _section(String title, List<String> items) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          for (final item in items) Text('• $item'),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return AlertDialog(
      title: const Text('AI resume review'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                  'Get suggestions for improving your resume for this job. '
                  'A selected file is sent to JobHub for text extraction. '
                  'Your resume text is sent to Groq when you request a review. '
                  'Remove personal details you do not want to share.'),
              if (widget.fileName != null) ...[
                const SizedBox(height: 12),
                if (_useFile) Text('Selected file: ${widget.fileName}'),
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => setState(() {
                            _useFile = !_useFile;
                            _consent = false;
                            _result = null;
                            _error = null;
                          }),
                  child: Text(
                      _useFile ? 'Paste text instead' : 'Use selected file'),
                ),
              ],
              if (!_useFile)
                TextField(
                  controller: _text,
                  stylusHandwritingEnabled: false,
                  minLines: 4,
                  maxLines: 8,
                  maxLength: 25000,
                  enabled: !_loading,
                  decoration: const InputDecoration(
                    labelText: 'Resume text',
                    border: OutlineInputBorder(),
                  ),
                ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text(
                    'I agree to send my resume text to Groq for review.'),
                value: _consent,
                onChanged: _loading
                    ? null
                    : (value) => setState(() => _consent = value ?? false),
              ),
              if (_error != null)
                Text(_error!,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
              if (result != null) ...[
                const SizedBox(height: 12),
                Text(result.summary),
                _section('Strengths', result.strengths),
                _section('What to fix', result.improvements),
                _section('Tips for this job', result.tailoredTips),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: _loading ? null : () => Navigator.pop(context),
            child: const Text('Close')),
        FilledButton(
          onPressed: _consent && !_loading ? _review : null,
          child: _loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Review resume'),
        ),
      ],
    );
  }
}
