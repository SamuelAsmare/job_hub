import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/widgets/data_load_error.dart';
import '../providers/job_provider.dart';
import '../widgets/job_card.dart';

class JobSearchScreen extends ConsumerStatefulWidget {
  const JobSearchScreen({super.key});

  @override
  ConsumerState<JobSearchScreen> createState() => _JobSearchScreenState();
}

class _JobSearchScreenState extends ConsumerState<JobSearchScreen> {
  final TextEditingController _searchController = TextEditingController();

  Future<void> _saveSearch(String query) async {
    await ref.read(recentSearchesProvider.notifier).saveSearch(query);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(jobSearchQueryProvider);
    final jobsAsync = ref.watch(jobSearchProvider(query));
    final recentSearchesAsync = ref.watch(recentSearchesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Search Jobs'),
        actions: [
          IconButton(
            onPressed: () => context.push(RouteNames.nearbyJobsMap),
            icon: const Icon(Icons.map_outlined),
            tooltip: 'Nearby jobs map',
          ),
        ],
      ),
      body: Column(
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.45),
            child: SingleChildScrollView(
                child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    stylusHandwritingEnabled: false,
                    controller: _searchController,
                    onChanged: (value) => ref
                        .read(jobSearchQueryProvider.notifier)
                        .setQuery(value),
                    onSubmitted: (value) async {
                      await _saveSearch(value);
                    },
                    decoration: InputDecoration(
                      hintText: 'Search title, company, or location',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: query.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                ref
                                    .read(jobSearchQueryProvider.notifier)
                                    .clear();
                              },
                              icon: const Icon(Icons.clear),
                              tooltip: 'Clear search',
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  recentSearchesAsync.when(
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                    data: (searches) {
                      if (searches.isEmpty) return const SizedBox.shrink();

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Recent searches',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              TextButton(
                                onPressed: () async {
                                  await ref
                                      .read(recentSearchesProvider.notifier)
                                      .clear();
                                },
                                child: const Text('Clear'),
                              ),
                            ],
                          ),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: searches
                                .map(
                                  (search) => ActionChip(
                                    label: Text(search),
                                    onPressed: () async {
                                      _searchController.text = search;
                                      _searchController.selection =
                                          TextSelection.fromPosition(
                                        TextPosition(
                                          offset: _searchController.text.length,
                                        ),
                                      );
                                      ref
                                          .read(
                                            jobSearchQueryProvider.notifier,
                                          )
                                          .setQuery(search);
                                      await _saveSearch(search);
                                    },
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            )),
          ),
          Expanded(
            child: jobsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(),
              ),
              error: (error, stackTrace) => DataLoadError(
                  error: error,
                  onRetry: () => ref.invalidate(jobSearchProvider(query))),
              data: (jobs) {
                if (jobs.isEmpty) {
                  return const Center(
                    child: Text('No jobs found. Try another search.'),
                  );
                }

                return ListView.builder(
                  itemCount: jobs.length,
                  itemBuilder: (context, index) {
                    final job = jobs[index];

                    return JobCard(
                      job: job,
                      onTap: () => context.push('/jobs/${job.id}'),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
