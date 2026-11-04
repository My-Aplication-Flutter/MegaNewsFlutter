import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'dart:io';
import '../menu.dart';
import "article_detail_page.dart";
import "./../Models/Article.dart";
import "./ScrapArticlesByProvider.dart";
import "./articleDetailOffline.dart";
// import 'package:url_launcher/url_launcher.dart';

class ListeArticlesHorsLignePage extends StatefulWidget {
  const ListeArticlesHorsLignePage({super.key});

  @override
  State<ListeArticlesHorsLignePage> createState() =>
      _ListeArticlesHorsLigneState();
}

class _ListeArticlesHorsLigneState extends State<ListeArticlesHorsLignePage> {
  final String offlineKey = "offline_articles";

  List<Map<String, dynamic>> articles = [];
  List<Map<String, dynamic>> articlesTemp = [];
  bool isLoading = true;

  ////////////////////////////////////////////////////////////
  /// RECHERCHE ET FILTRES
  ////////////////////////////////////////////////////////////
  final TextEditingController searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String searchQuery = "";
  String selectedTheme = "Tous";
  String selectedProvider = "Toutes";

  List<String> get availableThemes {
    final values = <String>{"Tous"};
    for (final article in articlesTemp) {
      final value =
          (article['theme'] ?? article['categorie'] ?? '').toString().trim();
      if (value.isNotEmpty) values.add(value);
    }
    return values.toList()
      ..sort((a, b) {
        if (a == "Tous") return -1;
        if (b == "Tous") return 1;
        return a.compareTo(b);
      });
  }

  List<String> get availableProviders {
    final values = <String>{"Toutes"};
    for (final article in articlesTemp) {
      final value =
          (article['provider'] ?? article['source'] ?? '').toString().trim();
      if (value.isNotEmpty) values.add(value);
    }
    return values.toList()
      ..sort((a, b) {
        if (a == "Toutes") return -1;
        if (b == "Toutes") return 1;
        return a.compareTo(b);
      });
  }

  @override
  void initState() {
    super.initState();
    loadArticles();
  }

  @override
  void dispose() {
    searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void applyFilters() {
    final query = searchQuery.trim().toLowerCase();

    final filtered = articlesTemp.where((article) {
      final title = (article['title'] ?? '').toString().toLowerCase();
      final titre = (article['titre'] ?? '').toString().toLowerCase();
      final subtitle = (article['subtitle'] ?? '').toString().toLowerCase();
      final provider = (article['provider'] ?? article['source'] ?? '')
          .toString()
          .toLowerCase();
      final theme = (article['theme'] ?? article['categorie'] ?? '')
          .toString()
          .toLowerCase();

      final matchesKeyword = query.isEmpty ||
          title.contains(query) ||
          titre.contains(query) ||
          subtitle.contains(query) ||
          provider.contains(query) ||
          theme.contains(query);

      final articleProvider =
          (article['provider'] ?? article['source'] ?? '').toString().trim();
      final articleTheme =
          (article['theme'] ?? article['categorie'] ?? '').toString().trim();

      final matchesProvider =
          selectedProvider == "Toutes" || articleProvider == selectedProvider;
      final matchesTheme =
          selectedTheme == "Tous" || articleTheme == selectedTheme;

      return matchesKeyword && matchesProvider && matchesTheme;
    }).toList();

    if (!mounted) return;
    setState(() {
      articles = filtered;
    });
  }

  void resetFilters() {
    searchController.clear();
    setState(() {
      searchQuery = "";
      selectedTheme = "Tous";
      selectedProvider = "Toutes";
      articles = List<Map<String, dynamic>>.from(articlesTemp);
    });
  }

  Widget _buildSearchAndFilters() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Column(
        children: [
          TextField(
            controller: searchController,
            onChanged: (value) {
              searchQuery = value;
              applyFilters();
            },
            decoration: InputDecoration(
              hintText: "Rechercher par mot-clé...",
              prefixIcon: const Icon(Icons.search),
              suffixIcon: searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        searchController.clear();
                        searchQuery = "";
                        applyFilters();
                      },
                    )
                  : null,
              filled: true,
              fillColor: Colors.grey[200],
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: availableThemes.contains(selectedTheme)
                      ? selectedTheme
                      : "Tous",
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: "Thème",
                    filled: true,
                    fillColor: Colors.grey[200],
                    isDense: true,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  items: availableThemes
                      .map((theme) => DropdownMenuItem(
                            value: theme,
                            child: Text(theme, overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => selectedTheme = value);
                    applyFilters();
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: availableProviders.contains(selectedProvider)
                      ? selectedProvider
                      : "Toutes",
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: "Source",
                    filled: true,
                    fillColor: Colors.grey[200],
                    isDense: true,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  items: availableProviders
                      .map((provider) => DropdownMenuItem(
                            value: provider,
                            child:
                                Text(provider, overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => selectedProvider = value);
                    applyFilters();
                  },
                ),
              ),
              IconButton(
                tooltip: "Réinitialiser les filtres",
                onPressed: resetFilters,
                icon:
                    const Icon(Icons.filter_alt_off, color: Colors.deepPurple),
              ),
            ],
          ),
        ],
      ),
    );
  }

  ////////////////////////////////////////////////////////////
  /// LOAD
  ////////////////////////////////////////////////////////////
  Future<void> loadArticles() async {
    final prefs = await SharedPreferences.getInstance();

    print("📦 SharedPreferences OK");

    final stored = prefs.getStringList(offlineKey) ?? [];

    print("📦 Nombre d'articles stockés: ${stored.length}");

    /* for (int i = 0; i < stored.length; i++) {
      print("📄 RAW [$i]: ${stored[i]}");
    }*/

    List<Map<String, dynamic>> decodedArticles = [];

    for (int i = 0; i < stored.length; i++) {
      try {
        final decoded = jsonDecode(stored[i]);

        print("✅ Décodé [$i]: ${decoded.runtimeType}");

        if (decoded is Map<String, dynamic>) {
          decodedArticles.add(decoded);
        } else {
          print("⚠️ Mauvais format (pas un Map): $decoded");
        }
      } catch (e) {
        print("❌ Erreur jsonDecode [$i]: $e");
      }
    }

    setState(() {
      articlesTemp = decodedArticles;
      isLoading = false;
      articles = List<Map<String, dynamic>>.from(articlesTemp);
    });
    applyFilters();

    print("🎯 Articles finaux: ${articles.length}");
  }

  Future<void> initialiserListeArticles() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setStringList(offlineKey, []);

    setState(() {
      articles = [];
      articlesTemp = articles;
    });

    print("🎯 La liste à été initialiser");
  }

  ////////////////////////////////////////////////////////////
  /// DELETE
  ////////////////////////////////////////////////////////////
  Future<void> deleteArticle(Map<String, dynamic> article) async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(offlineKey) ?? [];

    final index = stored.indexWhere((raw) {
      try {
        final saved = jsonDecode(raw) as Map<String, dynamic>;
        return saved['url'] == article['url'] &&
            (saved['title'] ?? saved['titre']) ==
                (article['title'] ?? article['titre']);
      } catch (_) {
        return false;
      }
    });

    if (index == -1) return;
    stored.removeAt(index);
    await prefs.setStringList(offlineKey, stored);
    await loadArticles();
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
                leading: const Icon(Icons.refresh, color: Colors.deepPurple),
                title: const Text("Rafrachir la  liste "),
                onTap: () {
                  Navigator.pop(context); // 🔥 ferme menu

                  loadArticles();
                },
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: const Icon(Icons.refresh, color: Colors.deepPurple),
                title: const Text("Initialiser la  liste à zéro "),
                onTap: () {
                  Navigator.pop(context); // 🔥 ferme menu

                  initialiserListeArticles();
                },
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: const Icon(Icons.list, color: Colors.deepPurple),
                title: const Text("Scraper les articles"),
                onTap: () {
                  Navigator.pop(context); // 🔥 ferme menu

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => NewsScraperFormPage(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

////////////////////////////////////////////////////////////
  /// UI
////////////////////////////////////////////////////////////
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const SideMenu(),

      ////////////////////////////////////////////////////////////
      /// 🔥 APPBAR
      ////////////////////////////////////////////////////////////
      appBar: AppBar(
        title: const Text(
          "ARTICLES HORS LIGNE",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.deepPurple,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          // 🔥 MENU
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: openActionMenu,
          ),
        ],
      ),

      ////////////////////////////////////////////////////////////
      /// BODY
      ////////////////////////////////////////////////////////////
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildSearchAndFilters(),
                Expanded(
                  child: articles.isEmpty
                      ? Center(
                          child: Text(
                            articlesTemp.isEmpty
                                ? "Aucun article sauvegardé 📭"
                                : "Aucun article ne correspond à ces filtres 🔍",
                            style: const TextStyle(fontSize: 18),
                            textAlign: TextAlign.center,
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollController,
                          itemCount: articles.length,
                          itemBuilder: (context, index) {
                            final article = articles[index];

                            return GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        ArticleDetailOfflinePage(
                                      article: article,
                                    ),
                                  ),
                                );
                              },

////////////////////////////////////////////////////////////
                              /// 🔥 CARD IDENTIQUE À TON UI
////////////////////////////////////////////////////////////
                              child: Stack(
                                children: [
                                  Container(
                                    margin: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(20),
                                      image: DecorationImage(
                                        image: (article['image_local'] !=
                                                    null &&
                                                article['image_local']
                                                    .toString()
                                                    .isNotEmpty)
                                            ? FileImage(File(
                                                article['image_local']
                                                    as String)) as ImageProvider
                                            : NetworkImage(
                                                    article['image'] ?? '')
                                                as ImageProvider,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    height: 220,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(20),
                                        gradient: LinearGradient(
                                          colors: [
                                            Colors.black.withOpacity(0.7),
                                            Colors.transparent
                                          ],
                                          begin: Alignment.bottomCenter,
                                          end: Alignment.topCenter,
                                        ),
                                      ),
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          Text(
                                            article['title'] ??
                                                article['titre'],
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 25,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            article['titre'] ?? '',
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white70,
                                              fontSize: 18,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              Text(
                                                article['provider'] ?? '',
                                                style: const TextStyle(
                                                  color: Colors.orange,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              const Spacer(),
                                              const Icon(Icons.open_in_new,
                                                  color: Colors.white,
                                                  size: 16),
                                            ],
                                          )
                                        ],
                                      ),
                                    ),
                                  ),

////////////////////////////////////////////////////////////
                                  /// 🔥 BOUTON DELETE (TOP RIGHT)
////////////////////////////////////////////////////////////
                                  Positioned(
                                    top: 20,
                                    right: 20,
                                    child: GestureDetector(
                                      onTap: () => deleteArticle(article),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: Colors.black.withOpacity(0.6),
                                          shape: BoxShape.circle,
                                        ),
                                        padding: const EdgeInsets.all(8),
                                        child: const Icon(
                                          Icons.delete,
                                          color: Colors.red,
                                          size: 22,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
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
