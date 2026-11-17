import 'package:flutter/material.dart';
import '../../Models/article_test_result.dart';
import '../../Models/provider_test_result.dart';
import '../../Models/health_status.dart';

class ArticleTestDetails extends StatelessWidget {
  const ArticleTestDetails({super.key, required this.article});
  final ArticleTestResult article;
  @override
  Widget build(BuildContext context) {
    final color = article.status == HealthStatus.success
        ? Colors.green
        : article.status == HealthStatus.warning
            ? Colors.orange
            : Colors.red;
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.only(left: 12, right: 8),
      leading: Icon(
          article.status == HealthStatus.success
              ? Icons.check_circle
              : article.status == HealthStatus.warning
                  ? Icons.warning_amber
                  : Icons.cancel,
          color: color),
      title: Text(article.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(article.url, maxLines: 1, overflow: TextOverflow.ellipsis),
        Text(
            '${article.message} · HTTP ${article.httpStatus ?? '—'} · ${article.durationMs} ms',
            maxLines: 2,
            overflow: TextOverflow.ellipsis),
        Wrap(spacing: 10, runSpacing: 3, children: [
          _flag('Titre', article.hasTitle),
          _flag('Texte', article.hasText),
          _flag('Description', article.hasSubtitle),
          _flag('Image', article.hasImage),
          Text('${article.paragraphCount} blocs',
              style: Theme.of(context).textTheme.labelSmall),
        ]),
      ]),
    );
  }

  Widget _flag(String label, bool value) => Text('$label ${value ? '✓' : '–'}',
      style:
          TextStyle(fontSize: 11, color: value ? Colors.green : Colors.grey));
}
