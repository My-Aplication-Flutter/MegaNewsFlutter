import 'provider_test_result.dart';
import 'health_status.dart';

class ScrapingTestReport {
  ScrapingTestReport({required this.id, required this.startedAt, required this.finishedAt, required this.results, required this.cancelled});
  final String id;
  final DateTime startedAt;
  final DateTime finishedAt;
  final List<ProviderTestResult> results;
  final bool cancelled;

  int get providersTested => results.length;
  int get articlesTested => results.fold(0, (s, e) => s + e.articlesTested);
  int get passed => results.fold(0, (s, e) => s + e.passed);
  int get warnings => results.fold(0, (s, e) => s + e.warnings);
  int get failed => results.fold(0, (s, e) => s + e.failed);
  int get providerFailures => results.where((e) => e.status == HealthStatus.failure).length;
  double get score => articlesTested == 0 ? 0 : (passed + warnings * .5) / articlesTested * 100;

  Map<String, dynamic> toJson() => {
    'id': id, 'startedAt': startedAt.toIso8601String(), 'finishedAt': finishedAt.toIso8601String(),
    'cancelled': cancelled, 'results': results.map((e) => e.toJson()).toList(),
    'summary': {'providersTested': providersTested, 'articlesTested': articlesTested, 'passed': passed, 'warnings': warnings, 'failed': failed, 'score': score},
  };

  factory ScrapingTestReport.fromJson(Map<String, dynamic> json) => ScrapingTestReport(
    id: json['id']?.toString() ?? '',
    startedAt: DateTime.tryParse(json['startedAt']?.toString() ?? '') ?? DateTime.now(),
    finishedAt: DateTime.tryParse(json['finishedAt']?.toString() ?? '') ?? DateTime.now(),
    cancelled: json['cancelled'] == true,
    results: (json['results'] as List? ?? []).whereType<Map>().map((e) => ProviderTestResult.fromJson(Map<String, dynamic>.from(e))).toList(),
  );
}
