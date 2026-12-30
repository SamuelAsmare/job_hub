import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_hub/features/jobs/domain/models/ai_job_summary.dart';
import 'package:job_hub/features/jobs/domain/models/job.dart';
import 'package:job_hub/features/jobs/domain/repositories/ai_summary_repository.dart';
import 'package:job_hub/features/jobs/presentation/providers/ai_summary_provider.dart';
import 'package:job_hub/features/jobs/presentation/widgets/ai_summary_card.dart';

class FakeAiSummaryRepository implements AiSummaryRepository {
  FakeAiSummaryRepository({this.result, this.failure});
  final AiJobSummary? result;
  final Object? failure;
  int calls = 0;

  @override
  Future<AiJobSummary> summarize({
    required String jobId,
    required String title,
    required String description,
    required List<String> requirements,
  }) async {
    calls++;
    if (failure != null) throw failure!;
    return result!;
  }
}

final testJob = Job(
  id: 'job-1',
  title: 'Flutter Engineer',
  companyName: 'JobHub',
  location: 'Addis Ababa',
  description: 'Build mobile applications.',
  requirements: ['Flutter', 'Dart'],
  employmentType: 'Full-time',
  postedAt: DateTime(2026),
  employerId: 'employer-1',
);

Widget app(FakeAiSummaryRepository repository) => ProviderScope(
      overrides: [aiSummaryRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(home: Scaffold(body: AiSummaryCard(job: testJob))),
    );

Future<void> acceptConsent(WidgetTester tester) async {
  await tester.tap(find.text('Generate'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Continue'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('refusal leaves job readable and makes no API call', (tester) async {
    final repository = FakeAiSummaryRepository(
      result: const AiJobSummary(overview: 'Overview', keyRequirements: [], skills: [], usedFallback: false),
    );
    await tester.pumpWidget(app(repository));
    await tester.tap(find.text('Generate'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(repository.calls, 0);
    expect(find.text('AI Summary'), findsOneWidget);
  });

  testWidgets('consent accepted shows summary and AI disclosure', (tester) async {
    final repository = FakeAiSummaryRepository(
      result: const AiJobSummary(
        overview: 'Build useful apps.',
        keyRequirements: ['Flutter'],
        skills: ['Dart'],
        usedFallback: false,
      ),
    );
    await tester.pumpWidget(app(repository));
    await acceptConsent(tester);
    expect(repository.calls, 1);
    expect(find.text('Build useful apps.'), findsOneWidget);
    expect(find.text('AI-generated summary'), findsOneWidget);
  });

  testWidgets('failure shows message and retry', (tester) async {
    final repository = FakeAiSummaryRepository(failure: Exception('offline'));
    await tester.pumpWidget(app(repository));
    await acceptConsent(tester);
    expect(find.textContaining('offline'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(repository.calls, 2);
  });

  testWidgets('loading state is visible while repository is pending', (tester) async {
    final completer = Completer<AiJobSummary>();
    final repository = _PendingRepository(completer);
    await tester.pumpWidget(ProviderScope(
      overrides: [aiSummaryRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(home: Scaffold(body: AiSummaryCard(job: testJob))),
    ));
    await tester.tap(find.text('Generate'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.text('Preparing a summary…'), findsOneWidget);
    completer.complete(const AiJobSummary(overview: 'Done', keyRequirements: [], skills: [], usedFallback: false));
    await tester.pumpAndSettle();
  });
}

class _PendingRepository implements AiSummaryRepository {
  _PendingRepository(this.completer);
  final Completer<AiJobSummary> completer;
  @override
  Future<AiJobSummary> summarize({required String jobId, required String title, required String description, required List<String> requirements}) => completer.future;
}
