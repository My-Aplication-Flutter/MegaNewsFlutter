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
  /// 🔥 FILTER STATE
  ////////////////////////////////////////////////////////////
  List<String> savedProviders = [];
  List<String> savedTags = [];
  String savedKeyword = "";
  String get filterKey => "filters_offlines";
  final ScrollController _scrollController = ScrollController();

////////////////////////////////////////////////////////////
  /// INIT
////////////////////////////////////////////////////////////
  @override
  void initState() {
    super.initState();
    loadFilters();
    loadArticles();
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
      articles = articlesTemp;
      savedProviders = [];
      savedTags = [];
      savedKeyword = "";
    });

    print("🧼 Filtres reset");
  }

  ////////////////////////////////////////////////////////////
  /// ⚡ APPLY SAVED FILTERS AUTO
  ////////////////////////////////////////////////////////////
  void applySavedFilters() {
    if (savedProviders.isEmpty && savedTags.isEmpty && savedKeyword.isEmpty)
      return;

    applyFilter(
      providers: savedProviders,
      tags: savedTags,
      keyword: savedKeyword,
    );
  }

  ////////////////////////////////////////////////////////////
  /// 🔥 Filtre la liste suivant le provider
////////////////////////////////////////////////////////////

  void applyFilter({
    required List<String> providers,
    required List<String> tags,
    required String keyword,
  }) {
    List<Map<String, dynamic>> filtered = articlesTemp;

    ////////////////////////////////////////////////////////////
    /// 🔍 FILTRE KEYWORD (PRIORITAIRE)
    ////////////////////////////////////////////////////////////
    if (keyword.isNotEmpty) {
      filtered = filtered.where((a) {
        final titre = a['titre'].toLowerCase();
        final subtitle = a['subtitle'].toLowerCase();

        return titre.contains(keyword) || subtitle.contains(keyword);
      }).toList();
    }

    ////////////////////////////////////////////////////////////
    /// 🎯 FILTRE PROVIDER
    ////////////////////////////////////////////////////////////
    if (providers.isNotEmpty) {
      filtered =
          filtered.where((a) => providers.contains(a['source'])).toList();
    }

    ////////////////////////////////////////////////////////////
    /// 🏷️ FILTRE TAG
    ////////////////////////////////////////////////////////////
    if (tags.isNotEmpty) {
      filtered = filtered.where((a) => tags.contains(a['categorie'])).toList();
    }

    setState(() {
      articles = filtered;
    });

    print("🎯 Résultat filtre:");
    print("➡️ keyword: $keyword");
    print("➡️ providers: $providers");
    print("➡️ tags: $tags");
    print("📊 Articles restants: ${filtered.length}");
  }

  void FiltreListeNews() {
    List<String> selectedProviders = List.from(savedProviders);
    List<String> selectedTags = List.from(savedTags);
    String keyword = savedKeyword;

    final TextEditingController searchController =
        TextEditingController(text: savedKeyword);

    // print(articlesTemp);

    final allProviders = articlesTemp
        .map((e) => e['details']?['provider'])
        .where((p) => p != null)
        .cast<String>()
        .toSet()
        .toList();

    print(allProviders);

    final allTags = articlesTemp
        .map((e) => e['details']?['theme'])
        .where((p) => p != null)
        .cast<String>()
        .toSet()
        .toList();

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
                    const Align(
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

                    const SizedBox(height: 20),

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
      articles = decodedArticles;
      articlesTemp = articles;
      isLoading = false;
    });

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
  Future<void> deleteArticle(int index) async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(offlineKey) ?? [];

    stored.removeAt(index);
    await prefs.setStringList(offlineKey, stored);

    loadArticles();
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
          : articles.isEmpty
              ? const Center(
                  child: Text(
                    "Aucun article sauvegardé 📭",
                    style: TextStyle(fontSize: 18),
                  ),
                )
              : ListView.builder(
                  itemCount: articles.length,
                  itemBuilder: (context, index) {
                    final article = articles[index];

                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ArticleDetailOfflinePage(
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
                                image: (article['image_local'] != null &&
                                        article['image_local']
                                            .toString()
                                            .isNotEmpty)
                                    ? FileImage(File(
                                            article['image_local'] as String))
                                        as ImageProvider
                                    : NetworkImage(article['image'] ?? '')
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
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    article['title'] ?? article['titre'],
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
                                          color: Colors.white, size: 16),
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
                              onTap: () => deleteArticle(index),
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
    );
  }
}
