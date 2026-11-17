import 'health_status.dart';

class ArticleTestResult {
  ArticleTestResult({
    required this.title,
    required this.url,
    required this.status,
    required this.message,
    required this.httpStatus,
    required this.durationMs,
    required this.hasTitle,
    required this.hasSubtitle,
    required this.hasText,
    required this.paragraphCount,
    required this.hasImage,
  });

  final String title;
  final String url;
  final HealthStatus status;
  final String message;
  final int? httpStatus;
  final int durationMs;
  final bool hasTitle;
  final bool hasSubtitle;
  final bool hasText;
  final int paragraphCount;
  final bool hasImage;

  Map<String, dynamic> toJson() => {
    'title': title, 'url': url, 'status': status.name, 'message': message,
    'httpStatus': httpStatus, 'durationMs': durationMs,
    'hasTitle': hasTitle, 'hasSubtitle': hasSubtitle, 'hasText': hasText,
    'paragraphCount': paragraphCount, 'hasImage': hasImage,
  };

  factory ArticleTestResult.fromJson(Map<String, dynamic> json) => ArticleTestResult(
    title: json['title']?.toString() ?? '',
    url: json['url']?.toString() ?? '',
    status: HealthStatus.values.firstWhere((e) => e.name == json['status'], orElse: () => HealthStatus.warning),
    message: json['message']?.toString() ?? '',
    httpStatus: (json['httpStatus'] as num?)?.toInt(),
    durationMs: (json['durationMs'] as num?)?.toInt() ?? 0,
    hasTitle: json['hasTitle'] == true,
    hasSubtitle: json['hasSubtitle'] == true,
    hasText: json['hasText'] == true,
    paragraphCount: (json['paragraphCount'] as num?)?.toInt() ?? 0,
    hasImage: json['hasImage'] == true,
  );
}
