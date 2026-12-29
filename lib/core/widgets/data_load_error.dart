import 'package:flutter/material.dart';

import '../errors/api_exception.dart';

class DataLoadError extends StatelessWidget {
  const DataLoadError({required this.error, required this.onRetry, super.key});
  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final offline = error is ApiException &&
        (error as ApiException).type == ApiErrorType.network;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(
            offline
                ? 'Unable to connect. Check your connection and try again.'
                : 'Could not load this information. Please try again.',
            textAlign: TextAlign.center,
          ),
          TextButton(onPressed: onRetry, child: const Text('Try again')),
        ]),
      ),
    );
  }
}
