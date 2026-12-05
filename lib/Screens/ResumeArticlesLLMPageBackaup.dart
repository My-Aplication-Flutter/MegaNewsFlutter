import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../menu.dart';

class ResumesArticlesLlmPage extends StatefulWidget {
  const ResumesArticlesLlmPage({super.key});

  @override
  State<ResumesArticlesLlmPage> createState() => _ResumesArticlesLlmPageState();
}

class _ResumesArticlesLlmPageState extends State<ResumesArticlesLlmPage> {
  static const String baseUrl =
      'https://backend-node-js-mega-news-mobile-six.vercel.app/api/gestion_app/';

  static const Color primaryColor = Color(0xFF246B9F);
  static const Color darkColor = Color(0xFF153D65);
  static const Color purpleColor = Color(0xFF805AD5);
  static const Color backgroundColor = Color(0xFFF4F7FB);

  // Stockage local indépendant des favoris existants de Mega News.
  static const String favoritesStorageKey = 'favorites_articles_llm';

  static const String historyStorageKey = 'history_articles_llm';

  List<dynamic> listSections = [];
  List<dynamic> listArticles = [];

  Set<String> favoriteArticles = {};
  Set<String> viewedArticles = {};

  String? selectedSection;
  String? selectedTheme;

  String searchQuery = '';
  String selectedFilter = 'all';

  bool isLoadingSections = false;
  bool isLoadingArticles = false;
  bool isLoadingLocalData = true;

  String? errorMessage;

  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadLocalData();
    getListSections();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // ============================================================
  // HEADERS API
  // ============================================================

  Future<Map<String, String>> getHeaders() async {
    final prefs = await SharedPreferences.getInstance();

    final token = prefs.getString('auth_token');

    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  // ============================================================
  // 0. CHARGEMENT DES FAVORIS ET HISTORIQUE
  // ============================================================

  Future<void> loadLocalData() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final favorites = prefs.getStringList(favoritesStorageKey) ?? [];

      final history = prefs.getStringList(historyStorageKey) ?? [];

      if (!mounted) return;

      setState(() {
        favoriteArticles = favorites.toSet();
        viewedArticles = history.toSet();
        isLoadingLocalData = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoadingLocalData = false;
      });
    }
  }

  // ============================================================
  // IDENTIFIANT UNIQUE ARTICLE
  // ============================================================

  String getArticleId(dynamic article) {
    final lien = article['lien']?.toString() ?? '';

    if (lien.isNotEmpty) return lien;

    return article['titre']?.toString() ?? '';
  }

  // ============================================================
  // 1. GESTION DES FAVORIS
  // ============================================================

  bool isFavorite(dynamic article) {
    return favoriteArticles.contains(getArticleId(article));
  }

  Future<void> toggleFavorite(dynamic article) async {
    final id = getArticleId(article);

    if (id.isEmpty) return;

    final wasFavorite = favoriteArticles.contains(id);

    setState(() {
      if (wasFavorite) {
        favoriteArticles.remove(id);
      } else {
        favoriteArticles.add(id);
      }
    });

    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setStringList(
        favoritesStorageKey,
        favoriteArticles.toList(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            wasFavorite
                ? 'Article retiré des favoris'
                : 'Article ajouté aux favoris',
          ),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        if (wasFavorite) {
          favoriteArticles.add(id);
        } else {
          favoriteArticles.remove(id);
        }
      });
    }
  }

  // ============================================================
  // 2. HISTORIQUE DES ARTICLES CONSULTES
  // ============================================================

  bool isArticleViewed(dynamic article) {
    return viewedArticles.contains(getArticleId(article));
  }

  Future<void> markArticleViewed(dynamic article) async {
    final id = getArticleId(article);

    if (id.isEmpty || viewedArticles.contains(id)) return;

    setState(() {
      viewedArticles.add(id);
    });

    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setStringList(
        historyStorageKey,
        viewedArticles.toList(),
      );
    } catch (e) {
      debugPrint('Erreur historique : $e');
    }
  }

  // ============================================================
  // 3. RECUPERATION DES SECTIONS
  // ============================================================

  Future<void> getListSections() async {
    if (!mounted) return;

    setState(() {
      isLoadingSections = true;
      errorMessage = null;
    });

    try {
      final response = await http.post(
        Uri.parse(
          '${baseUrl}getListSectionResumesArticlesLlm',
        ),
        headers: await getHeaders(),
        body: jsonEncode({}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['state'] == true) {
          if (!mounted) return;

          setState(() {
            listSections = data['listSections'] ?? [];
          });
        } else {
          throw Exception('Impossible de charger les sections.');
        }
      } else {
        throw Exception('Erreur HTTP ${response.statusCode}');
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = 'Erreur de connexion. Veuillez réessayer.';
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoadingSections = false;
        });
      }
    }
  }

  // ============================================================
  // 4. SELECTION SECTION
  // ============================================================

  void onSectionChanged(String? value) {
    if (value == null) return;

    setState(() {
      selectedSection = value;
      selectedTheme = null;
      listArticles = [];
      errorMessage = null;
      searchQuery = '';
      selectedFilter = 'all';
      searchController.clear();
    });
  }

  // ============================================================
  // 5. SELECTION THEME
  // ============================================================

  Future<void> onThemeChanged(String? value) async {
    if (value == null || selectedSection == null) return;

    setState(() {
      selectedTheme = value;
      listArticles = [];
      errorMessage = null;
      searchQuery = '';
      selectedFilter = 'all';
      searchController.clear();
    });

    await getListResumesArticles();
  }

  // ============================================================
  // 6. RECUPERATION DES RESUMES IA
  // ============================================================

  Future<void> getListResumesArticles() async {
    if (selectedSection == null || selectedTheme == null) return;

    final section = selectedSection;
    final theme = selectedTheme;

    setState(() {
      isLoadingArticles = true;
      errorMessage = null;
    });

    try {
      final response = await http.post(
        Uri.parse(
          '${baseUrl}getListResumesArticlesLlm',
        ),
        headers: await getHeaders(),
        body: jsonEncode({
          'section': section,
          'theme': theme,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['state'] == true) {
          if (!mounted) return;

          // Ignore une ancienne requête si les filtres ont changé.
          if (selectedSection != section || selectedTheme != theme) {
            return;
          }

          setState(() {
            listArticles = data['listArticles'] ?? [];
          });
        } else {
          throw Exception('Aucun résumé disponible.');
        }
      } else {
        throw Exception('Erreur HTTP ${response.statusCode}');
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = 'Impossible de récupérer les articles.';
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoadingArticles = false;
        });
      }
    }
  }

  // ============================================================
  // 7. OUTILS DE DATE
  // ============================================================

  String formatDate(dynamic value) {
    if (value == null || value.toString().isEmpty) return '';

    try {
      final date = DateTime.parse(value.toString()).toLocal();

      final day = date.day.toString().padLeft(2, '0');
      final month = date.month.toString().padLeft(2, '0');

      return '$day/$month/${date.year}';
    } catch (_) {
      return '';
    }
  }

  String formatDateTime(dynamic value) {
    if (value == null || value.toString().isEmpty) {
      return 'Date indisponible';
    }

    try {
      final date = DateTime.parse(value.toString()).toLocal();

      final day = date.day.toString().padLeft(2, '0');
      final month = date.month.toString().padLeft(2, '0');
      final hour = date.hour.toString().padLeft(2, '0');
      final minute = date.minute.toString().padLeft(2, '0');

      return '$day/$month/${date.year} à $hour:$minute';
    } catch (_) {
      return 'Date indisponible';
    }
  }

  String getSelectedSectionName() {
    final section = listSections.firstWhere(
      (e) => e['section_key'] == selectedSection,
      orElse: () => null,
    );

    return section?['section_name'] ?? '';
  }

  List<dynamic> getThemes() {
    final section = listSections.firstWhere(
      (e) => e['section_key'] == selectedSection,
      orElse: () => null,
    );

    return section?['themes'] ?? [];
  }

  // ============================================================
  // 8. RECOMMANDATIONS
  // ============================================================

  // Les recommandations sont calculées localement à partir
  // des articles reçus. Aucun endpoint supplémentaire requis.
  //
  // Priorité :
  // 1. Articles non consultés.
  // 2. Résumés les plus récents.
  // 3. Articles avec un résumé disponible.

  List<dynamic> getRecommendedArticles() {
    final articles = listArticles.where((article) {
      final resume = article['resume']?.toString() ?? '';
      return resume.trim().isNotEmpty;
    }).toList();

    articles.sort((a, b) {
      final aViewed = isArticleViewed(a);
      final bViewed = isArticleViewed(b);

      if (aViewed != bViewed) {
        return aViewed ? 1 : -1;
      }

      DateTime dateA = DateTime.tryParse(
            a['dateResume']?.toString() ?? '',
          ) ??
          DateTime.tryParse(
            a['date']?.toString() ?? '',
          ) ??
          DateTime(2000);

      DateTime dateB = DateTime.tryParse(
            b['dateResume']?.toString() ?? '',
          ) ??
          DateTime.tryParse(
            b['date']?.toString() ?? '',
          ) ??
          DateTime(2000);

      return dateB.compareTo(dateA);
    });

    return articles.take(5).toList();
  }

  // ============================================================
  // 9. RECHERCHE ET FILTRES
  // ============================================================

  List<dynamic> getFilteredArticles() {
    List<dynamic> result = List.from(listArticles);

    if (selectedFilter == 'favorites') {
      result = result.where((article) {
        return isFavorite(article);
      }).toList();
    }

    if (selectedFilter == 'unread') {
      result = result.where((article) {
        return !isArticleViewed(article);
      }).toList();
    }

    if (searchQuery.trim().isNotEmpty) {
      final query = searchQuery.toLowerCase().trim();

      result = result.where((article) {
        final titre = (article['titre'] ?? '').toString().toLowerCase();
        final source = (article['source'] ?? '').toString().toLowerCase();
        final resume = (article['resume'] ?? '').toString().toLowerCase();

        return titre.contains(query) ||
            source.contains(query) ||
            resume.contains(query);
      }).toList();
    }

    return result;
  }

  Widget buildSearchField() {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: Colors.grey.withOpacity(0.15),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.search,
            color: primaryColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: searchController,
              onChanged: (value) {
                setState(() {
                  searchQuery = value;
                });
              },
              decoration: const InputDecoration(
                hintText: 'Rechercher un article, une source...',
                hintStyle: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          if (searchQuery.isNotEmpty)
            IconButton(
              onPressed: () {
                searchController.clear();
                setState(() {
                  searchQuery = '';
                });
              },
              icon: const Icon(Icons.close, size: 18),
            ),
        ],
      ),
    );
  }

  Widget buildQuickFilters() {
    final filters = [
      {
        'key': 'all',
        'label': 'Tous',
        'icon': Icons.grid_view_rounded,
      },
      {
        'key': 'favorites',
        'label': 'Favoris',
        'icon': Icons.favorite_outline,
      },
      {
        'key': 'unread',
        'label': 'Non lus',
        'icon': Icons.mark_email_unread_outlined,
      },
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final selected = selectedFilter == filter['key'];

          return Padding(
            padding: const EdgeInsets.only(right: 9),
            child: ChoiceChip(
              selected: selected,
              showCheckmark: false,
              avatar: Icon(
                filter['icon'] as IconData,
                size: 15,
                color: selected ? Colors.white : primaryColor,
              ),
              label: Text(filter['label'] as String),
              labelStyle: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : null,
              ),
              selectedColor: primaryColor,
              backgroundColor: Theme.of(context).cardColor,
              side: BorderSide(
                color: selected ? primaryColor : Colors.grey.withOpacity(0.2),
              ),
              onSelected: (_) {
                setState(() {
                  selectedFilter = filter['key'] as String;
                });
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  // ============================================================
  // 10. BOTTOM SHEET : CHOIX DU CONTENU
  // ============================================================

  void showArticleOptions(dynamic article) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 30),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(28),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.35),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              const SizedBox(height: 22),
              const Icon(
                Icons.auto_awesome,
                color: purpleColor,
                size: 32,
              ),
              const SizedBox(height: 12),
              const Text(
                'Consulter cet article',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                article['titre'] ?? 'Article',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 24),
              _buildOption(
                icon: Icons.article_outlined,
                title: 'Texte original',
                subtitle: 'Lire le contenu intégral de l’article',
                color: primaryColor,
                onTap: () async {
                  Navigator.pop(sheetContext);
                  await markArticleViewed(article);

                  if (!mounted) return;

                  showContentModal(
                    article,
                    original: true,
                  );
                },
              ),
              const SizedBox(height: 12),
              _buildOption(
                icon: Icons.auto_awesome,
                title: 'Résumé généré par IA',
                subtitle: 'Lire la synthèse intelligente de l’article',
                color: purpleColor,
                onTap: () async {
                  Navigator.pop(sheetContext);
                  await markArticleViewed(article);

                  if (!mounted) return;

                  showContentModal(
                    article,
                    original: false,
                  );
                },
              ),
              const SizedBox(height: 12),
              _buildOption(
                icon: Icons.analytics_outlined,
                title: 'Détails techniques IA',
                subtitle: 'Consulter les performances et les mesures Ollama',
                color: darkColor,
                onTap: () {
                  Navigator.pop(sheetContext);
                  showTechnicalDetailsModal(article);
                },
              ),
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  toggleFavorite(article);
                },
                icon: Icon(
                  isFavorite(article) ? Icons.favorite : Icons.favorite_border,
                  color: Colors.redAccent,
                ),
                label: Text(
                  isFavorite(article)
                      ? 'Retirer des favoris'
                      : 'Ajouter aux favoris',
                  style: const TextStyle(
                    color: Colors.redAccent,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: color.withOpacity(0.2),
          ),
        ),
        child: Row(
          children: [
            Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                color: color.withOpacity(0.10),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              size: 15,
              color: color,
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // 10 BIS. DETAILS TECHNIQUES DE GENERATION IA / OLLAMA
  // ============================================================

  // ============================================================
  // 10 TER. STATISTIQUES GLOBALES DES GENERATIONS IA / OLLAMA
  // ============================================================

  double? _readTechnicalMetric(dynamic mesures, String key) {
    if (mesures is! Map) return null;
    final dynamic value = mesures[key];
    final double? parsed = value is num
        ? value.toDouble()
        : double.tryParse(value?.toString() ?? '');
    if (parsed == null || !parsed.isFinite || parsed < 0) return null;
    return parsed;
  }

  void showGlobalTechnicalStatisticsModal() {
    final List<Map<String, dynamic>> measuredArticles = [];

    for (final dynamic article in listArticles) {
      if (article is! Map) continue;
      final dynamic mesures = article['mesures'];
      if (mesures is! Map || mesures.isEmpty) continue;
      measuredArticles.add({
        'article': article,
        'mesures': mesures,
      });
    }

    double sumMetric(String key) {
      return measuredArticles.fold<double>(
        0,
        (total, item) =>
            total + (_readTechnicalMetric(item['mesures'], key) ?? 0),
      );
    }

    int countMetric(String key) {
      return measuredArticles.where((item) {
        return _readTechnicalMetric(item['mesures'], key) != null;
      }).length;
    }

    double? averageMetric(String key) {
      final int count = countMetric(key);
      if (count == 0) return null;
      return sumMetric(key) / count;
    }

    final int totalPromptTokens = sumMetric('tokensPrompt').round();
    final int totalGeneratedTokens = sumMetric('tokensGeneres').round();
    final double totalGenerationSeconds = sumMetric('dureeGenerationSecondes');
    final double totalOllamaSeconds = sumMetric('dureeTotaleOllamaSecondes');
    final double totalLoadingSeconds = sumMetric('dureeChargementSecondes');
    final double? averageGenerationSeconds =
        averageMetric('dureeGenerationSecondes');
    final double? averageLoadingSeconds =
        averageMetric('dureeChargementSecondes');
    final double? averagePromptTokens = averageMetric('tokensPrompt');
    final double? averageGeneratedTokens = averageMetric('tokensGeneres');
    final double? averageTokensPerSecond = totalGenerationSeconds > 0
        ? totalGeneratedTokens / totalGenerationSeconds
        : null;
    final double? millisecondsPerToken = totalGeneratedTokens > 0
        ? (totalGenerationSeconds * 1000) / totalGeneratedTokens
        : null;
    final double? averageTotalOllamaSeconds =
        averageMetric('dureeTotaleOllamaSecondes');

    showDialog(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 22,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.88,
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(18, 19, 12, 19),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [darkColor, primaryColor],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        height: 43,
                        width: 43,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.analytics_outlined,
                          color: Colors.white,
                          size: 23,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Statistiques globales IA',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'PERFORMANCES DE GENERATION OLLAMA',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 9,
                                letterSpacing: 1.1,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(17, 13, 17, 10),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.article_outlined,
                        color: primaryColor,
                        size: 17,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          '${measuredArticles.length} article(s) avec mesures techniques sur ${listArticles.length} article(s) chargés',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.grey,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: measuredArticles.isEmpty
                      ? _buildTechnicalEmptyState()
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 22),
                          children: [
                            _buildTechnicalSectionTitle(
                              'Volume de tokens',
                              Icons.data_usage_outlined,
                            ),
                            _buildTechnicalMetric(
                              icon: Icons.input_outlined,
                              label: 'Total des tokens de prompt',
                              value: _formatTechnicalNumber(totalPromptTokens),
                              detail: averagePromptTokens == null
                                  ? null
                                  : 'Moyenne : ${_formatTechnicalNumber(averagePromptTokens)} tokens / article mesuré',
                              color: primaryColor,
                            ),
                            _buildTechnicalMetric(
                              icon: Icons.output_outlined,
                              label: 'Total des tokens générés',
                              value:
                                  _formatTechnicalNumber(totalGeneratedTokens),
                              detail: averageGeneratedTokens == null
                                  ? null
                                  : 'Moyenne : ${_formatTechnicalNumber(averageGeneratedTokens)} tokens / article mesuré',
                              color: purpleColor,
                            ),
                            _buildTechnicalMetric(
                              icon: Icons.functions_outlined,
                              label: 'Total des tokens traités',
                              value: _formatTechnicalNumber(
                                totalPromptTokens + totalGeneratedTokens,
                              ),
                              detail: 'Prompt + génération',
                              color: Colors.teal,
                            ),
                            const SizedBox(height: 12),
                            _buildTechnicalSectionTitle(
                              'Temps de génération',
                              Icons.timer_outlined,
                            ),
                            _buildTechnicalMetric(
                              icon: Icons.auto_awesome_outlined,
                              label: 'Temps moyen de génération',
                              value: averageGenerationSeconds == null
                                  ? 'Non renseigné'
                                  : _formatTechnicalDuration(
                                      averageGenerationSeconds),
                              detail:
                                  'Calculé sur ${countMetric('dureeGenerationSecondes')} génération(s) mesurée(s)',
                              color: Colors.deepOrange,
                            ),
                            _buildTechnicalMetric(
                              icon: Icons.speed_outlined,
                              label: 'Débit global de génération',
                              value: averageTokensPerSecond == null
                                  ? 'Non calculable'
                                  : '${_formatTechnicalNumber(averageTokensPerSecond)} tokens/s',
                              detail:
                                  'Tokens générés au total ÷ temps de génération cumulé',
                              color: Colors.teal,
                            ),
                            _buildTechnicalMetric(
                              icon: Icons.timelapse_outlined,
                              label: 'Temps moyen par token généré',
                              value: millisecondsPerToken == null
                                  ? 'Non calculable'
                                  : '${_formatTechnicalNumber(millisecondsPerToken)} ms/token',
                              detail:
                                  'Temps cumulé de génération ÷ total des tokens générés',
                              color: purpleColor,
                            ),
                            const SizedBox(height: 12),
                            _buildTechnicalSectionTitle(
                              'Traitement Ollama',
                              Icons.memory_outlined,
                            ),
                            _buildTechnicalMetric(
                              icon: Icons.hourglass_bottom_outlined,
                              label: 'Temps total cumulé Ollama',
                              value:
                                  _formatTechnicalDuration(totalOllamaSeconds),
                              detail:
                                  'Moyenne : ${averageTotalOllamaSeconds == null ? '—' : _formatTechnicalDuration(averageTotalOllamaSeconds)} par article mesuré',
                              color: primaryColor,
                            ),
                            _buildTechnicalMetric(
                              icon: Icons.downloading_outlined,
                              label: 'Temps moyen de chargement',
                              value: averageLoadingSeconds == null
                                  ? 'Non renseigné'
                                  : _formatTechnicalDuration(
                                      averageLoadingSeconds),
                              detail:
                                  'Temps cumulé de chargement : ${_formatTechnicalDuration(totalLoadingSeconds)}',
                              color: Colors.teal,
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: primaryColor.withOpacity(0.06),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.info_outline,
                                    color: primaryColor,
                                    size: 18,
                                  ),
                                  SizedBox(width: 9),
                                  Expanded(
                                    child: Text(
                                      'Ces statistiques sont calculées à partir des mesures réellement présentes dans les articles actuellement chargés sur cette page. Les valeurs manquantes ne sont pas estimées. Le débit global est calculé avec le total des tokens générés divisé par le temps de génération cumulé.',
                                      style: TextStyle(
                                        fontSize: 11,
                                        height: 1.5,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.pop(dialogContext),
                        icon: const Icon(Icons.check),
                        label: const Text('Fermer'),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void showTechnicalDetailsModal(dynamic article) {
    final dynamic rawMesures = article is Map ? article['mesures'] : null;
    final Map<String, dynamic> mesures = rawMesures is Map
        ? Map<String, dynamic>.from(rawMesures)
        : <String, dynamic>{};

    showDialog(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 22,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.84,
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(18, 19, 12, 19),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [darkColor, primaryColor],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        height: 43,
                        width: 43,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.monitor_heart_outlined,
                          color: Colors.white,
                          size: 23,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Détails techniques IA',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'MESURES DE PERFORMANCE OLLAMA',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 9,
                                letterSpacing: 1.1,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 15, 18, 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      article['titre']?.toString() ?? 'Article sans titre',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: mesures.isEmpty
                      ? _buildTechnicalEmptyState()
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(16, 17, 16, 22),
                          children: [
                            _buildTechnicalSectionTitle(
                              'Durées de traitement',
                              Icons.timer_outlined,
                            ),
                            _buildTechnicalMetric(
                              icon: Icons.schedule_outlined,
                              label: 'Temps total',
                              value: mesures.containsKey('tempsTotalMs')
                                  ? _formatTechnicalDuration(
                                      mesures['tempsTotalMs'],
                                      milliseconds: true,
                                    )
                                  : 'Non renseigné',
                              detail: mesures.containsKey('tempsTotalMs')
                                  ? '${_formatTechnicalNumber(mesures['tempsTotalMs'])} ms'
                                  : null,
                              color: primaryColor,
                            ),
                            _buildTechnicalMetric(
                              icon: Icons.memory_outlined,
                              label: 'Durée totale Ollama',
                              value: _formatTechnicalDuration(
                                mesures['dureeTotaleOllamaSecondes'],
                              ),
                              detail: mesures
                                      .containsKey('dureeTotaleOllamaSecondes')
                                  ? '${_formatTechnicalNumber(mesures['dureeTotaleOllamaSecondes'])} secondes'
                                  : null,
                              color: primaryColor,
                            ),
                            _buildTechnicalMetric(
                              icon: Icons.downloading_outlined,
                              label: 'Durée de chargement',
                              value: _formatTechnicalDuration(
                                mesures['dureeChargementSecondes'],
                              ),
                              detail: mesures
                                      .containsKey('dureeChargementSecondes')
                                  ? '${_formatTechnicalNumber(mesures['dureeChargementSecondes'])} secondes'
                                  : null,
                              color: Colors.teal,
                            ),
                            _buildTechnicalMetric(
                              icon: Icons.manage_search_outlined,
                              label: 'Analyse du prompt',
                              value: _formatTechnicalDuration(
                                mesures['dureeAnalysePromptSecondes'],
                              ),
                              detail: mesures
                                      .containsKey('dureeAnalysePromptSecondes')
                                  ? '${_formatTechnicalNumber(mesures['dureeAnalysePromptSecondes'])} secondes'
                                  : null,
                              color: purpleColor,
                            ),
                            _buildTechnicalMetric(
                              icon: Icons.auto_awesome_outlined,
                              label: 'Génération',
                              value: _formatTechnicalDuration(
                                mesures['dureeGenerationSecondes'],
                              ),
                              detail: mesures
                                      .containsKey('dureeGenerationSecondes')
                                  ? '${_formatTechnicalNumber(mesures['dureeGenerationSecondes'])} secondes'
                                  : null,
                              color: Colors.deepOrange,
                            ),
                            const SizedBox(height: 18),
                            _buildTechnicalSectionTitle(
                              'Analyse des tokens',
                              Icons.data_usage_outlined,
                            ),
                            _buildTechnicalMetric(
                              icon: Icons.input_outlined,
                              label: 'Tokens du prompt',
                              value: mesures.containsKey('tokensPrompt')
                                  ? _formatTechnicalNumber(
                                      mesures['tokensPrompt'])
                                  : 'Non renseigné',
                              color: primaryColor,
                            ),
                            _buildTechnicalMetric(
                              icon: Icons.output_outlined,
                              label: 'Tokens générés',
                              value: mesures.containsKey('tokensGeneres')
                                  ? _formatTechnicalNumber(
                                      mesures['tokensGeneres'])
                                  : 'Non renseigné',
                              color: purpleColor,
                            ),
                            _buildTechnicalMetric(
                              icon: Icons.speed_outlined,
                              label: 'Vitesse de génération',
                              value: mesures.containsKey('tokensParSeconde')
                                  ? '${_formatTechnicalNumber(mesures['tokensParSeconde'])} tokens/s'
                                  : 'Non renseigné',
                              color: Colors.teal,
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: primaryColor.withOpacity(0.06),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.info_outline,
                                    color: primaryColor,
                                    size: 18,
                                  ),
                                  SizedBox(width: 9),
                                  Expanded(
                                    child: Text(
                                      'Ces indicateurs correspondent aux mesures enregistrées lors du traitement de cet article par le modèle IA.',
                                      style: TextStyle(
                                        fontSize: 11,
                                        height: 1.5,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.pop(dialogContext),
                        icon: const Icon(Icons.check),
                        label: const Text('Fermer'),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTechnicalSectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 18, color: darkColor),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: darkColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTechnicalMetric({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    String? detail,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.grey.withOpacity(0.14)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.09),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (detail != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    detail,
                    style: const TextStyle(fontSize: 9, color: Colors.grey),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTechnicalDuration(
    dynamic value, {
    bool milliseconds = false,
  }) {
    if (value == null) return 'Non renseigné';

    final double? numeric =
        value is num ? value.toDouble() : double.tryParse(value.toString());
    if (numeric == null || !numeric.isFinite || numeric < 0) {
      return 'Non renseigné';
    }

    final int totalSeconds = (milliseconds ? numeric / 1000 : numeric).round();
    final int hours = totalSeconds ~/ 3600;
    final int minutes = (totalSeconds % 3600) ~/ 60;
    final int seconds = totalSeconds % 60;

    // Format homogène : 00H:00min::00s
    return '${hours.toString().padLeft(2, '0')}H:'
        '${minutes.toString().padLeft(2, '0')}min::'
        '${seconds.toString().padLeft(2, '0')}s';
  }

  String _formatTechnicalNumber(dynamic value) {
    if (value == null) return '—';
    if (value is num) {
      if (value is int || value == value.roundToDouble()) {
        return value.toInt().toString();
      }
      return value
          .toStringAsFixed(2)
          .replaceAll(RegExp(r'0+$'), '')
          .replaceAll(RegExp(r'\.$'), '');
    }
    return value.toString();
  }

  Widget _buildTechnicalEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.analytics_outlined,
              size: 48,
              color: Colors.grey.withOpacity(0.45),
            ),
            const SizedBox(height: 14),
            const Text(
              'Aucune mesure technique disponible',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 7),
            const Text(
              'Les données « mesures » ne sont pas présentes pour cet article.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // 11. MODAL DE LECTURE
  // ============================================================

  void showContentModal(
    dynamic article, {
    required bool original,
  }) {
    final String content = original
        ? (article['texteOriginale'] ?? 'Texte original indisponible.')
            .toString()
        : (article['resume'] ?? 'Résumé indisponible.').toString();

    final title = original ? 'Article original' : 'Résumé intelligent';

    final color = original ? primaryColor : purpleColor;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.85,
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(18, 18, 12, 18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        color,
                        color.withOpacity(0.78),
                      ],
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        original ? Icons.article_outlined : Icons.auto_awesome,
                        color: Colors.white,
                        size: 25,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'MEGA NEWS',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 10,
                                letterSpacing: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        icon: const Icon(
                          Icons.close,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          article['titre'] ?? '',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (!original) _buildDateResume(article),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: SelectableText(
                      content,
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.75,
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(text: content),
                          );

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Contenu copié !'),
                            ),
                          );
                        },
                        icon: const Icon(Icons.copy),
                        label: const Text('Copier le contenu'),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // 12. DATE DE GENERATION DU RESUME
  // ============================================================

  Widget _buildDateResume(dynamic article) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: purpleColor.withOpacity(0.08),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.auto_awesome,
            color: purpleColor,
            size: 14,
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              'Résumé généré le ${formatDateTime(article['dateResume'])}',
              style: const TextStyle(
                fontSize: 10,
                color: purpleColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // 13. FILTRE SECTION
  // ============================================================

  Widget buildSectionFilter() {
    return _buildDropdown(
      label: 'SECTION',
      hint: 'Sélectionner une section',
      icon: Icons.category_outlined,
      value: selectedSection,
      items: listSections.map<DropdownMenuItem<String>>((section) {
        return DropdownMenuItem<String>(
          value: section['section_key'],
          child: Text(section['section_name'] ?? ''),
        );
      }).toList(),
      onChanged: onSectionChanged,
    );
  }

  // ============================================================
  // 14. FILTRE THEME
  // ============================================================

  Widget buildThemeFilter() {
    final themes = getThemes();

    return _buildDropdown(
      label: 'THÈME',
      hint: 'Sélectionner un thème',
      icon: Icons.topic_outlined,
      value: selectedTheme,
      items: themes.map<DropdownMenuItem<String>>((theme) {
        return DropdownMenuItem<String>(
          value: theme['theme_key'],
          child: Text(theme['theme_name'] ?? ''),
        );
      }).toList(),
      onChanged: onThemeChanged,
    );
  }

  Widget _buildDropdown({
    required String label,
    required String hint,
    required IconData icon,
    required String? value,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: Colors.grey.withOpacity(0.18),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: Colors.grey,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              hint: Text(
                hint,
                style: const TextStyle(fontSize: 13),
              ),
              icon: const Icon(Icons.keyboard_arrow_down),
              items: items,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // 15. CARTE RECOMMANDATION
  // ============================================================

  Widget buildRecommendationCard(dynamic article) {
    final image = article['image']?.toString() ?? '';

    return InkWell(
      onTap: () => showArticleOptions(article),
      borderRadius: BorderRadius.circular(17),
      child: Container(
        width: 245,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: purpleColor.withOpacity(0.16),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                if (image.startsWith('http'))
                  Image.network(
                    image,
                    height: 115,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) {
                      return _imagePlaceholder(height: 115);
                    },
                  )
                else
                  _imagePlaceholder(height: 115),
                Positioned(
                  top: 9,
                  left: 9,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: purpleColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_awesome,
                          size: 11,
                          color: Colors.white,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'POUR VOUS',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article['titre'] ?? '',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        isArticleViewed(article)
                            ? Icons.check_circle_outline
                            : Icons.circle_outlined,
                        size: 13,
                        color: isArticleViewed(article)
                            ? Colors.green
                            : Colors.grey,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          isArticleViewed(article)
                              ? 'Déjà consulté'
                              : 'À découvrir',
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward,
                        size: 15,
                        color: purpleColor,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // 16. CARTE ARTICLE
  // ============================================================

  Widget buildArticleCard(dynamic article) {
    final String resume = article['resume'] ?? '';
    final String image = article['image'] ?? '';

    return InkWell(
      onTap: () => showArticleOptions(article),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.grey.withOpacity(0.12),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.035),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                if (image.startsWith('http'))
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                    child: Image.network(
                      image,
                      height: 165,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) {
                        return _imagePlaceholder();
                      },
                    ),
                  )
                else
                  _imagePlaceholder(),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Material(
                    color: Colors.white.withOpacity(0.94),
                    shape: const CircleBorder(),
                    child: IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => toggleFavorite(article),
                      icon: Icon(
                        isFavorite(article)
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color:
                            isFavorite(article) ? Colors.redAccent : darkColor,
                        size: 21,
                      ),
                    ),
                  ),
                ),
                if (isArticleViewed(article))
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.55),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            color: Colors.white,
                            size: 12,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'CONSULTÉ',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome,
                        color: purpleColor,
                        size: 15,
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'RÉSUMÉ IA',
                        style: TextStyle(
                          color: purpleColor,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                      const Spacer(),
                      Flexible(
                        child: Text(
                          article['source'] ?? 'Mega News',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  Text(
                    article['titre'] ?? 'Sans titre',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      height: 1.35,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Text(
                    resume.replaceAll('\n', ' ').trim(),
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.6,
                      color: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.color
                          ?.withOpacity(0.72),
                    ),
                  ),

                  const SizedBox(height: 15),

                  // DATE DE PUBLICATION
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 12,
                        color: Colors.grey,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Publié le ${formatDate(article['date'])}',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 9),

                  // DATE DE GENERATION IA
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: purpleColor.withOpacity(0.07),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.auto_awesome,
                          color: purpleColor,
                          size: 14,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            'Résumé généré le ${formatDateTime(article['dateResume'])}',
                            style: const TextStyle(
                              fontSize: 10,
                              color: purpleColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 15),

                  Row(
                    children: [
                      const Spacer(),
                      const Text(
                        'Lire l’article',
                        style: TextStyle(
                          color: primaryColor,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: primaryColor,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imagePlaceholder({double height = 140}) {
    return Container(
      height: height,
      width: double.infinity,
      color: primaryColor.withOpacity(0.07),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.auto_awesome,
            size: 35,
            color: primaryColor,
          ),
          SizedBox(height: 8),
          Text(
            'MEGA NEWS AI',
            style: TextStyle(
              color: primaryColor,
              fontWeight: FontWeight.bold,
              fontSize: 11,
              letterSpacing: 2,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // 17. HEADER
  // ============================================================

  Widget buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            darkColor,
            primaryColor,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Bouton d'ouverture du menu latéral
              Builder(
                builder: (context) => IconButton(
                  onPressed: () {
                    Scaffold.of(context).openDrawer();
                  },
                  icon: const Icon(
                    Icons.menu_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                  tooltip: 'Ouvrir le menu',
                ),
              ),

              const SizedBox(width: 8),
              Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  color: Colors.white,
                  size: 26,
                ),
              ),
              const SizedBox(width: 13),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MEGA NEWS',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        letterSpacing: 2,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Actualités intelligentes',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 19,
                      ),
                    ),
                  ],
                ),
              ),
              // Accès au tableau de bord des performances IA / Ollama.
              IconButton(
                onPressed: showGlobalTechnicalStatisticsModal,
                tooltip: 'Statistiques techniques IA',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                  minWidth: 36,
                  minHeight: 40,
                ),
                icon: const Icon(
                  Icons.analytics_outlined,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              // Accès global à la liste des résumés déjà chargés.
              IconButton(
                onPressed: showAllResumesModal,
                tooltip: 'Tous les résumés',
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(
                      Icons.library_books_rounded,
                      color: Colors.white,
                      size: 25,
                    ),
                    if (listArticles.isNotEmpty)
                      Positioned(
                        right: -7,
                        top: -7,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: purpleColor,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.white,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            listArticles.length.toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.13),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.psychology_outlined,
                  color: Colors.white,
                  size: 23,
                ),
              ),
            ],
          ),
          const SizedBox(height: 23),
          const Text(
            'L’actualité, en version essentielle.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Découvrez les points essentiels de vos articles grâce à l’intelligence artificielle.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 17),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.13),
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.bolt,
                  color: Colors.white,
                  size: 15,
                ),
                SizedBox(width: 6),
                Text(
                  'SYNTHÈSES GÉNÉRÉES PAR IA',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // 17 BIS. MODAL GLOBAL : TOUS LES RESUMES
  // ============================================================

  void showAllResumesModal() {
    // Le modal présente tous les résumés déjà chargés pour le thème actif.
    // Les filtres et la recherche de la page principale restent inchangés.
    final List<dynamic> resumes = listArticles.where((article) {
      final resume = article is Map ? article['resume']?.toString() ?? '' : '';
      return resume.trim().isNotEmpty;
    }).toList();

    resumes.sort((a, b) {
      final dateA = DateTime.tryParse(
            a is Map ? a['dateResume']?.toString() ?? '' : '',
          ) ??
          DateTime(2000);
      final dateB = DateTime.tryParse(
            b is Map ? b['dateResume']?.toString() ?? '' : '',
          ) ??
          DateTime(2000);
      return dateB.compareTo(dateA);
    });

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        DateTimeRange? selectedDateRange;
        double resumeFontSize = 13;

        return StatefulBuilder(
          builder: (contextModal, setModalState) {
            final filteredResumes = resumes.where((article) {
              if (selectedDateRange == null) return true;
              final rawDate =
                  article is Map ? article['dateResume']?.toString() ?? '' : '';
              final date = DateTime.tryParse(rawDate)?.toLocal();
              if (date == null) return false;
              final start = DateTime(
                selectedDateRange!.start.year,
                selectedDateRange!.start.month,
                selectedDateRange!.start.day,
              );
              final end = DateTime(
                selectedDateRange!.end.year,
                selectedDateRange!.end.month,
                selectedDateRange!.end.day,
                23,
                59,
                59,
              );
              return !date.isBefore(start) && !date.isAfter(end);
            }).toList();

            return Dialog(
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 18,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              clipBehavior: Clip.antiAlias,
              child: SizedBox(
                height: MediaQuery.of(contextModal).size.height * 0.92,
                child: Column(
                  children: [
                    // En-tête et commandes de taille du texte
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(17, 15, 9, 14),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [darkColor, primaryColor],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            height: 42,
                            width: 42,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.library_books_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Tous les résumés',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${filteredResumes.length} / ${resumes.length} résumé(s)',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Réduire la taille du texte',
                            onPressed: () {
                              setModalState(() {
                                resumeFontSize = (resumeFontSize - 1)
                                    .clamp(10, 20)
                                    .toDouble();
                              });
                            },
                            icon: const Icon(
                              Icons.text_decrease_rounded,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            resumeFontSize.toStringAsFixed(0),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Agrandir la taille du texte',
                            onPressed: () {
                              setModalState(() {
                                resumeFontSize = (resumeFontSize + 1)
                                    .clamp(10, 20)
                                    .toDouble();
                              });
                            },
                            icon: const Icon(
                              Icons.text_increase_rounded,
                              color: Colors.white,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Fermer',
                            onPressed: () => Navigator.pop(dialogContext),
                            icon: const Icon(
                              Icons.close_rounded,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Filtre de date de génération du résumé
                    Padding(
                      padding: const EdgeInsets.fromLTRB(13, 12, 13, 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 11,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () async {
                                final picked = await showDateRangePicker(
                                  context: contextModal,
                                  firstDate: DateTime(2000),
                                  lastDate: DateTime.now().add(
                                    const Duration(days: 365),
                                  ),
                                  initialDateRange: selectedDateRange,
                                  helpText: 'Filtrer les dates des résumés',
                                  saveText: 'Appliquer',
                                  cancelText: 'Annuler',
                                  builder: (pickerContext, child) {
                                    return Theme(
                                      data: Theme.of(pickerContext),
                                      child: child!,
                                    );
                                  },
                                );
                                if (picked != null) {
                                  setModalState(() {
                                    selectedDateRange = picked;
                                  });
                                }
                              },
                              icon: const Icon(
                                Icons.date_range_rounded,
                                size: 18,
                              ),
                              label: Text(
                                selectedDateRange == null
                                    ? 'Filtrer par date de résumé'
                                    : '${formatDate(selectedDateRange!.start.toIso8601String())} – ${formatDate(selectedDateRange!.end.toIso8601String())}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11),
                              ),
                            ),
                          ),
                          if (selectedDateRange != null) ...[
                            const SizedBox(width: 6),
                            IconButton(
                              tooltip: 'Effacer le filtre de date',
                              onPressed: () {
                                setModalState(() {
                                  selectedDateRange = null;
                                });
                              },
                              icon: const Icon(
                                Icons.filter_alt_off_rounded,
                                color: Colors.redAccent,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (selectedSection != null || selectedTheme != null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        color: primaryColor.withOpacity(0.05),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.filter_alt_outlined,
                              color: primaryColor,
                              size: 15,
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                [
                                  getSelectedSectionName(),
                                  selectedTheme ?? '',
                                ]
                                    .where((value) => value.trim().isNotEmpty)
                                    .join(' • '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: darkColor,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const Divider(height: 1),

                    // Les résumés complets sont affichés directement ici.
                    // Aucun second modal n'est ouvert au toucher d'un résumé.
                    Expanded(
                      child: filteredResumes.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(26),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.article_outlined,
                                      size: 46,
                                      color: Colors.grey.withOpacity(0.45),
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      'Aucun résumé pour cette période',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    const Text(
                                      'Modifiez la période ou effacez le filtre de date.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Colors.grey,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding:
                                  const EdgeInsets.fromLTRB(13, 13, 13, 18),
                              itemCount: filteredResumes.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (_, index) {
                                final article = filteredResumes[index];
                                return _buildGlobalResumeItem(
                                  article,
                                  fontSize: resumeFontSize,
                                );
                              },
                            ),
                    ),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 7, 14, 10),
                        child: SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.pop(dialogContext),
                            icon: const Icon(Icons.check_rounded),
                            label: const Text('Fermer'),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildGlobalResumeItem(
    dynamic article, {
    required double fontSize,
  }) {
    final String titre = article is Map
        ? article['titre']?.toString() ?? 'Article sans titre'
        : 'Article sans titre';
    final String resume =
        article is Map ? article['resume']?.toString() ?? '' : '';
    final String source = article is Map
        ? article['source']?.toString() ?? 'Mega News'
        : 'Mega News';
    final dynamic dateResume = article is Map ? article['dateResume'] : null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: purpleColor.withOpacity(0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 31,
                width: 31,
                decoration: BoxDecoration(
                  color: purpleColor.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: purpleColor,
                  size: 17,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  source,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                isArticleViewed(article)
                    ? Icons.check_circle_rounded
                    : Icons.circle_outlined,
                color: isArticleViewed(article) ? Colors.green : Colors.grey,
                size: 17,
              ),
            ],
          ),
          const SizedBox(height: 11),
          Text(
            titre,
            style: TextStyle(
              fontSize: fontSize + 2,
              fontWeight: FontWeight.bold,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            resume.trim(),
            // Pas de maxLines : le résumé complet est visible dans le modal.
            style: TextStyle(
              fontSize: fontSize,
              height: 1.6,
              color: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.color
                  ?.withOpacity(0.82),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
            decoration: BoxDecoration(
              color: purpleColor.withOpacity(0.07),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_month_outlined,
                  color: purpleColor,
                  size: 14,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Résumé généré le ${formatDateTime(dateResume)}',
                    style: const TextStyle(
                      color: purpleColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // 18. SECTION RECOMMANDATIONS
  // ============================================================

  Widget buildRecommendations() {
    final recommendations = getRecommendedArticles();

    if (recommendations.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 13),
          child: Row(
            children: [
              Container(
                height: 37,
                width: 37,
                decoration: BoxDecoration(
                  color: purpleColor.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  color: purpleColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recommandé pour vous',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Des résumés à découvrir en priorité',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 270,
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            scrollDirection: Axis.horizontal,
            itemCount: recommendations.length,
            itemBuilder: (context, index) {
              return buildRecommendationCard(
                recommendations[index],
              );
            },
          ),
        ),
      ],
    );
  }

  // ============================================================
  // 19. STATISTIQUES
  // ============================================================

  Widget buildStatistics() {
    final favoriteCount = listArticles
        .where(
          (article) => isFavorite(article),
        )
        .length;

    final viewedCount = listArticles
        .where(
          (article) => isArticleViewed(article),
        )
        .length;

    return Container(
      margin: const EdgeInsets.fromLTRB(18, 18, 18, 5),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: Colors.grey.withOpacity(0.12),
        ),
      ),
      child: Row(
        children: [
          _buildStat(
            Icons.article_outlined,
            listArticles.length.toString(),
            'Articles',
            primaryColor,
          ),
          _buildStat(
            Icons.favorite_outline,
            favoriteCount.toString(),
            'Favoris',
            Colors.redAccent,
          ),
          _buildStat(
            Icons.check_circle_outline,
            viewedCount.toString(),
            'Consultés',
            Colors.green,
          ),
        ],
      ),
    );
  }

  Widget _buildStat(
    IconData icon,
    String value,
    String label,
    Color color,
  ) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: color, size: 21),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // 20. ETAT VIDE
  // ============================================================

  Widget _buildEmptyState(IconData icon, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 48,
              color: Colors.grey.withOpacity(0.5),
            ),
            const SizedBox(height: 15),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 13,
                height: 1.6,
              ),
            ),
            if (errorMessage != null) ...[
              const SizedBox(height: 15),
              TextButton.icon(
                onPressed: getListSections,
                icon: const Icon(Icons.refresh),
                label: const Text('Réessayer'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ============================================================
  // 21. CONTENU PRINCIPAL
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final filteredArticles = getFilteredArticles();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      drawer: const SideMenu(),
      body: RefreshIndicator(
        onRefresh: () async {
          if (selectedSection != null && selectedTheme != null) {
            await getListResumesArticles();
          } else {
            await getListSections();
          }
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // HEADER
            SliverToBoxAdapter(
              child: buildHeader(),
            ),

            // FILTRES
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  18,
                  24,
                  18,
                  10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Explorer les résumés',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Choisissez une section et un thème pour découvrir les synthèses.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (isLoadingSections)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else
                      buildSectionFilter(),
                    if (selectedSection != null) ...[
                      const SizedBox(height: 13),
                      buildThemeFilter(),
                    ],
                  ],
                ),
              ),
            ),

            // CONTENU APRES SELECTION
            if (selectedSection != null && selectedTheme != null) ...[
              if (isLoadingArticles)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (errorMessage != null)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildEmptyState(
                    Icons.cloud_off_outlined,
                    errorMessage!,
                  ),
                )
              else if (listArticles.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildEmptyState(
                    Icons.article_outlined,
                    'Aucun résumé disponible pour ce thème.',
                  ),
                )
              else ...[
                // RECOMMANDATIONS
                SliverToBoxAdapter(
                  child: buildRecommendations(),
                ),

                // STATISTIQUES
                SliverToBoxAdapter(
                  child: buildStatistics(),
                ),

                // RECHERCHE
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      18,
                      20,
                      18,
                      12,
                    ),
                    child: buildSearchField(),
                  ),
                ),

                // FILTRES RAPIDES
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                    ),
                    child: buildQuickFilters(),
                  ),
                ),

                // TITRE LISTE
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      18,
                      22,
                      18,
                      14,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Tous les résumés',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                '${filteredArticles.length} article(s) · ${getSelectedSectionName()}',
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: getListResumesArticles,
                          icon: const Icon(
                            Icons.refresh,
                            color: primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // LISTE DES ARTICLES
                if (filteredArticles.isNotEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      18,
                      5,
                      18,
                      30,
                    ),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          return buildArticleCard(
                            filteredArticles[index],
                          );
                        },
                        childCount: filteredArticles.length,
                      ),
                    ),
                  )
                else
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _buildEmptyState(
                      Icons.search_off,
                      'Aucun article ne correspond à votre recherche ou à ce filtre.',
                    ),
                  ),
              ],
            ]

            // ETAT INITIAL
            else
              SliverFillRemaining(
                hasScrollBody: false,
                child: _buildEmptyState(
                  Icons.auto_awesome_outlined,
                  'Sélectionnez une section et un thème pour découvrir les résumés IA.',
                ),
              ),
          ],
        ),
      ),
    );
  }
}
