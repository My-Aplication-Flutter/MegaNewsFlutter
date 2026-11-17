import 'package:flutter/material.dart';
import '../../Models/provider_test_result.dart';
import '../../Models/health_status.dart';
import 'article_test_details.dart';

class ProviderTestCard extends StatelessWidget {
  const ProviderTestCard({super.key, required this.result});
  final ProviderTestResult result;
  @override
  Widget build(BuildContext context) {
    final color = result.status == HealthStatus.success
        ? Colors.green
        : result.status == HealthStatus.warning
            ? Colors.orange
            : Colors.red;
    return Card(
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 10),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
            side: BorderSide(
                color: Theme.of(context).dividerColor.withOpacity(.5))),
        child: ExpansionTile(
          leading: Icon(Icons.dns_outlined, color: color),
          title: Text(result.provider,
              style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(
              '${result.sectionKey}  ›  ${result.themeKey}  ·  Page ${result.page}\n${result.message}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis),
          trailing:
              Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(
                result.status == HealthStatus.success
                    ? Icons.check_circle
                    : result.status == HealthStatus.warning
                        ? Icons.warning_amber
                        : Icons.error,
                color: color),
            Text('${result.durationMs} ms',
                style: Theme.of(context).textTheme.labelSmall)
          ]),
          children: [
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Wrap(spacing: 14, children: [
                  Text('Trouvés : ${result.articlesFound}'),
                  Text('Testés : ${result.articlesTested}'),
                  Text('OK : ${result.passed}',
                      style: const TextStyle(color: Colors.green)),
                  Text('Alertes : ${result.warnings}',
                      style: const TextStyle(color: Colors.orange)),
                  Text('Échecs : ${result.failed}',
                      style: const TextStyle(color: Colors.red))
                ])),
            const Divider(height: 16),
            if (result.articles.isEmpty)
              const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Aucun détail article.'))
            else
              ...result.articles
                  .map((article) => ArticleTestDetails(article: article)),
          ],
        ));
  }
}
