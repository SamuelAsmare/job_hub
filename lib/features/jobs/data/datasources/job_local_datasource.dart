import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_constants.dart';
import '../../domain/models/job.dart';
import '../mappers/job_mapper.dart';
import '../sample_data/sample_jobs.dart';

class JobLocalDataSource {
  JobLocalDataSource({SharedPreferences? preferences})
      : _preferences = preferences;

  final SharedPreferences? _preferences;

  static const _cacheKey = 'job_hub_jobs_cache';

  Future<SharedPreferences> get _prefs async =>
      _preferences ?? await SharedPreferences.getInstance();

  Future<List<Job>> getJobs() async {
    final preferences = await _prefs;
    final cachedJson = preferences.getString(_cacheKey);

    if (cachedJson == null) {
      return List.unmodifiable(sampleJobs);
    }

    try {
      final decoded = jsonDecode(cachedJson) as List<dynamic>;
      return decoded
          .map(
            (item) => JobMapper.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList();
    } catch (_) {
      return List.unmodifiable(sampleJobs);
    }
  }

  Future<void> saveJobs(List<Job> jobs) async {
    final preferences = await _prefs;
    final encoded = jsonEncode(jobs.map(JobMapper.toJson).toList());
    await preferences.setString(_cacheKey, encoded);
  }

  Future<Job?> getJobById(String jobId) async {
    final jobs = await getJobs();

    for (final job in jobs) {
      if (job.id == jobId) return job;
    }

    return null;
  }

  Future<List<Job>> searchJobs(String query) async {
    final normalizedQuery = query.trim().toLowerCase();
    final jobs = await getJobs();

    if (normalizedQuery.isEmpty) return jobs;

    return jobs.where((job) {
      return job.title.toLowerCase().contains(normalizedQuery) ||
          job.companyName.toLowerCase().contains(normalizedQuery) ||
          job.location.toLowerCase().contains(normalizedQuery) ||
          job.description.toLowerCase().contains(normalizedQuery);
    }).toList();
  }

  Future<List<Job>> getJobsByEmployer(String employerId) async {
    final jobs = await getJobs();
    return jobs.where((job) => job.employerId == employerId).toList();
  }

  Future<void> saveRecentSearch(String query) async {
    final normalizedQuery = query.trim();
    if (normalizedQuery.isEmpty) return;

    final preferences = await _prefs;
    final searches =
        preferences.getStringList(AppConstants.keyRecentSearches) ?? [];

    searches.removeWhere(
      (item) => item.toLowerCase() == normalizedQuery.toLowerCase(),
    );
    searches.insert(0, normalizedQuery);

    await preferences.setStringList(
      AppConstants.keyRecentSearches,
      searches.take(10).toList(),
    );
  }

  Future<List<String>> getRecentSearches() async {
    final preferences = await _prefs;
    return preferences.getStringList(AppConstants.keyRecentSearches) ?? [];
  }

  Future<void> clearRecentSearches() async {
    final preferences = await _prefs;
    await preferences.remove(AppConstants.keyRecentSearches);
  }
}
