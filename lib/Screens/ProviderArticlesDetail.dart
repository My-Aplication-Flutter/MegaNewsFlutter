import 'package:flutter/material.dart';
import '../Models/provider_test_result.dart';
import '../Models/article_test_result.dart';
import '../Models/health_status.dart';

class ProviderArticlesDetailPage extends StatelessWidget {
  const ProviderArticlesDetailPage({super.key, required this.providerResult});

  final ProviderTestResult providerResult;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(providerResult.provider),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // En-tête résumé du provider
          Card(
            color: theme.colorScheme.primaryContainer.withOpacity(0.4),
            elevation: 0,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Section : ${providerResult.sectionKey}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text('Thème : ${providerResult.themeKey}'),
                  Text('Page analysée : ${providerResult.page}'),
                  const Divider(height: 16),
                  Text('Message : ${providerResult.message}'),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _badge('Trouvés', '${providerResult.articlesFound}',
                          Colors.blue),
                      _badge('Testés', '${providerResult.articlesTested}',
                          Colors.purple),
                      _badge('Réussites', '${providerResult.passed}',
                          Colors.green),
                      _badge('Échecs', '${providerResult.failed}', Colors.red),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Détail des articles (${providerResult.articles.length})',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (providerResult.articles.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24.0),
              child:
                  Center(child: Text('Aucun article enregistré pour ce test.')),
            )
          else
            ...providerResult.articles
                .map((article) => _buildArticleCard(theme, article)),
        ],
      ),
    );
  }

  Widget _badge(String label, String value, Color color) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(
                fontWeight: FontWeight.bold, fontSize: 16, color: color)),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }

  Widget _buildArticleCard(ThemeData theme, ArticleTestResult article) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  article.status == HealthStatus.success
                      ? Icons.check_circle_outline
                      : article.status == HealthStatus.warning
                          ? Icons.warning_amber_rounded
                          : Icons.cancel_outlined,
                  color: article.status == HealthStatus.success
                      ? Colors.green
                      : article.status == HealthStatus.warning
                          ? Colors.orange
                          : Colors.red,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    article.title.isNotEmpty
                        ? article.title
                        : 'Article sans titre',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                if (article.httpStatus != int.parse('200') &&
                    article.httpStatus !=
                        null) // Ajustement optionnel du code HTTP
                  Chip(
                    label: Text('HTTP ${article.httpStatus}'),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              article.url,
              style: TextStyle(fontSize: 12, color: theme.colorScheme.primary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                _miniChip('Titre', article.hasTitle),
                _miniChip('Sous-titre', article.hasSubtitle),
                _miniChip(
                    'Texte (${article.paragraphCount}p)', article.hasText),
                _miniChip('Image', article.hasImage),
              ],
            ),
            if (article.message.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                article.message,
                style: TextStyle(
                    fontSize: 11, color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _miniChip(String label, bool isValid) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: isValid
            ? Colors.green.withOpacity(0.1)
            : Colors.red.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        '$label: ${isValid ? '✔' : '✘'}',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: isValid ? Colors.green.shade700 : Colors.red.shade700,
        ),
      ),
    );
  }
}
