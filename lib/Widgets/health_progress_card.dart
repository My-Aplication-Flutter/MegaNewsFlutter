import 'package:flutter/material.dart';

class HealthProgressCard extends StatelessWidget {
  const HealthProgressCard({super.key, required this.running, required this.progress, required this.status, required this.processed, required this.total});
  final bool running; final double progress; final String status; final int processed, total;
  @override Widget build(BuildContext context) => Card(
    elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [const Icon(Icons.track_changes), const SizedBox(width: 9), const Expanded(child: Text('Progression des tests', style: TextStyle(fontWeight: FontWeight.w700))), Text('${(progress * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.bold))]),
      const SizedBox(height: 13), LinearProgressIndicator(value: running && total == 0 ? null : progress, minHeight: 8, borderRadius: BorderRadius.circular(10)),
      const SizedBox(height: 10), Text(total == 0 ? status : '$processed / $total étapes traitées', style: Theme.of(context).textTheme.bodySmall),
      if (status.isNotEmpty) ...[const SizedBox(height: 5), Text(status, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant))],
    ])));
}
