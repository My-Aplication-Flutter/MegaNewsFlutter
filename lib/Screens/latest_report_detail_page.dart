import 'package:flutter/material.dart';
import '../Models/scraping_test_report.dart';
import '../Models/provider_test_result.dart';
import '../Models/health_status.dart';
import '../Services/report_history_service.dart';
import 'ProviderArticlesDetail.dart';

class LatestReportDetailPage extends StatefulWidget {
  const LatestReportDetailPage({super.key});

  @override
  State<LatestReportDetailPage> createState() => _LatestReportDetailPageState();
}

class _LatestReportDetailPageState extends State<LatestReportDetailPage> {
  final ReportHistoryService _historyService = ReportHistoryService();

  bool _loading = true;
  ScrapingTestReport? _latestReport;

  // Filtres
  String? _selectedSection;
  String? _selectedTheme;
  String? _selectedProvider;
  HealthStatus? _selectedStatus;

  @override
  void initState() {
    super.initState();
    _loadLatestReport();
  }

  Future<void> _loadLatestReport() async {
    final reports = await _historyService.loadReports();
    if (!mounted) return;
    setState(() {
      _latestReport = reports.isNotEmpty ? reports.first : null;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dernière sauvegarde & Détails'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
            onPressed: _loadLatestReport,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _latestReport == null
              ? _buildEmptyState(theme)
              : Column(
                  children: [
                    _buildReportHeader(theme, _latestReport!),
                    _buildFiltersBar(theme, _latestReport!),
                    const Divider(height: 1),
                    Expanded(
                      child: _buildFilteredResultsList(theme, _latestReport!),
                    ),
                  ],
                ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history_toggle_off,
                size: 64, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            const Text(
              'Aucune sauvegarde trouvée',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Lancez un diagnostic depuis le moniteur pour enregistrer un premier rapport.',
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportHeader(ThemeData theme, ScrapingTestReport report) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.4),
      child: Row(
        children: [
          Icon(
            report.cancelled
                ? Icons.warning_amber_rounded
                : Icons.verified_outlined,
            color: report.cancelled ? Colors.orange : Colors.green,
            size: 32,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rapport du ${report.startedAt.toLocal().toString().split('.').first}',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  'Score global : ${report.score.toStringAsFixed(1)}% · ${report.articlesTested} articles testés',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltersBar(ThemeData theme, ScrapingTestReport report) {
    // Extraire les listes uniques pour alimenter les filtres dynamiquement
    final sections = report.results.map((e) => e.sectionKey).toSet().toList()
      ..sort();
    final themes = report.results
        .where(
            (e) => _selectedSection == null || e.sectionKey == _selectedSection)
        .map((e) => e.themeKey)
        .toSet()
        .toList()
      ..sort();
    final providers = report.results
        .where((e) =>
            (_selectedSection == null || e.sectionKey == _selectedSection) &&
            (_selectedTheme == null || e.themeKey == _selectedTheme))
        .map((e) => e.provider)
        .toSet()
        .toList()
      ..sort();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Filtres de recherche',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                // Filtre Section
                _buildDropdownFilter<String>(
                  label: 'Section',
                  value: _selectedSection,
                  items: sections,
                  onChanged: (val) {
                    setState(() {
                      _selectedSection = val;
                      _selectedTheme = null; // Reset dépendance
                      _selectedProvider = null;
                    });
                  },
                ),
                const SizedBox(width: 8),
                // Filtre Thème
                _buildDropdownFilter<String>(
                  label: 'Thème',
                  value: _selectedTheme,
                  items: themes,
                  onChanged: (val) {
                    setState(() {
                      _selectedTheme = val;
                      _selectedProvider = null; // Reset dépendance
                    });
                  },
                ),
                const SizedBox(width: 8),
                // Filtre Provider
                _buildDropdownFilter<String>(
                  label: 'Provider',
                  value: _selectedProvider,
                  items: providers,
                  onChanged: (val) => setState(() => _selectedProvider = val),
                ),
                const SizedBox(width: 8),
                // Filtre Statut HealthStatus
                DropdownButton<HealthStatus?>(
                  hint: const Text('Statut'),
                  value: _selectedStatus,
                  items: [
                    const DropdownMenuItem(
                        value: null, child: Text('Tous statuts')),
                    ...HealthStatus.values.map(
                        (s) => DropdownMenuItem(value: s, child: Text(s.name))),
                  ],
                  onChanged: (val) => setState(() => _selectedStatus = val),
                ),
                if (_selectedSection != null ||
                    _selectedTheme != null ||
                    _selectedProvider != null ||
                    _selectedStatus != null) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.clear_all),
                    tooltip: 'Réinitialiser les filtres',
                    onPressed: () => setState(() {
                      _selectedSection = null;
                      _selectedTheme = null;
                      _selectedProvider = null;
                      _selectedStatus = null;
                    }),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownFilter<T>({
    required String label,
    required T? value,
    required List<T> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T?>(
          hint: Text(label, style: const TextStyle(fontSize: 13)),
          value: value,
          isDense: true,
          items: [
            DropdownMenuItem<T?>(
                value: null,
                child: Text('Tous les ${label.toLowerCase()}s',
                    style: const TextStyle(fontSize: 13))),
            ...items.map((item) => DropdownMenuItem<T?>(
                  value: item,
                  child: Text(item.toString(),
                      style: const TextStyle(fontSize: 13)),
                )),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildFilteredResultsList(ThemeData theme, ScrapingTestReport report) {
    final filteredResults = report.results.where((result) {
      if (_selectedSection != null && result.sectionKey != _selectedSection)
        return false;
      if (_selectedTheme != null && result.themeKey != _selectedTheme)
        return false;
      if (_selectedProvider != null && result.provider != _selectedProvider)
        return false;
      if (_selectedStatus != null && result.status != _selectedStatus)
        return false;
      return true;
    }).toList();

    if (filteredResults.isEmpty) {
      return const Center(
        child: Text('Aucun résultat ne correspond aux filtres sélectionnés.'),
      );
    }

    return ListView.builder(
      itemCount: filteredResults.length,
      padding: const EdgeInsets.all(16),
      itemBuilder: (context, index) {
        final result = filteredResults[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: Icon(
              _getStatusIcon(result.status),
              color: _getStatusColor(result.status),
            ),
            title: Text(
              result.provider,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                    'Section : ${result.sectionKey} · Thème : ${result.themeKey} (Page ${result.page})'),
                Text(
                    'Articles testés : ${result.articlesTested} · Échecs : ${result.failed}'),
              ],
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              // Navigation vers l'écran de détail des tests d'articles pour ce provider
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      ProviderArticlesDetailPage(providerResult: result),
                ),
              );
            },
          ),
        );
      },
    );
  }

  IconData _getStatusIcon(HealthStatus status) {
    switch (status) {
      case HealthStatus.success:
        return Icons.check_circle;
      case HealthStatus.warning:
        return Icons.warning;
      case HealthStatus.failure:
        return Icons.error;
    }
  }

  Color _getStatusColor(HealthStatus status) {
    switch (status) {
      case HealthStatus.success:
        return Colors.green;
      case HealthStatus.warning:
        return Colors.orange;
      case HealthStatus.failure:
        return Colors.red;
    }
  }
}
