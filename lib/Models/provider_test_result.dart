import 'article_test_result.dart';
import 'health_status.dart';

class ProviderTestResult {
  ProviderTestResult({
    required this.sectionKey,
    required this.themeKey,
    required this.provider,
    required this.page,
    required this.articlesFound,
    required this.articlesTested,
    required this.startedAt,
    required this.durationMs,
    required this.status,
    required this.message,
    this.articles = const [],
  });

  final String sectionKey;
  final String themeKey;
  final String provider;
  final int page;
  final int articlesFound;
  final int articlesTested;
  final DateTime startedAt;
  final int durationMs;
  final HealthStatus status;
  final String message;
  final List<ArticleTestResult> articles;

  int get passed => articles.where((e) => e.status == HealthStatus.success).length;
  int get warnings => articles.where((e) => e.status == HealthStatus.warning).length;
  int get failed => articles.where((e) => e.status == HealthStatus.failure).length;

  Map<String, dynamic> toJson() => {
    'sectionKey': sectionKey,
    'themeKey': themeKey,
    'provider': provider,
    'page': page,
    'articlesFound': articlesFound,
    'articlesTested': articlesTested,
    'startedAt': startedAt.toIso8601String(),
    'durationMs': durationMs,
    'status': status.name,
    'message': message,
    'articles': articles.map((e) => e.toJson()).toList(),
  };

  factory ProviderTestResult.fromJson(Map<String, dynamic> json) => ProviderTestResult(
    sectionKey: json['sectionKey']?.toString() ?? '',
    themeKey: json['themeKey']?.toString() ?? '',
    provider: json['provider']?.toString() ?? '',
    page: (json['page'] as num?)?.toInt() ?? 1,
    articlesFound: (json['articlesFound'] as num?)?.toInt() ?? 0,
    articlesTested: (json['articlesTested'] as num?)?.toInt() ?? 0,
    startedAt: DateTime.tryParse(json['startedAt']?.toString() ?? '') ?? DateTime.now(),
    durationMs: (json['durationMs'] as num?)?.toInt() ?? 0,
    status: HealthStatus.values.firstWhere((e) => e.name == json['status'], orElse: () => HealthStatus.warning),
    message: json['message']?.toString() ?? '',
    articles: (json['articles'] as List? ?? []).whereType<Map>().map((e) => ArticleTestResult.fromJson(Map<String, dynamic>.from(e))).toList(),
  );
}
