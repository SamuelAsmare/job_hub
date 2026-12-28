import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../data/repositories/ai_summary_repository_impl.dart';
import '../../domain/repositories/ai_summary_repository.dart';

final aiSummaryHttpClientProvider = Provider<http.Client>((ref) => http.Client());

final aiSummaryRepositoryProvider = Provider<AiSummaryRepository>((ref) {
  final client = ref.watch(aiSummaryHttpClientProvider);
  const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:3000',
  );
  return AiSummaryRepositoryImpl(
    baseUrl: baseUrl,
    client: client,
    idTokenProvider: () async => FirebaseAuth.instance.currentUser?.getIdToken(),
  );
});
