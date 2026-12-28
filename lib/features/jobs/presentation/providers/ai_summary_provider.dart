import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/network/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../data/repositories/ai_summary_repository_impl.dart';
import '../../domain/repositories/ai_summary_repository.dart';

final aiSummaryHttpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final aiSummaryRepositoryProvider = Provider<AiSummaryRepository>((ref) {
  final client = ref.watch(aiSummaryHttpClientProvider);
  const baseUrl = ApiClient.defaultBaseUrl;
  return AiSummaryRepositoryImpl(
    baseUrl: baseUrl,
    client: client,
    idTokenProvider: () async =>
        FirebaseAuth.instance.currentUser?.getIdToken(),
  );
});
