import 'dart:async';
import 'package:http/http.dart' as http;
import '../../Services/api_service.dart';
import '../../Models/Category.dart';
import '../../Models/article_test_result.dart';
import '../../Models/provider_test_result.dart';
import '../../Models/health_status.dart';

class ProviderHealthService {
  ProviderHealthService({http.Client? client})
      : _client = client ?? http.Client();
  final http.Client _client;
  static const requestTimeout = Duration(seconds: 18);
  static const requestDelay = Duration(milliseconds: 650);

  Future<List<Category>> loadThemes(String section) =>
      ApiService.fetchCategories(sectionKey: section);

  Future<List<dynamic>> loadProviders(String section, String theme) async =>
      await ApiService.fetchProvidersByTheme(
          sectionKey: section, themeKey: theme);

  Future<ProviderTestResult> testProvider({
    required String section,
    required String theme,
    required String provider,
    required int page,
    required bool Function() isCancelled,
  }) async {
    final started = DateTime.now();
    final stopwatch = Stopwatch()..start();
    final testedArticles = <ArticleTestResult>[];
    try {
      final rawList = await ApiService.fetchArticlesByProvider(
        sectionKey: section,
        themeKey: theme,
        provider: provider,
        currentPage: page,
      ).timeout(requestTimeout);
      final list = List<dynamic>.from(rawList);
      if (list.isEmpty) {
        stopwatch.stop();
        return ProviderTestResult(
            sectionKey: section,
            themeKey: theme,
            provider: provider,
            page: page,
            articlesFound: 0,
            articlesTested: 0,
            startedAt: started,
            durationMs: stopwatch.elapsedMilliseconds,
            status: HealthStatus.warning,
            message: 'Aucun article retourné pour cette page.');
      }

      for (final item in list) {
        if (isCancelled()) break;
        final map =
            item is Map ? Map<String, dynamic>.from(item) : <String, dynamic>{};
        final title =
            (map['titre'] ?? map['title'] ?? 'Article sans titre').toString();
        final url = (map['href'] ?? map['url'] ?? '').toString().trim();
        testedArticles.add(await testArticle(
            url: url, title: title, theme: theme, provider: provider));
        await Future.delayed(requestDelay);
      }
      stopwatch.stop();
      final failed =
          testedArticles.any((e) => e.status == HealthStatus.failure);
      final warned =
          testedArticles.any((e) => e.status == HealthStatus.warning);
      return ProviderTestResult(
          sectionKey: section,
          themeKey: theme,
          provider: provider,
          page: page,
          articlesFound: list.length,
          articlesTested: testedArticles.length,
          startedAt: started,
          durationMs: stopwatch.elapsedMilliseconds,
          status: failed
              ? HealthStatus.failure
              : warned
                  ? HealthStatus.warning
                  : HealthStatus.success,
          message: isCancelled()
              ? 'Test interrompu.'
              : 'Page $page : ${testedArticles.length}/${list.length} article(s) analysé(s).',
          articles: testedArticles);
    } catch (e) {
      stopwatch.stop();
      return ProviderTestResult(
          sectionKey: section,
          themeKey: theme,
          provider: provider,
          page: page,
          articlesFound: 0,
          articlesTested: testedArticles.length,
          startedAt: started,
          durationMs: stopwatch.elapsedMilliseconds,
          status: HealthStatus.failure,
          message: 'Échec récupération des articles : $e',
          articles: testedArticles);
    }
  }

  Future<ArticleTestResult> testArticle(
      {required String url,
      required String title,
      required String theme,
      required String provider}) async {
    final watch = Stopwatch()..start();
    if (url.isEmpty) return _invalid(title, url, 'URL absente.');
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !uri.hasScheme ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty) {
      return _invalid(title, url, 'URL invalide ou protocole non HTTP(S).');
    }

    int? statusCode;
    try {
      try {
        final head = await _client.head(uri).timeout(requestTimeout);
        statusCode = head.statusCode;
        // Certains serveurs refusent HEAD : dans ce cas on tente GET.
        if (head.statusCode == 405 ||
            head.statusCode == 403 ||
            head.statusCode == 501) {
          final getResponse = await _client.get(uri).timeout(requestTimeout);
          statusCode = getResponse.statusCode;
        }
      } catch (_) {
        final getResponse = await _client.get(uri).timeout(requestTimeout);
        statusCode = getResponse.statusCode;
      }
      if (statusCode! < 200 || statusCode! >= 400) {
        watch.stop();
        return ArticleTestResult(
            title: title,
            url: url,
            status: HealthStatus.failure,
            message: 'URL inaccessible (HTTP $statusCode).',
            httpStatus: statusCode,
            durationMs: watch.elapsedMilliseconds,
            hasTitle: title.trim().isNotEmpty,
            hasSubtitle: false,
            hasText: false,
            paragraphCount: 0,
            hasImage: false);
      }

      final details = await ApiService.fetchArticle(
              url: url, theme: theme, provider: provider)
          .timeout(requestTimeout);
      final dynamic encoded = (details as dynamic).toJson();
      final detailMap = encoded is Map
          ? Map<String, dynamic>.from(encoded)
          : <String, dynamic>{};
      final text = _findText(detailMap);
      final paragraphs = _countParagraphs(detailMap);
      final image = (detailMap['image'] ?? detailMap['image_url'] ?? '')
          .toString()
          .trim();
      final hasImage =
          image.isNotEmpty && (Uri.tryParse(image)?.hasScheme ?? false);
      final subtitle = (detailMap['subtitle'] ?? detailMap['description'] ?? '')
          .toString()
          .trim();
      final hasTitle = title.trim().isNotEmpty;
      final hasText = text.trim().length >= 40 || paragraphs > 0;
      final warnings = <String>[];
      if (!hasTitle) warnings.add('titre absent');
      if (subtitle.isEmpty) warnings.add('sous-titre/description absent');
      if (!hasText) warnings.add('contenu textuel insuffisant');
      if (!hasImage) warnings.add('image absente ou URL invalide');
      watch.stop();
      final status = !hasTitle || !hasText
          ? HealthStatus.failure
          : warnings.isNotEmpty
              ? HealthStatus.warning
              : HealthStatus.success;
      return ArticleTestResult(
          title: title,
          url: url,
          status: status,
          message: warnings.isEmpty
              ? 'URL et contenu valides.'
              : warnings.join(' · '),
          httpStatus: statusCode,
          durationMs: watch.elapsedMilliseconds,
          hasTitle: hasTitle,
          hasSubtitle: subtitle.isNotEmpty,
          hasText: hasText,
          paragraphCount: paragraphs,
          hasImage: hasImage);
    } catch (e) {
      watch.stop();
      return ArticleTestResult(
          title: title,
          url: url,
          status: HealthStatus.failure,
          message: 'Erreur HTTP ou scraping : $e',
          httpStatus: statusCode,
          durationMs: watch.elapsedMilliseconds,
          hasTitle: title.trim().isNotEmpty,
          hasSubtitle: false,
          hasText: false,
          paragraphCount: 0,
          hasImage: false);
    }
  }

  String _findText(dynamic value) {
    final buffer = StringBuffer();
    void walk(dynamic node) {
      if (node is Map) {
        for (final entry in node.entries) {
          final key = entry.key.toString().toLowerCase();
          if ([
            'text',
            'content',
            'description',
            'paragraph',
            'childrenDom',
            'body'
          ].contains(key)) {
            if (entry.value is String)
              buffer.write(' ${entry.value}');
            else
              walk(entry.value);
          } else if (entry.value is Map || entry.value is List) {
            walk(entry.value);
          }
        }
      } else if (node is List) {
        for (final item in node) {
          if (item is String)
            buffer.write(' $item');
          else
            walk(item);
        }
      }
    }

    walk(value);
    return buffer.toString();
  }

  int _countParagraphs(dynamic value) {
    var count = 0;
    void walk(dynamic node) {
      if (node is Map) {
        for (final entry in node.entries) {
          final key = entry.key.toString().toLowerCase();
          if (key == 'childrenDom' && entry.value is List)
            count += (entry.value as List).length;
          walk(entry.value);
        }
      } else if (node is List) {
        for (final item in node) {
          walk(item);
        }
      }
    }

    walk(value);
    return count;
  }

  ArticleTestResult _invalid(String title, String url, String message) =>
      ArticleTestResult(
          title: title,
          url: url,
          status: HealthStatus.failure,
          message: message,
          httpStatus: null,
          durationMs: 0,
          hasTitle: title.trim().isNotEmpty,
          hasSubtitle: false,
          hasText: false,
          paragraphCount: 0,
          hasImage: false);

  void dispose() => _client.close();
}
