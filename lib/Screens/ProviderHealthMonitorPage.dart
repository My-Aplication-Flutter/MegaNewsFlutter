// https://chatgpt.com/c/6afb5a33-bc24-83eb-8fdd-64aed9535db6
// https://chatgpt.com/c/6afc0f93-5b68-83eb-b652-23dac5068dd4
// https://gemini.google.com/app/72691a7501a821c0
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../Models/provider_test_result.dart';
import '../Models/health_status.dart';
import '../Models/scraping_test_report.dart';
import '../Services/provider_health_service.dart';
import '../Services/report_history_service.dart';
import '../Widgets/health_progress_card.dart';
import '../Widgets/health_summary_cards.dart';
import '../Widgets/provider_test_card.dart';
import 'latest_report_detail_page.dart';

class ProviderHealthMonitorPage extends StatefulWidget {
  const ProviderHealthMonitorPage({super.key});
  @override
  State<ProviderHealthMonitorPage> createState() =>
      _ProviderHealthMonitorPageState();
}

class _ProviderHealthMonitorPageState extends State<ProviderHealthMonitorPage> {
  // Garder cette liste synchronisée avec les sections utilisées dans l'application.
  static const List<Map<String, String>> _sections = [
    {'key': 'informatique', 'label': 'INFORMATIQUE'},
    {'key': 'science', 'label': 'SCIENCE'},
    {'key': 'criminalite', 'label': 'CRIMINALITÉ'},
    {'key': 'crypto_monnaie', 'label': 'CRYPTO MONNAIE'},
    {'key': 'News-Arabic', 'label': 'أخبار و مقالات'},
  ];

  final ProviderHealthService _healthService = ProviderHealthService();
  final ReportHistoryService _historyService = ReportHistoryService();
  final List<ProviderTestResult> _results = [];
  List<ScrapingTestReport> _history = [];

  bool _running = false;
  bool _cancelRequested = false;
  bool _loadingHistory = true;
  int _processed = 0;
  int _total = 0;
  int _pageCount = 2; // Configuration demandée : 2 pages par provider.
  String _status = 'Prêt à lancer le diagnostic de toutes les sections.';
  String _filter = 'all';
  DateTime? _startedAt;
  ScrapingTestReport? _lastReport;

  double get _progress =>
      _total == 0 ? 0 : (_processed / _total).clamp(0.0, 1.0).toDouble();
  int get _passed => _results.fold(0, (s, e) => s + e.passed);
  int get _warnings => _results.fold(0, (s, e) => s + e.warnings);
  int get _failed => _results.fold(0, (s, e) => s + e.failed);
  int get _articles => _results.fold(0, (s, e) => s + e.articlesTested);
  double get _score =>
      _articles == 0 ? 0 : (_passed + _warnings * .5) / _articles * 100;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final values = await _historyService.loadReports();
    if (!mounted) return;
    setState(() {
      _history = values;
      _loadingHistory = false;
    });
  }

  Future<void> _startTests() async {
    if (_running) return;
    setState(() {
      _running = true;
      _cancelRequested = false;
      _results.clear();
      _processed = 0;
      _total = 0;
      _startedAt = DateTime.now();
      _lastReport = null;
      _status = 'Découverte des sections, thèmes et providers…';
    });

    final tasks =
        <({String section, String theme, String provider, int page})>[];
    // Phase 1 : découverte dynamique de toute la matrice section > thème > provider.
    for (final section in _sections) {
      if (_cancelRequested) break;
      final sectionKey = section['key']!;
      if (mounted)
        setState(() => _status = 'Chargement des thèmes : ${section['label']}');
      try {
        final themes = await _healthService
            .loadThemes(sectionKey)
            .timeout(const Duration(seconds: 20));
        for (final theme in themes) {
          if (_cancelRequested) break;
          final themeKey = theme.key.toString();
          try {
            final providers = await _healthService
                .loadProviders(sectionKey, themeKey)
                .timeout(const Duration(seconds: 20));
            for (final rawProvider in providers) {
              final provider = rawProvider is Map
                  ? (rawProvider['host'] ??
                          rawProvider['provider'] ??
                          rawProvider['name'] ??
                          '')
                      .toString()
                      .trim()
                  : rawProvider.toString().trim();
              if (provider.isEmpty) continue;
              for (var page = 1; page <= _pageCount; page++) {
                tasks.add((
                  section: sectionKey,
                  theme: themeKey,
                  provider: provider,
                  page: page
                ));
              }
            }
          } catch (e) {
            _results.add(ProviderTestResult(
                sectionKey: sectionKey,
                themeKey: themeKey,
                provider: 'Chargement providers',
                page: 1,
                articlesFound: 0,
                articlesTested: 0,
                startedAt: DateTime.now(),
                durationMs: 0,
                status: HealthStatus.failure,
                message: 'Impossible de charger les providers : $e'));
          }
        }
      } catch (e) {
        _results.add(ProviderTestResult(
            sectionKey: sectionKey,
            themeKey: '-',
            provider: 'Chargement thèmes',
            page: 1,
            articlesFound: 0,
            articlesTested: 0,
            startedAt: DateTime.now(),
            durationMs: 0,
            status: HealthStatus.failure,
            message: 'Impossible de charger les thèmes : $e'));
      }
      if (mounted) setState(() {});
    }

    _total = tasks.length;
    if (mounted)
      setState(() => _status = tasks.isEmpty
          ? 'Aucun provider à tester.'
          : '${tasks.length} pages de providers à tester.');

    // Phase 2 : tests séquentiels, pour limiter la charge sur le backend et les sites.
    for (final task in tasks) {
      if (_cancelRequested) break;
      if (mounted)
        setState(() => _status =
            '${task.section} / ${task.theme} / ${task.provider} — page ${task.page}');
      final result = await _healthService.testProvider(
        section: task.section,
        theme: task.theme,
        provider: task.provider,
        page: task.page,
        isCancelled: () => _cancelRequested,
      );
      _results.add(result);
      _processed++;
      if (mounted) setState(() {});
    }

    final now = DateTime.now();
    final report = ScrapingTestReport(
      id: now.microsecondsSinceEpoch.toString(),
      startedAt: _startedAt ?? now,
      finishedAt: now,
      results: List<ProviderTestResult>.from(_results),
      cancelled: _cancelRequested,
    );
    await _historyService.saveReport(report);
    await _loadHistory();
    if (!mounted) return;
    setState(() {
      _lastReport = report;
      _running = false;
      _status = _cancelRequested
          ? 'Diagnostic interrompu. Rapport partiel sauvegardé.'
          : 'Diagnostic terminé. Rapport sauvegardé localement.';
    });
  }

  void _cancelTests() {
    setState(() {
      _cancelRequested = true;
      _status = 'Arrêt demandé : fin de la requête en cours…';
    });
  }

  Future<void> _copyReport() async {
    final report = _lastReport;
    if (report == null) return;
    await Clipboard.setData(ClipboardData(
        text: const JsonEncoder.withIndent('  ').convert(report.toJson())));
    if (mounted)
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Rapport JSON copié.')));
  }

  Future<void> _clearHistory() async {
    final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text('Effacer l’historique ?'),
              content: const Text(
                  'Les rapports locaux enregistrés seront supprimés.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Annuler')),
                FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Effacer'))
              ],
            ));
    if (confirm != true) return;
    await _historyService.clear();
    await _loadHistory();
  }

  List<ProviderTestResult> get _visibleResults => _results.where((result) {
        if (_filter == 'success') return result.status == HealthStatus.success;
        if (_filter == 'warning') return result.status == HealthStatus.warning;
        if (_filter == 'failure') return result.status == HealthStatus.failure;
        return true;
      }).toList();

  @override
  void dispose() {
    _healthService.dispose();
    super.dispose();
  }

  // Fonction de navigation vers la page LatestReportDetailPage
  void _openLatestReportDetail() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const LatestReportDetailPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Provider Health Monitor'),
        actions: [
          IconButton(
            tooltip: 'Voir la dernière sauvegarde filtrée',
            icon: const Icon(Icons.saved_search_rounded),
            onPressed: () {
              // Décommentez la ligne ci-dessous une fois le fichier lié :
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const LatestReportDetailPage()));
            },
          ),
          IconButton(
              tooltip: 'Copier le rapport JSON',
              onPressed: _lastReport == null ? null : _copyReport,
              icon: const Icon(Icons.copy_all_outlined)),
          if (_history.isNotEmpty)
            IconButton(
                tooltip: 'Effacer l’historique',
                onPressed: _running ? null : _clearHistory,
                icon: const Icon(Icons.delete_outline)),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
          child: CustomScrollView(slivers: [
        SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            sliver: SliverList(
                delegate: SliverChildListDelegate([
              _buildIntro(theme),
              const SizedBox(height: 14),
              HealthSummaryCards(
                  providers: _results
                      .map((e) => '${e.sectionKey}|${e.themeKey}|${e.provider}')
                      .toSet()
                      .length,
                  articles: _articles,
                  passed: _passed,
                  warnings: _warnings,
                  failed: _failed,
                  score: _score),
              const SizedBox(height: 12),
              HealthProgressCard(
                  running: _running,
                  progress: _progress,
                  status: _status,
                  processed: _processed,
                  total: _total),
              const SizedBox(height: 12),
              _buildConfiguration(theme),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(
                    child: Text('Résultats détaillés',
                        style: theme.textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800))),
                DropdownButton<String>(
                    value: _filter,
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(value: 'all', child: Text('Tous')),
                      DropdownMenuItem(
                          value: 'success', child: Text('Réussites')),
                      DropdownMenuItem(
                          value: 'warning', child: Text('Alertes')),
                      DropdownMenuItem(value: 'failure', child: Text('Échecs'))
                    ],
                    onChanged: (v) => setState(() => _filter = v ?? 'all')),
              ]),
              const SizedBox(height: 8),
              if (_visibleResults.isEmpty)
                _emptyResults(theme)
              else
                ..._visibleResults
                    .map((result) => ProviderTestCard(result: result)),
              const SizedBox(height: 16),
              _buildHistory(theme),
            ]))),
      ])),
    );
  }

  Widget _buildIntro(ThemeData theme) => Card(
      elevation: 0,
      color: theme.colorScheme.primaryContainer.withOpacity(.55),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
          padding: const EdgeInsets.all(17),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(Icons.health_and_safety_outlined,
                  color: theme.colorScheme.primary, size: 27),
              const SizedBox(width: 10),
              const Expanded(
                  child: Text('Diagnostic automatisé des sources',
                      style:
                          TextStyle(fontWeight: FontWeight.w800, fontSize: 17)))
            ]),
            const SizedBox(height: 8),
            Text(
                'Parcours dynamique : sections → thèmes → providers → URLs → contenu réel des articles.',
                style: theme.textTheme.bodyMedium),
            const SizedBox(height: 12),
            Wrap(spacing: 7, runSpacing: 7, children: const [
              _ConfigChip(
                  icon: Icons.all_inclusive, label: 'Toutes les sections'),
              _ConfigChip(
                  icon: Icons.layers_outlined, label: 'Tous les thèmes'),
              _ConfigChip(icon: Icons.public, label: 'Tous les providers'),
              _ConfigChip(
                  icon: Icons.auto_awesome, label: '2 pages / provider'),
              _ConfigChip(icon: Icons.phone_android, label: 'Historique local')
            ]),
          ])));

  Widget _buildConfiguration(ThemeData theme) => Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: theme.dividerColor.withOpacity(.5))),
      child: Padding(
          padding: const EdgeInsets.all(15),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Configuration du diagnostic',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 10),
            Row(children: [
              const Icon(Icons.article_outlined, size: 19),
              const SizedBox(width: 9),
              const Expanded(child: Text('Pages à analyser par provider')),
              DropdownButton<int>(
                  value: _pageCount,
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('1 page')),
                    DropdownMenuItem(value: 2, child: Text('2 pages')),
                    DropdownMenuItem(value: 5, child: Text('5 pages')),
                    DropdownMenuItem(value: 10, child: Text('10 pages'))
                  ],
                  onChanged: _running
                      ? null
                      : (v) => setState(() => _pageCount = v ?? 2))
            ]),
            const SizedBox(height: 5),
            Text(
                'Les tests sont exécutés séquentiellement avec une courte pause entre les articles. Les images ne sont pas téléchargées et aucun article n’est ajouté à offline_articles.',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 14),
            SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _running ? _cancelTests : _startTests,
                  icon: Icon(_running
                      ? Icons.stop_circle_outlined
                      : Icons.play_arrow_rounded),
                  label: Text(_running
                      ? 'Arrêter le diagnostic'
                      : 'Lancer tous les tests'),
                  style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14)),
                )),
          ])));

  Widget _emptyResults(ThemeData theme) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest.withOpacity(.35),
          borderRadius: BorderRadius.circular(16)),
      child: Column(children: [
        Icon(Icons.radar, size: 35, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(height: 8),
        Text(
            _running
                ? 'Découverte des sources…'
                : 'Aucun résultat pour ce filtre.',
            style: theme.textTheme.bodyMedium),
        const SizedBox(height: 4),
        Text(
            'Lance le diagnostic pour analyser les URLs et le contenu des articles.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall)
      ]));

  Widget _buildHistory(ThemeData theme) => Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
          padding: const EdgeInsets.all(15),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.history),
              const SizedBox(width: 9),
              const Expanded(
                  child: Text('Historique local',
                      style: TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 16))),
              Text('${_history.length}/30', style: theme.textTheme.labelMedium)
            ]),
            const SizedBox(height: 8),
            if (_loadingHistory)
              const LinearProgressIndicator()
            else if (_history.isEmpty)
              Text('Aucun rapport enregistré pour le moment.',
                  style: theme.textTheme.bodySmall)
            else
              ..._history.take(5).map((report) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: Icon(
                        report.cancelled
                            ? Icons.pause_circle_outline
                            : Icons.task_alt,
                        color: report.cancelled ? Colors.orange : Colors.green),
                    title: Text(
                        '${report.startedAt.toLocal()}'.split('.').first,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(
                        '${report.providersTested} résultats providers · ${report.articlesTested} articles · ${report.failed} échecs'),
                    trailing: Text('${report.score.toStringAsFixed(0)}%',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    onTap: () => _showHistoryReport(report),
                  )),
          ])));

  void _showHistoryReport(ScrapingTestReport report) {
    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (context) => SafeArea(
                child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Rapport ${report.id}',
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 12),
                    Text('Début : ${report.startedAt.toLocal()}'),
                    Text('Fin : ${report.finishedAt.toLocal()}'),
                    Text('Providers : ${report.providersTested}'),
                    Text('Articles : ${report.articlesTested}'),
                    Text(
                        'Réussites : ${report.passed} · Alertes : ${report.warnings} · Échecs : ${report.failed}'),
                    Text('Score : ${report.score.toStringAsFixed(1)}%'),
                    const SizedBox(height: 14),
                    SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                            onPressed: () async {
                              await Clipboard.setData(ClipboardData(
                                  text: const JsonEncoder.withIndent('  ')
                                      .convert(report.toJson())));
                              if (context.mounted) Navigator.pop(context);
                              if (mounted)
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                    const SnackBar(
                                        content: Text('Rapport JSON copié.')));
                            },
                            icon: const Icon(Icons.copy),
                            label: const Text('Copier ce rapport JSON'))),
                  ]),
            )));
  }
}

class _ConfigChip extends StatelessWidget {
  const _ConfigChip({required this.icon, required this.label});
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface.withOpacity(.65),
          borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14),
        const SizedBox(width: 5),
        Text(label,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600))
      ]));
}
