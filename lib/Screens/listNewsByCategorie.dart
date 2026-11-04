import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'dart:math' as math;
import '../menu.dart';
import "article_detail_page.dart";
import "./../Models/Article.dart";
// import 'package:url_launcher/url_launcher.dart';

////////////////////////////////////////////////////////////
/// 🔥 PAGE
////////////////////////////////////////////////////////////
class NewsByCategoryPage extends StatefulWidget {
  final String sectionKey;
  final String sectionValue;
  final String themeKey;
  final String themeValue;
  // final String provider;
  //final String keyCategorie;

  const NewsByCategoryPage({
    super.key,
    required this.sectionKey,
    required this.sectionValue,
    required this.themeKey,
    required this.themeValue,
    //  required this.provider,
    //required this.keyCategorie,
  });

  @override
  State<NewsByCategoryPage> createState() => _NewsByCategoryPageState();
}

class _NewsByCategoryPageState extends State<NewsByCategoryPage> {
  List<Article> articles = [];
  List<Article> articlesTemp = [];
  // Pagination propre à chaque source.
  final Map<String, int> providerPages = {};
  final Map<String, bool> providerHasMore = {};
  final Set<String> loadingProviders = {};
  List<String> activeProviders = [];
  // Articles en attente de distribution pour chaque fournisseur.
  final Map<String, List<Article>> _pendingByProvider = {};
  final Set<String> _knownArticleUrls = {};
  int _nextProviderIndex = 0;
  // Nombre de crédits restants dans le cycle courant pour chaque source.
  final Map<String, int> _remainingCredits = {};
  final Map<String, int> providerWeights = {};
  String get weightsKey =>
      'provider_weights_${widget.sectionKey}_${widget.themeKey}';

  int weightFor(String provider) =>
      (providerWeights[provider] ?? 1).clamp(1, 5);

  Future<void> loadProviderWeights() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(weightsKey);
    if (raw == null) return;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      providerWeights.clear();
      for (final entry in data.entries) {
        final value = entry.value;
        if (value is num)
          providerWeights[entry.key] = value.toInt().clamp(1, 5);
      }
    } catch (e) {
      debugPrint('Poids enregistrés invalides : $e');
    }
  }

  Future<void> saveProviderWeights() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(weightsKey, jsonEncode(providerWeights));
  }

  // Recommandation locale : aucune donnée de lecture n'est envoyée au serveur.
  bool intelligentMode = false;
  final Map<String, List<DateTime>> _providerReads = {};
  final Set<String> _recordedReads = {};
  // Profil de recommandation local, par thème/section.
  final Map<String, int> _themeReadCount = {};
  final Map<String, int> _keywordInterests = {};
  final Map<String, DateTime?> _articlePublicationDates = {};
  final Map<String, double> _articleScores = {};
  // Retours explicites de l'utilisateur, conservés localement.
  final Set<String> _likedArticleUrls = {};
  final Set<String> _notInterestedArticleUrls = {};
  final Set<String> _favoriteArticleUrls = {};
  final Set<String> _hiddenSources = {};
  final Map<String, int> _feedbackKeywordScores = {};
  final Map<String, int> _providerFeedbackScores = {};
  final Map<String, int> _themeFeedbackScores = {};
  String get feedbackProfileKey => 'news_explicit_feedback_profile_v1';
  String get likedArticlesKey => 'news_liked_articles_v1';
  String get notInterestedArticlesKey => 'news_not_interested_articles_v1';
  String get favoriteArticlesKey => 'news_favorite_articles_v1';
  String get sharedFavoritesKey => 'favorites_articles';
  String get hiddenSourcesKey => 'news_hidden_sources_v1';
  // Profil transversal : les intérêts peuvent se construire entre plusieurs thèmes.
  String get relevanceProfileKey => 'news_personalized_profile_v1';
  bool relevanceRankingEnabled = true;
  // Mode du flux : Pour vous (personnalisé) ou Récent (chronologique).
  bool personalizedFeedEnabled = true;
  String get personalizedFeedModeKey => 'news_personalized_feed_mode_v1';
  String get relevanceRankingKey =>
      'news_relevance_enabled_${widget.sectionKey}_${widget.themeKey}';

  List<String> _tokens(String text) {
    const stopWords = <String>{
      'dans',
      'avec',
      'pour',
      'mais',
      'plus',
      'cette',
      'sont',
      'tout',
      'comme',
      'vous',
      'nous',
      'leur',
      'elle',
      'elles',
      'apres',
      'avant',
      'entre',
      'des',
      'les',
      'une',
      'sur',
      'par',
      'aux',
      'est',
      'qui',
      'que',
      'son',
      'ses',
      'the',
      'and',
      'from',
      'this',
      'that',
      'lesquels',
      'comment',
    };
    return RegExp(r'[a-zA-ZÀ-ÿ0-9]{3,}')
        .allMatches(text.toLowerCase())
        .map((m) => m.group(0)!)
        .where((word) => !stopWords.contains(word))
        .toSet()
        .take(30)
        .toList();
  }

  Future<void> _loadRelevanceProfile() async {
    final prefs = await SharedPreferences.getInstance();
    relevanceRankingEnabled = prefs.getBool(relevanceRankingKey) ?? true;
    personalizedFeedEnabled = prefs.getBool(personalizedFeedModeKey) ?? true;
    try {
      final raw = prefs.getString(relevanceProfileKey);
      if (raw != null) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final themes = Map<String, dynamic>.from(decoded['themes'] ?? {});
        final words = Map<String, dynamic>.from(decoded['keywords'] ?? {});
        _themeReadCount
            .addAll(themes.map((k, v) => MapEntry(k, (v as num).toInt())));
        _keywordInterests
            .addAll(words.map((k, v) => MapEntry(k, (v as num).toInt())));
      }

      final feedbackRaw = prefs.getString(feedbackProfileKey);
      if (feedbackRaw != null) {
        final feedback = jsonDecode(feedbackRaw) as Map<String, dynamic>;
        _feedbackKeywordScores.addAll(
          Map<String, dynamic>.from(feedback['keywords'] ?? {})
              .map((k, v) => MapEntry(k, (v as num).toInt())),
        );
        _providerFeedbackScores.addAll(
          Map<String, dynamic>.from(feedback['providers'] ?? {})
              .map((k, v) => MapEntry(k, (v as num).toInt())),
        );
        _themeFeedbackScores.addAll(
          Map<String, dynamic>.from(feedback['themes'] ?? {})
              .map((k, v) => MapEntry(k, (v as num).toInt())),
        );
      }
    } catch (error) {
      debugPrint('Profil de pertinence invalide : $error');
    }
  }

  Future<void> _saveRelevanceProfile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        relevanceProfileKey,
        jsonEncode({
          'themes': _themeReadCount,
          'keywords': _keywordInterests,
        }));
    await prefs.setString(
      feedbackProfileKey,
      jsonEncode({
        'keywords': _feedbackKeywordScores,
        'providers': _providerFeedbackScores,
        'themes': _themeFeedbackScores,
      }),
    );
  }

  Future<void> _loadExplicitInteractions() async {
    final prefs = await SharedPreferences.getInstance();

    _likedArticleUrls.addAll(prefs.getStringList(likedArticlesKey) ?? []);

    _notInterestedArticleUrls.addAll(
      prefs.getStringList(notInterestedArticlesKey) ?? [],
    );

    // Favoris utilisés par le système de recommandation.
    _favoriteArticleUrls.addAll(
      prefs.getStringList(favoriteArticlesKey) ?? [],
    );

    // Favoris partagés avec ArticleDetailPage.
    final sharedFavorites = prefs.getStringList(sharedFavoritesKey) ?? [];

    for (final item in sharedFavorites) {
      try {
        final decoded = jsonDecode(item);

        if (decoded is Map<String, dynamic>) {
          final url = decoded['url']?.toString().trim() ?? '';

          if (url.isNotEmpty) {
            _favoriteArticleUrls.add(url);
          }
        }
      } catch (e) {
        debugPrint('Favori invalide : $e');
      }
    }

    _hiddenSources.addAll(
      prefs.getStringList(hiddenSourcesKey) ?? [],
    );
  }

  Future<void> _persistExplicitInteractions() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(likedArticlesKey, _likedArticleUrls.toList());
    await prefs.setStringList(
        notInterestedArticlesKey, _notInterestedArticleUrls.toList());
    await prefs.setStringList(
        favoriteArticlesKey, _favoriteArticleUrls.toList());
    await prefs.setStringList(hiddenSourcesKey, _hiddenSources.toList());
    await _saveRelevanceProfile();
  }

  void _applyFeedbackToProfile(Article article, int direction) {
    final provider = article.source.trim();
    if (provider.isNotEmpty) {
      _providerFeedbackScores[provider] =
          ((_providerFeedbackScores[provider] ?? 0) + direction)
              .clamp(-100, 100)
              .toInt();
    }

    final theme = article.categorie.trim().toLowerCase().isNotEmpty
        ? article.categorie.trim().toLowerCase()
        : widget.themeKey.trim().toLowerCase();
    if (theme.isNotEmpty) {
      _themeFeedbackScores[theme] =
          ((_themeFeedbackScores[theme] ?? 0) + direction * 2)
              .clamp(-100, 100)
              .toInt();
    }

    for (final token in _tokens('${article.titre} ${article.subtitle}')) {
      _feedbackKeywordScores[token] =
          ((_feedbackKeywordScores[token] ?? 0) + direction * 2)
              .clamp(-100, 100)
              .toInt();
    }

    if (_feedbackKeywordScores.length > 600) {
      final sorted = _feedbackKeywordScores.entries.toList()
        ..sort((a, b) => b.value.abs().compareTo(a.value.abs()));
      _feedbackKeywordScores
        ..clear()
        ..addEntries(sorted.take(400));
    }
  }

  Future<void> toggleArticleLike(Article article) async {
    final url = article.href.trim();
    if (url.isEmpty) return;
    setState(() {
      if (_likedArticleUrls.remove(url)) {
        _applyFeedbackToProfile(article, -1);
      } else {
        _notInterestedArticleUrls.remove(url);
        _likedArticleUrls.add(url);
        _applyFeedbackToProfile(article, 1);
      }
      _refreshVisibleArticles();
    });
    await _persistExplicitInteractions();
  }

  Future<void> markNotInterested(Article article) async {
    final url = article.href.trim();
    if (url.isEmpty) return;
    setState(() {
      if (_likedArticleUrls.remove(url)) {
        _applyFeedbackToProfile(article, -1);
      }
      if (_notInterestedArticleUrls.add(url)) {
        _applyFeedbackToProfile(article, -2);
      }
      _refreshVisibleArticles();
    });
    await _persistExplicitInteractions();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Article retiré de vos recommandations.'),
        action: SnackBarAction(
          label: 'Annuler',
          onPressed: () {
            setState(() {
              if (_notInterestedArticleUrls.remove(url)) {
                _applyFeedbackToProfile(article, 2);
              }
              _refreshVisibleArticles();
            });
            unawaited(_persistExplicitInteractions());
          },
        ),
      ),
    );
  }

  Future<void> toggleFavorite(Article article) async {
    final url = article.href.trim();

    if (url.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();

    // Récupération des favoris partagés avec ArticleDetailPage.
    List<String> favorites = prefs.getStringList(sharedFavoritesKey) ?? [];

    final index = favorites.indexWhere((item) {
      try {
        final decoded = jsonDecode(item);

        return decoded is Map && decoded['url']?.toString() == url;
      } catch (e) {
        return false;
      }
    });

    bool isFavorite;

    ////////////////////////////////////////////////////////////
    /// REMOVE
    ////////////////////////////////////////////////////////////
    if (index != -1) {
      favorites.removeAt(index);
      isFavorite = false;
    }

    ////////////////////////////////////////////////////////////
    /// ADD
    ////////////////////////////////////////////////////////////
    else {
      favorites.add(jsonEncode({
        'titre': article.titre,
        'url': article.href,
        'image': article.image,
        'theme': widget.themeKey,
        'provider': article.source,
      }));

      isFavorite = true;
    }

    // Sauvegarde des favoris partagés.
    await prefs.setStringList(sharedFavoritesKey, favorites);

    ////////////////////////////////////////////////////////////
    /// MISE À JOUR DU PROFIL DE PERSONNALISATION
    ////////////////////////////////////////////////////////////
    if (!mounted) return;

    setState(() {
      if (isFavorite) {
        _favoriteArticleUrls.add(url);
        _applyFeedbackToProfile(article, 1);
      } else {
        _favoriteArticleUrls.remove(url);
        _applyFeedbackToProfile(article, -1);
      }

      _refreshVisibleArticles();
    });

    // Conservation du système de recommandations existant.
    await _persistExplicitInteractions();

    if (!mounted) return;

    ////////////////////////////////////////////////////////////
    /// NOTIFICATION
    ////////////////////////////////////////////////////////////
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isFavorite ? "Ajouté aux favoris ❤️" : "Supprimé des favoris 🗑️",
        ),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  Future<void> hideArticleSource(Article article) async {
    final source = article.source.trim();
    if (source.isEmpty) return;
    setState(() {
      _hiddenSources.add(source);
      _refreshVisibleArticles();
    });
    await _persistExplicitInteractions();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('La source « $source » est masquée.'),
        action: SnackBarAction(
          label: 'Annuler',
          onPressed: () {
            setState(() {
              _hiddenSources.remove(source);
              _refreshVisibleArticles();
            });
            unawaited(_persistExplicitInteractions());
          },
        ),
      ),
    );
  }

  double _explicitFeedbackForArticle(Article article) {
    final provider = _providerFeedbackScores[article.source.trim()] ?? 0;
    final themeKey = article.categorie.trim().toLowerCase().isNotEmpty
        ? article.categorie.trim().toLowerCase()
        : widget.themeKey.trim().toLowerCase();
    final theme = _themeFeedbackScores[themeKey] ?? 0;
    final words = _tokens('${article.titre} ${article.subtitle}');
    final keyword = words.fold<int>(
      0,
      (sum, word) => sum + (_feedbackKeywordScores[word] ?? 0),
    );
    final keywordAverage = words.isEmpty ? 0.0 : keyword / words.length;
    return (provider * 1.5 + theme * 1.5 + keywordAverage * 2.0)
        .clamp(-30.0, 30.0)
        .toDouble();
  }

  DateTime? _parsePublicationDate(dynamic raw) {
    if (raw == null) return null;
    if (raw is num) {
      final millis = raw.toInt();
      return DateTime.fromMillisecondsSinceEpoch(
        millis < 100000000000 ? millis * 1000 : millis,
      );
    }
    return DateTime.tryParse(raw.toString());
  }

  DateTime? _publicationFromJson(Map<String, dynamic> json) {
    for (final key in [
      'date_publication',
      'publishedAt',
      'published_at',
      'pubDate',
      'publicationDate',
      'date',
      'createdAt',
    ]) {
      final date = _parsePublicationDate(json[key]);
      if (date != null) return date;
    }
    return null;
  }

  double _providerAffinity(String provider) {
    final counts = _providerReads.map((key, dates) => MapEntry(
          key,
          dates.where((d) => DateTime.now().difference(d).inDays < 30).length,
        ));
    final maxCount = counts.isEmpty ? 0 : counts.values.reduce(math.max);
    final readingScore = maxCount <= 0
        ? 50.0
        : (25.0 + 75.0 * (counts[provider] ?? 0) / maxCount)
            .clamp(0.0, 100.0)
            .toDouble();

    // Le fournisseur choisi dans la liste est une source suivie.
    // Son poids manuel/intelligent représente le niveau de préférence.
    final followedScore = activeProviders.contains(provider)
        ? effectiveWeightFor(provider) * 20.0
        : 35.0;

    return (readingScore * 0.65 + followedScore * 0.35)
        .clamp(0.0, 100.0)
        .toDouble();
  }

  double _themeAffinityForArticle(Article article) {
    if (_themeReadCount.isEmpty) return 50.0;

    final maxCount = _themeReadCount.values.reduce(math.max);
    if (maxCount <= 0) return 50.0;

    final articleCategory = article.categorie.trim().toLowerCase();
    final currentTheme = widget.themeKey.trim().toLowerCase();
    final categoryCount = _themeReadCount[articleCategory] ?? 0;
    final pageThemeCount = _themeReadCount[currentTheme] ?? 0;
    final interest = math.max(categoryCount, pageThemeCount);

    if (interest == 0) return 50.0;
    return (20.0 + 80.0 * interest / maxCount).clamp(0.0, 100.0).toDouble();
  }

  double _freshness(Article article) {
    final published = _articlePublicationDates[article.href.trim()];

    if (published == null) {
      return 50.0;
    }

    final double hours = DateTime.now().difference(published).inMinutes / 60.0;

    if (hours <= 0.0) {
      return 100.0;
    }

    final double freshnessScore =
        100.0 * math.pow(0.5, hours / 36.0).toDouble();

    return freshnessScore.clamp(0.0, 100.0).toDouble();
  }

  double _historyAffinity(Article article) {
    if (_keywordInterests.isEmpty) return 50;
    final tokens = _tokens('${article.titre} ${article.subtitle}');
    if (tokens.isEmpty) return 50;
    final maxInterest = _keywordInterests.values.reduce(math.max);
    if (maxInterest <= 0) return 50;
    final matches = tokens
        .map((t) => _keywordInterests[t] ?? 0)
        .where((n) => n > 0)
        .toList();
    if (matches.isEmpty) return 20;
    final strongest = matches.reduce(math.max);
    return (20.0 + 80.0 * strongest / maxInterest).clamp(0.0, 100.0).toDouble();
  }

  double _diversity(String provider, List<Article> displayed) {
    if (displayed.isEmpty) return 100;
    final recent = displayed.length <= 10
        ? displayed
        : displayed.sublist(displayed.length - 10);
    final same = recent.where((a) => a.source == provider).length;
    return (100.0 * (1.0 - same / recent.length)).clamp(0.0, 100.0).toDouble();
  }

  double calculateArticleRelevance(Article article, List<Article> displayed) {
    final score = 0.25 * _providerAffinity(article.source) +
        0.25 * _themeAffinityForArticle(article) +
        0.20 * _freshness(article) +
        0.15 * _historyAffinity(article) +
        0.15 * _diversity(article.source, displayed) +
        _explicitFeedbackForArticle(article);
    return score.clamp(0.0, 100.0).toDouble();
  }

  Future<void> setRelevanceRankingEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(relevanceRankingKey, enabled);
    if (!mounted) return;
    setState(() {
      relevanceRankingEnabled = enabled;
      _refreshVisibleArticles();
    });
  }

  String get intelligentModeKey =>
      'news_intelligent_mode_${widget.sectionKey}_${widget.themeKey}';
  // Historique transversal : les interactions dans un thème enrichissent
  // aussi les recommandations des autres thèmes.
  String get readingHistoryKey => 'news_reading_history_v1';
  String get recordedReadsKey => 'news_recorded_urls_v1';

  Future<void> loadIntelligentPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    intelligentMode = prefs.getBool(intelligentModeKey) ?? false;
    try {
      final raw = prefs.getString(readingHistoryKey);
      if (raw != null) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _providerReads.clear();
        for (final entry in decoded.entries) {
          final dates = (entry.value as List)
              .map((v) => DateTime.tryParse(v.toString()))
              .whereType<DateTime>()
              .toList();
          _providerReads[entry.key] = dates;
        }
      }
      _recordedReads.addAll(prefs.getStringList(recordedReadsKey) ?? []);
      _pruneReadingHistory();
    } catch (error) {
      debugPrint('Historique de lecture invalide : $error');
    }
  }

  void _pruneReadingHistory() {
    final cutoff = DateTime.now().subtract(const Duration(days: 30));
    for (final dates in _providerReads.values) {
      dates.removeWhere((date) => date.isBefore(cutoff));
    }
  }

  // Les 7 derniers jours comptent double ; les jours 8 à 30 comptent simple.
  // Un a priori de poids 2 limite la sur-personnalisation au début.
  int intelligentWeightFor(String provider) {
    final now = DateTime.now();
    final dates = _providerReads[provider] ?? <DateTime>[];
    double score = 0;
    for (final date in dates) {
      final age = now.difference(date).inDays;
      if (age >= 0 && age < 7)
        score += 2;
      else if (age >= 7 && age < 30) score += 1;
    }
    if (score >= 20) return 5;
    if (score >= 10) return 4;
    if (score >= 4) return 3;
    return 2;
  }

  int effectiveWeightFor(String provider) =>
      intelligentMode ? intelligentWeightFor(provider) : weightFor(provider);

  Future<void> recordArticleRead(Article article) async {
    final url = article.href.trim();
    if (url.isEmpty || !_recordedReads.add(url)) return;
    final source = article.source;
    _providerReads.putIfAbsent(source, () => <DateTime>[]).add(DateTime.now());
    _pruneReadingHistory();
    final pageTheme = widget.themeKey.trim().toLowerCase();
    _themeReadCount[pageTheme] = (_themeReadCount[pageTheme] ?? 0) + 1;
    // La catégorie de l'article affine les préférences au-delà du thème de page.
    final articleTheme = article.categorie.trim().toLowerCase();
    if (articleTheme.isNotEmpty) {
      _themeReadCount[articleTheme] = (_themeReadCount[articleTheme] ?? 0) + 1;
    }
    for (final token in _tokens('${article.titre} ${article.subtitle}')) {
      _keywordInterests[token] = (_keywordInterests[token] ?? 0) + 1;
    }
    // Borne le profil local.
    if (_keywordInterests.length > 600) {
      final sorted = _keywordInterests.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      _keywordInterests
        ..clear()
        ..addEntries(sorted.take(400));
    }
    await _saveRelevanceProfile();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        readingHistoryKey,
        jsonEncode(
          _providerReads.map((key, value) => MapEntry(
                key,
                value.map((date) => date.toIso8601String()).toList(),
              )),
        ));
    // Limite le stockage local des URL enregistrées.
    if (_recordedReads.length > 3000) {
      _recordedReads.remove(_recordedReads.first);
    }
    await prefs.setStringList(recordedReadsKey, _recordedReads.toList());
  }

  Future<void> setIntelligentMode(bool enabled) async {
    if (intelligentMode == enabled) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(intelligentModeKey, enabled);
    if (!mounted) return;
    setState(() {
      intelligentMode = enabled;
      // Les articles déjà visibles restent à leur place. Les nouveaux lots
      // utilisent les poids du mode sélectionné.
      _remainingCredits.clear();
    });
  }

  bool _loadingBatch = false;
  int _generation = 0;
  bool _providersDialogOpen = false;
  bool isLoading = false;
  bool get hasMore => activeProviders.any((p) => providerHasMore[p] ?? true);
  String get sessionKey => "providers_theme_${widget.themeKey}";

  String get filterKey => "filters_${widget.themeKey}";

  final String seenKey = "seen_articles_urls";

  final ScrollController _scrollController = ScrollController();

  ////////////////////////////////////////////////////////////
  /// 🔥 FILTER STATE
  ////////////////////////////////////////////////////////////
  List<String> savedProviders = [];
  List<String> savedTags = [];
  String savedKeyword = "";

  ////////////////////////////////////////////////////////////
  /// INIT
  ////////////////////////////////////////////////////////////
  @override
  void initState() {
    super.initState();

    _initializePage();

    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 200 &&
          !_loadingBatch &&
          hasMore) {
        fetchArticlesSequential(activeProviders);
      }
    });
  }

  Future<void> _initializePage() async {
    await loadFilters();
    await loadProviderWeights();
    await loadIntelligentPreferences();
    await _loadRelevanceProfile();
    await _loadExplicitInteractions();
    if (!mounted) return;
    await loadProvidersIfNeeded();
  }

  @override
  void dispose() {
    _generation++;
    _scrollController.dispose();
    super.dispose();
  }

  DateTime? _dateForArticle(Article article) =>
      _articlePublicationDates[article.href.trim()];

  void _sortPersonalizedArticles(List<Article> list) {
    // Calculer les scores à partir du profil et de la diversité du lot.
    // Le tri ne modifie pas les pages déjà demandées aux fournisseurs.
    final scores = <String, double>{};
    for (final article in list) {
      scores[article.href.trim()] = calculateArticleRelevance(article, list);
    }
    _articleScores.addAll(scores);

    list.sort((a, b) {
      final scoreA = scores[a.href.trim()] ?? 50.0;
      final scoreB = scores[b.href.trim()] ?? 50.0;
      final byScore = scoreB.compareTo(scoreA);
      if (byScore != 0) return byScore;

      final dateA = _dateForArticle(a);
      final dateB = _dateForArticle(b);
      if (dateA == null && dateB == null) return 0;
      if (dateA == null) return 1;
      if (dateB == null) return -1;
      return dateB.compareTo(dateA);
    });
  }

  void _sortRecentArticles(List<Article> list) {
    list.sort((a, b) {
      final dateA = _dateForArticle(a);
      final dateB = _dateForArticle(b);
      if (dateA == null && dateB == null) return 0;
      if (dateA == null) return 1;
      if (dateB == null) return -1;
      return dateB.compareTo(dateA);
    });
  }

  Future<void> setPersonalizedFeedMode(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(personalizedFeedModeKey, enabled);
    if (!mounted) return;
    setState(() {
      personalizedFeedEnabled = enabled;
      _refreshVisibleArticles();
    });
  }

  void _refreshVisibleArticles() {
    final keyword = savedKeyword.trim().toLowerCase();
    articles = articlesTemp.where((a) {
      final matchesKeyword = keyword.isEmpty ||
          a.titre.toLowerCase().contains(keyword) ||
          a.subtitle.toLowerCase().contains(keyword);
      final matchesProvider =
          (savedProviders.isEmpty || savedProviders.contains(a.source)) &&
              !_hiddenSources.contains(a.source.trim());
      final matchesTag = savedTags.isEmpty || savedTags.contains(a.categorie);
      final notRejected = !_notInterestedArticleUrls.contains(a.href.trim());
      return matchesKeyword && matchesProvider && matchesTag && notRejected;
    }).toList();

    if (personalizedFeedEnabled && relevanceRankingEnabled) {
      _sortPersonalizedArticles(articles);
    } else {
      _sortRecentArticles(articles);
    }
  }

  void _resetPagination(List<String> providers) {
    _generation++;
    activeProviders = providers.toSet().toList();
    providerPages.clear();
    providerHasMore.clear();
    for (final provider in activeProviders) {
      providerPages[provider] = 1;
      providerHasMore[provider] = true;
    }
    articlesTemp = [];
    articles = [];
    _pendingByProvider.clear();
    _knownArticleUrls.clear();
    _articlePublicationDates.clear();
    _articleScores.clear();
    _nextProviderIndex = 0;
    _remainingCredits.clear();
  }

  Future<Set<String>> getSeenUrls() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(seenKey) ?? [];
    return list.toSet();
  }

  Future<void> saveSeenUrls(Set<String> urls) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(seenKey, urls.toList());
  }

  ////////////////////////////////////////////////////////////
  /// 💾 SAVE FILTERS
  ////////////////////////////////////////////////////////////
  Future<void> saveFilters({
    required List<String> providers,
    required List<String> tags,
    required String keyword,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    final data = {
      "providers": providers,
      "tags": tags,
      "keyword": keyword,
    };

    await prefs.setString(filterKey, jsonEncode(data));

    print("💾 Filtres sauvegardés");
  }

  ////////////////////////////////////////////////////////////
  /// 📦 LOAD FILTERS
  ////////////////////////////////////////////////////////////
  Future<void> loadFilters() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(filterKey);

    if (data == null) return;

    final decoded = jsonDecode(data);

    savedProviders = List<String>.from(decoded['providers'] ?? []);
    savedTags = List<String>.from(decoded['tags'] ?? []);
    savedKeyword = decoded['keyword'] ?? "";

    print("📦 Filtres chargés:");
    print(savedProviders);
    print(savedTags);
    print(savedKeyword);
  }

  ////////////////////////////////////////////////////////////
  /// 🧼 RESET FILTERS
  ////////////////////////////////////////////////////////////
  Future<void> resetFilters() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(filterKey);

    setState(() {
      savedProviders = [];
      savedTags = [];
      savedKeyword = "";
      _refreshVisibleArticles();
    });

    print("🧼 Filtres reset");
  }

  ////////////////////////////////////////////////////////////
  /// ⚡ APPLY SAVED FILTERS AUTO
  ////////////////////////////////////////////////////////////
  void applySavedFilters() {
    if (!mounted) return;
    setState(_refreshVisibleArticles);
  }

  ////////////////////////////////////////////////////////////

  double getResponsiveFontSize(BuildContext context, String typeTexte) {
    double width = MediaQuery.of(context).size.width;

    switch (typeTexte) {
      case 'titre':
        if (width < 600) return 16;
        if (width < 1024) return 22;
        return 26;

      case 'subtitle':
        if (width < 600) return 13;
        if (width < 1024) return 18;
        return 22;

      default:
        return 14; // sécurité
    }
  }

////////////////////////////////////////////////////////////
  /// 🔥 Sessions providers
////////////////////////////////////////////////////////////
  Future<List<String>> getSavedProviders() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(sessionKey);

    if (data == null) return [];

    final decoded = json.decode(data);
    return List<String>.from(decoded['providers'] ?? []);
  }

  // Les fournisseurs sélectionnés sont les sources suivies par l'utilisateur.
  Future<void> saveProviders(List<String> providers) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      sessionKey,
      json.encode({"providers": providers}),
    );
  }

////////////////////////////////////////////////////////////
  ///  🚀 ✅ 3. FETCH PROVIDERS + MODAL
////////////////////////////////////////////////////////////
  ///
  Future<void> loadProvidersIfNeeded() async {
    final saved = await getSavedProviders();
    if (!mounted) return;
    if (saved.isNotEmpty) {
      if (activeProviders.isEmpty) {
        setState(() => _resetPagination(saved));
      }
      await fetchArticlesSequential(activeProviders);
    } else if (!_providersDialogOpen) {
      await loadProviders();
    }
  }

  Future<void> loadProviders() async {
    if (_providersDialogOpen) return;
    _providersDialogOpen = true;
    try {
      final response = await http
          .post(
            Uri.parse(
                'https://backend-node-js-mega-news-mobile-six.vercel.app/api/gestion_app/getListeProvidersByTheme'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'key_section': widget.sectionKey,
              'key_theme': widget.themeKey,
            }),
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200)
        throw Exception('HTTP ${response.statusCode}');
      final decoded = jsonDecode(response.body);
      if (decoded['reponse'] != true || decoded['data'] is! List) {
        throw Exception('Liste des fournisseurs invalide');
      }
      if (!mounted) return;
      final providers = (decoded['data'] as List)
          .map((p) => p['host'].toString())
          .toSet()
          .toList();
      final selected = activeProviders.toSet();
      final draftWeights = Map<String, int>.from(providerWeights);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, updateDialog) => AlertDialog(
            title: const Text('Choisir les sources'),
            content: SizedBox(
              width: double.maxFinite,
              child: ListView(
                shrinkWrap: true,
                children: [
                  SwitchListTile(
                    title: const Text('Mode intelligent'),
                    subtitle: const Text(
                        'Adapter les priorités aux lectures des 30 derniers jours'),
                    value: intelligentMode,
                    onChanged: (value) async {
                      await setIntelligentMode(value);
                      if (dialogContext.mounted) updateDialog(() {});
                    },
                  ),
                  const Divider(),
                  ...providers
                      .map((host) => Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CheckboxListTile(
                                title: Text(host),
                                value: selected.contains(host),
                                onChanged: (value) => updateDialog(() {
                                  if (value == true) {
                                    selected.add(host);
                                  } else {
                                    selected.remove(host);
                                  }
                                }),
                              ),
                              if (selected.contains(host))
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16),
                                  child: Row(children: [
                                    Text(intelligentMode ? 'Auto' : 'Priorité'),
                                    Expanded(
                                        child: Slider(
                                      min: 1,
                                      max: 5,
                                      divisions: 4,
                                      value: (intelligentMode
                                              ? intelligentWeightFor(host)
                                              : (draftWeights[host] ?? 1))
                                          .toDouble(),
                                      label:
                                          '${intelligentMode ? intelligentWeightFor(host) : (draftWeights[host] ?? 1)}',
                                      onChanged: intelligentMode
                                          ? null
                                          : (value) => updateDialog(() {
                                                draftWeights[host] =
                                                    value.round();
                                              }),
                                    )),
                                    Text(
                                        '${intelligentMode ? intelligentWeightFor(host) : (draftWeights[host] ?? 1)}/5'),
                                  ]),
                                ),
                            ],
                          ))
                      .toList(),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Annuler'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Valider'),
              ),
            ],
          ),
        ),
      );
      if (!mounted || confirmed != true) return;
      final chosen = selected.toList();
      final weightsChanged = chosen.any(
        (host) => weightFor(host) != (draftWeights[host] ?? 1),
      );
      providerWeights
        ..clear()
        ..addAll(draftWeights);
      await saveProviderWeights();
      await saveProviders(chosen);
      if (!mounted) return;
      // Une sélection différente redémarre chaque source en page 1.
      if (chosen.join('|') != activeProviders.join('|') || weightsChanged) {
        setState(() => _resetPagination(chosen));
        await fetchArticlesSequential(chosen);
      }
    } catch (error) {
      debugPrint('Erreur fournisseurs : $error');
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Impossible de charger les sources : $error')),
        );
    } finally {
      _providersDialogOpen = false;
    }
  }

  // 🚀 ✅ 4. FETCH SÉQUENTIEL (🔥 IMPORTANT)
  Future<void> fetchArticlesSequential(List<String> providers) async {
    if (_loadingBatch || providers.isEmpty) return;
    _loadingBatch = true;
    final generation = _generation;
    if (mounted) setState(() => isLoading = true);
    try {
      for (final provider in providers.toSet()) {
        if (!mounted || generation != _generation) break;
        if (providerHasMore[provider] == false) continue;
        await fetchArticlesByProvider(provider, generation: generation);
        if (mounted && generation == _generation) {
          await Future.delayed(const Duration(milliseconds: 800));
        }
      }
      // Publier un lot équilibré seulement après avoir interrogé les sources.
      if (mounted && generation == _generation) {
        setState(() {
          _drainBalancedQueues();
          _refreshVisibleArticles();
        });
      }
    } finally {
      _loadingBatch = false;
      if (mounted) setState(() => isLoading = false);
      // Si les sources ont changé pendant le chargement, démarrer le nouveau lot.
      if (mounted && generation != _generation && activeProviders.isNotEmpty) {
        Future.microtask(() => fetchArticlesSequential(activeProviders));
      }
    }
  }

  Future<void> fetchArticlesByProvider(String provider,
      {int? generation}) async {
    final requestGeneration = generation ?? _generation;
    if (loadingProviders.contains(provider) ||
        providerHasMore[provider] == false) return;
    loadingProviders.add(provider);
    try {
      final page = providerPages[provider] ?? 1;
      final response = await http
          .post(
            Uri.parse(
                'https://backend-node-js-mega-news-mobile-six.vercel.app/api/gestion_app/getListeNewArticlesBThemeAndSource'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'keySection': widget.sectionKey,
              'keyTheme': widget.themeKey,
              'nameProvider': provider,
              'numPage': page,
            }),
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200)
        throw Exception('HTTP ${response.statusCode}');
      final decoded = jsonDecode(response.body);
      if (decoded['reponse'] != true || decoded['listArticles'] is! List) {
        throw Exception('Réponse articles invalide');
      }
      final rawArticles = decoded['listArticles'] as List;
      final fetched = rawArticles.map((e) => Article.fromJson(e)).toList();
      if (!mounted || requestGeneration != _generation) return;
      final seenUrls = await getSeenUrls();
      if (!mounted || requestGeneration != _generation) return;
      final pending =
          _pendingByProvider.putIfAbsent(provider, () => <Article>[]);
      for (var i = 0; i < fetched.length; i++) {
        final article = fetched[i];
        final url = article.href.trim();
        if (url.isEmpty || !_knownArticleUrls.add(url)) continue;
        article.isNew = !seenUrls.contains(url);
        final raw = rawArticles[i];
        if (raw is Map) {
          _articlePublicationDates[url] =
              _publicationFromJson(Map<String, dynamic>.from(raw));
        }
        pending.add(article);
        seenUrls.add(url);
      }
      await saveSeenUrls(seenUrls);
      if (!mounted || requestGeneration != _generation) return;
      setState(() {
        providerPages[provider] = page + 1;
        providerHasMore[provider] = fetched.isNotEmpty;
      });
    } catch (error) {
      debugPrint('Erreur articles $provider : $error');
      if (mounted && requestGeneration == _generation) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur de chargement ($provider)')),
        );
      }
    } finally {
      loadingProviders.remove(provider);
    }
  }

  // Weighted Round Robin avec crédits persistants entre lots.
  // Le curseur ne revient pas au premier fournisseur après chaque lot.
  // Une source sans article est ignorée pour le lot courant.
  // Les cartes déjà affichées ne sont jamais déplacées.
  void _drainBalancedQueues() {
    if (activeProviders.isEmpty) return;
    final count = activeProviders.length;
    bool hasPending() => activeProviders.any(
          (p) => _pendingByProvider[p]?.isNotEmpty ?? false,
        );

    while (hasPending()) {
      // Commencer un nouveau cycle uniquement lorsque tous les crédits
      // du cycle précédent ont été consommés ou abandonnés.
      if (_remainingCredits.values.every((credits) => credits <= 0)) {
        for (final provider in activeProviders) {
          _remainingCredits[provider] = effectiveWeightFor(provider);
        }
      }

      bool emitted = false;
      for (int step = 0; step < count; step++) {
        final index = (_nextProviderIndex + step) % count;
        final provider = activeProviders[index];
        final queue = _pendingByProvider[provider];
        final credits = _remainingCredits[provider] ?? 0;
        if (credits <= 0) continue;
        if (queue == null || queue.isEmpty) {
          // Ne pas bloquer le cycle en attendant un fournisseur épuisé.
          _remainingCredits[provider] = 0;
          continue;
        }
        // Choisir le meilleur article de cette source au moment de l'émission.
        // La diversité dépend des dix derniers articles effectivement affichés.
        var bestIndex = 0;
        if (relevanceRankingEnabled) {
          var bestScore = -1.0;
          for (var i = 0; i < queue.length; i++) {
            final candidateScore =
                calculateArticleRelevance(queue[i], articlesTemp);
            if (candidateScore > bestScore) {
              bestScore = candidateScore;
              bestIndex = i;
            }
          }
        }
        final chosen = queue.removeAt(bestIndex);
        _articleScores[chosen.href.trim()] =
            calculateArticleRelevance(chosen, articlesTemp);
        articlesTemp.add(chosen);
        _remainingCredits[provider] = credits - 1;
        _nextProviderIndex = (index + 1) % count;
        emitted = true;
        break;
      }
      if (!emitted) {
        // Fin du cycle : le prochain passage recrée les crédits.
        for (final provider in activeProviders) {
          _remainingCredits[provider] = 0;
        }
      }
    }
  }

////////////////////////////////////////////////////////////
  /// 🔥 API CALL + PAGINATION
////////////////////////////////////////////////////////////
  Future<void> fetchArticles() async {
    await fetchArticlesSequential(activeProviders);
  }

////////////////////////////////////////////////////////////
  /// 🔥 IA SCORING (simple version)
////////////////////////////////////////////////////////////

  ////////////////////////////////////////////////////////////
  /// 🔥 Filtre la liste suivant le provider
////////////////////////////////////////////////////////////

  void applyFilter({
    required List<String> providers,
    required List<String> tags,
    required String keyword,
  }) {
    if (!mounted) return;
    setState(() {
      savedProviders = List<String>.from(providers);
      savedTags = List<String>.from(tags);
      savedKeyword = keyword.trim().toLowerCase();
      _refreshVisibleArticles();
    });
  }

  void FiltreListeNews() {
    List<String> selectedProviders = List.from(savedProviders);
    List<String> selectedTags = List.from(savedTags);
    String keyword = savedKeyword;

    final TextEditingController searchController =
        TextEditingController(text: savedKeyword);

    final allProviders = articlesTemp.map((e) => e.source).toSet().toList();

    final allTags = articlesTemp.map((e) => e.categorie).toSet().toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateModal) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ////////////////////////////////////////////////////////////
                    /// HEADER
                    ////////////////////////////////////////////////////////////
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const SizedBox(height: 15),

                    const Text(
                      "🔎 Filtrer les articles",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 20),

                    ////////////////////////////////////////////////////////////
                    /// 🔍 SEARCH KEYWORD
                    ////////////////////////////////////////////////////////////
                    TextField(
                      controller: searchController,
                      decoration: const InputDecoration(
                        labelText: "Mot clé (titre, contenu...)",
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (value) {
                        keyword = value.toLowerCase();
                      },
                    ),

                    const SizedBox(height: 20),

                    ////////////////////////////////////////////////////////////
                    /// PROVIDERS
                    ////////////////////////////////////////////////////////////
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "Sources",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),

                    Wrap(
                      spacing: 8,
                      children: allProviders.map((provider) {
                        final isSelected = selectedProviders.contains(provider);

                        return FilterChip(
                          label: Text(provider),
                          selected: isSelected,
                          onSelected: (val) {
                            setStateModal(() {
                              if (val) {
                                selectedProviders.add(provider);
                              } else {
                                selectedProviders.remove(provider);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 20),

                    ////////////////////////////////////////////////////////////
                    /// TAGS
                    ////////////////////////////////////////////////////////////
                    /*   const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "Tags / Catégories",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),

                    Wrap(
                      spacing: 8,
                      children: allTags.map((tag) {
                        final isSelected = selectedTags.contains(tag);

                        return FilterChip(
                          label: Text(tag),
                          selected: isSelected,
                          onSelected: (val) {
                            setStateModal(() {
                              if (val) {
                                selectedTags.add(tag);
                              } else {
                                selectedTags.remove(tag);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 20),*/

                    ////////////////////////////////////////////////////////////
                    /// BUTTONS
                    ////////////////////////////////////////////////////////////
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              await resetFilters();
                              Navigator.pop(context);
                            },
                            child: const Text("Reset"),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () async {
                              applyFilter(
                                providers: selectedProviders,
                                tags: selectedTags,
                                keyword: keyword,
                              );

                              await saveFilters(
                                providers: selectedProviders,
                                tags: selectedTags,
                                keyword: keyword,
                              );

                              Navigator.pop(context);
                            },
                            child: const Text("Appliquer"),
                          ),
                        ),
                      ],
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

////////////////////////////////////////////////////////////
  /// 🔥 OPEN ARTICLE
////////////////////////////////////////////////////////////
  Future<void> openArticle(String url) async {
    final Uri uri = Uri.parse(url);
    /* if (!await launchUrl(uri)) {
      throw Exception('Impossible d\'ouvrir $url');
    }*/
  }

  // ================= MENU =================
  void openActionMenu() async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: const Icon(Icons.list, color: Colors.deepPurple),
                title: const Text("Afficher la liste des fournisseurs"),
                onTap: () {
                  Navigator.pop(context);
                  loadProviders();
                },
              ),
              const SizedBox(height: 20),
              SwitchListTile(
                secondary: const Icon(Icons.person_pin_circle,
                    color: Colors.deepPurple),
                title: const Text('Activer le fil « Pour vous »'),
                subtitle: const Text('Thèmes, sources, fraîcheur et lectures'),
                value: personalizedFeedEnabled,
                onChanged: (value) {
                  Navigator.pop(context);
                  setPersonalizedFeedMode(value);
                },
              ),
              SwitchListTile(
                secondary:
                    const Icon(Icons.auto_awesome, color: Colors.deepPurple),
                title: const Text('Classement pertinent (0–100)'),
                subtitle: const Text('Appliqué aux prochains articles chargés'),
                value: relevanceRankingEnabled,
                onChanged: (value) {
                  Navigator.pop(context);
                  setRelevanceRankingEnabled(value);
                },
              ),
              ListTile(
                leading: const Icon(Icons.visibility_off_outlined,
                    color: Colors.deepPurple),
                title: const Text('Gérer les sources masquées'),
                subtitle: Text('${_hiddenSources.length} source(s) masquée(s)'),
                onTap: () {
                  Navigator.pop(context);
                  manageHiddenSources();
                },
              ),
              ListTile(
                leading: const Icon(Icons.list, color: Colors.deepPurple),
                title: const Text("Filtrer la liste des articles "),
                onTap: () {
                  Navigator.pop(context);
                  FiltreListeNews();
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  openChatModal() {}

  Future<void> manageHiddenSources() async {
    if (_hiddenSources.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aucune source masquée.')),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refreshDialog) => AlertDialog(
          title: const Text('Sources masquées'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: _hiddenSources.map((source) {
                return ListTile(
                  title: Text(source),
                  trailing: IconButton(
                    tooltip: 'Réafficher cette source',
                    icon: const Icon(Icons.visibility_outlined),
                    onPressed: () {
                      setState(() {
                        _hiddenSources.remove(source);
                        _refreshVisibleArticles();
                      });
                      unawaited(_persistExplicitInteractions());
                      refreshDialog(() {});
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Fermer'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _articleActionButton({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, color: color, size: 18),
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints.tightFor(width: 36, height: 36),
      padding: EdgeInsets.zero,
    );
  }

////////////////////////////////////////////////////////////
  /// 🔥 UI
////////////////////////////////////////////////////////////
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const SideMenu(),
      appBar: AppBar(
        title: Text(
          widget.sectionValue.toUpperCase(),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.deepPurple,
        iconTheme: const IconThemeData(
            color: Colors.white), // 🔥 pour icônes back + autres
        actions: [
          // 🔥 MENU
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: openActionMenu,
          ),

          // 🔥 CHATBOT
          IconButton(
            icon: const Icon(Icons.smart_toy),
            onPressed: openChatModal,
          ),
        ],
      ),
      body: Column(
        children: [
          ////////////////////////////////////////////////////////////
          /// 🔥 HEADER
          ////////////////////////////////////////////////////////////
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFF6A1B9A), // 🔥 meilleur contraste
                  Colors.deepPurple
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Text(
              "🔥 ${widget.themeValue}",
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          // Sélecteur du fil personnalisé ou chronologique.
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    avatar: const Icon(Icons.auto_awesome, size: 18),
                    label: const Text('Pour vous'),
                    selected: personalizedFeedEnabled,
                    onSelected: (selected) {
                      if (selected) setPersonalizedFeedMode(true);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    avatar: const Icon(Icons.schedule, size: 18),
                    label: const Text('Récent'),
                    selected: !personalizedFeedEnabled,
                    onSelected: (selected) {
                      if (selected) setPersonalizedFeedMode(false);
                    },
                  ),
                ),
              ],
            ),
          ),

          ////////////////////////////////////////////////////////////
          /// 🔥 LIST
          ////////////////////////////////////////////////////////////
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              itemCount: articles.length + 1,
              itemBuilder: (context, index) {
                ////////////////////////////////////////////////////////////
                /// 🔥 ARTICLE CARD
                ////////////////////////////////////////////////////////////
                if (index < articles.length) {
                  final article = articles[index];

                  return GestureDetector(
                    onTap: () {
                      // Une ouverture d'article compte comme une lecture, une
                      // seule fois par URL sur cet appareil.
                      unawaited(recordArticleRead(article));
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ArticleDetailPage(
                            titre: article.titre,
                            subtitle: article.subtitle,
                            url: article.href,
                            image: article.image,
                            theme: widget.themeKey,
                            provider: article.source,
                          ),
                        ),
                      );

                      setState(() {
                        article.isNew = false;
                      });
                    },

                    ////////////////////////////////////////////////////////////
                    /// 🔥 STACK (IMAGE + BADGE + CONTENT)
                    ////////////////////////////////////////////////////////////
                    child: Container(
                      margin: const EdgeInsets.all(10),
                      height: 220,
                      child: Stack(
                        children: [
                          ////////////////////////////////////////////////////////////
                          /// IMAGE BACKGROUND
                          ////////////////////////////////////////////////////////////
                          ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: Image.network(
                              article.image,
                              width: double.infinity,
                              height: 220,
                              fit: BoxFit.cover,
                            ),
                          ),

                          ////////////////////////////////////////////////////////////
                          /// 🔥 BADGE NEW
                          ////////////////////////////////////////////////////////////
                          if (article.isNew)
                            Positioned(
                              top: 12,
                              right: 12,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  borderRadius: BorderRadius.circular(10),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.3),
                                      blurRadius: 6,
                                    )
                                  ],
                                ),
                                child: const Text(
                                  "🔥 NEW",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),

                          ////////////////////////////////////////////////////////////
                          /// OVERLAY + CONTENT
                          ////////////////////////////////////////////////////////////
                          Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              gradient: LinearGradient(
                                colors: [
                                  Colors.black.withOpacity(0.75),
                                  Colors.transparent
                                ],
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                              ),
                            ),
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                ////////////////////////////////////////////////////
                                /// TITLE
                                ////////////////////////////////////////////////////
                                Text(
                                  article.titre,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize:
                                        getResponsiveFontSize(context, 'titre'),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),

                                const SizedBox(height: 6),

                                ////////////////////////////////////////////////////
                                /// SUBTITLE
                                ////////////////////////////////////////////////////
                                Text(
                                  article.subtitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: getResponsiveFontSize(
                                        context, 'subtitle'),
                                  ),
                                ),

                                const SizedBox(height: 8),

                                ////////////////////////////////////////////////////
                                /// FOOTER
                                ////////////////////////////////////////////////////
                                Row(
                                  children: [
                                    Text(
                                      article.source,
                                      style: const TextStyle(
                                        color: Colors.orange,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const Spacer(),
                                    if (personalizedFeedEnabled &&
                                        relevanceRankingEnabled)
                                      Text(
                                        '${(_articleScores[article.href.trim()] ?? 50).round()}/100',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.open_in_new,
                                      color: Colors.white,
                                      size: 16,
                                    )
                                  ],
                                )
                              ],
                            ),
                          ),
                          // Actions explicites : elles n'ouvrent pas l'article.
                          Positioned(
                            top: 8,
                            left: 8,
                            child: Material(
                              color: Colors.black.withOpacity(0.58),
                              borderRadius: BorderRadius.circular(24),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _articleActionButton(
                                    icon: _likedArticleUrls
                                            .contains(article.href.trim())
                                        ? Icons.thumb_up
                                        : Icons.thumb_up_outlined,
                                    color: _likedArticleUrls
                                            .contains(article.href.trim())
                                        ? Colors.lightGreenAccent
                                        : Colors.white,
                                    tooltip: 'J’aime cet article',
                                    onPressed: () => toggleArticleLike(article),
                                  ),
                                  _articleActionButton(
                                    icon: Icons.thumb_down_alt_outlined,
                                    color: _notInterestedArticleUrls
                                            .contains(article.href.trim())
                                        ? Colors.orangeAccent
                                        : Colors.white,
                                    tooltip: 'Pas intéressé',
                                    onPressed: () => markNotInterested(article),
                                  ),
                                  _articleActionButton(
                                    icon: _favoriteArticleUrls
                                            .contains(article.href.trim())
                                        ? Icons.bookmark
                                        : Icons.bookmark_border,
                                    color: _favoriteArticleUrls
                                            .contains(article.href.trim())
                                        ? Colors.amberAccent
                                        : Colors.white,
                                    tooltip: 'Ajouter aux favoris',
                                    onPressed: () => toggleFavorite(article),
                                  ),
                                  _articleActionButton(
                                    icon: Icons.visibility_off_outlined,
                                    color: Colors.white,
                                    tooltip: 'Masquer cette source',
                                    onPressed: () => hideArticleSource(article),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                ////////////////////////////////////////////////////////////
                /// 🔥 LOADER
                ////////////////////////////////////////////////////////////
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: isLoading
                        ? const CircularProgressIndicator()
                        : const SizedBox(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
