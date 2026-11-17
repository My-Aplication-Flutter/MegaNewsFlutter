import 'package:flutter/material.dart';

class HealthSummaryCards extends StatelessWidget {
  const HealthSummaryCards({super.key, required this.providers, required this.articles, required this.passed, required this.warnings, required this.failed, required this.score});
  final int providers, articles, passed, warnings, failed;
  final double score;

  @override
  Widget build(BuildContext context) {
    final items = [
      _Metric('Providers testés', '$providers', Icons.hub_outlined, Colors.blue),
      _Metric('URLs / articles', '$articles', Icons.link, Colors.indigo),
      _Metric('Réussites', '$passed', Icons.check_circle_outline, Colors.green),
      _Metric('Avertissements', '$warnings', Icons.warning_amber, Colors.orange),
      _Metric('Échecs', '$failed', Icons.error_outline, Colors.red),
      _Metric('Score santé', '${score.toStringAsFixed(0)}%', Icons.monitor_heart_outlined, Colors.teal),
    ];
    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      final count = width >= 900 ? 3 : width >= 560 ? 3 : 2;
      return GridView.builder(
        shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length, gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: count, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: width < 380 ? 1.7 : 2.15),
        itemBuilder: (_, i) => _MetricCard(metric: items[i]),
      );
    });
  }
}

class _Metric { const _Metric(this.label, this.value, this.icon, this.color); final String label, value; final IconData icon; final Color color; }
class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.metric}); final _Metric metric;
  @override Widget build(BuildContext context) => Card(
    elevation: 0, color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(.55),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    child: Padding(padding: const EdgeInsets.all(13), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Icon(metric.icon, color: metric.color, size: 21),
      Text(metric.value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
      Text(metric.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
    ])));
}
