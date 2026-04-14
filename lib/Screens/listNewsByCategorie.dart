import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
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
  int currentPage = 1;
  bool isLoading = false;
  bool hasMore = true;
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

    loadProvidersIfNeeded();

    loadFilters();

    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 200 &&
          !isLoading &&
          hasMore) {
        loadProvidersIfNeeded();
      }
    });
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
    List<String> saved = await getSavedProviders();

    /// 👉 SI SESSION EXISTE
    if (saved.isNotEmpty) {
      await fetchArticlesSequential(saved);
      return;
    }

    /// 👉 SINON APPEL API
    final response = await http.post(
      Uri.parse(
          'https://backend-node-js-mega-news-mobile-six.vercel.app/api/gestion_app/getListeProvidersByTheme'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        "key_section": widget.sectionKey,
        "key_theme": widget.themeKey,
      }),
    );

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);

      if (decoded['reponse'] == true) {
        List providers = decoded['data'];

        List<String> selectedProviders = [];

        /// 🔥 MODAL CHECKBOX
        await showDialog(
          context: context,
          builder: (context) {
            return StatefulBuilder(
              builder: (context, setStateModal) {
                return AlertDialog(
                  title: const Text("Choisir les sources"),
                  content: SizedBox(
                    width: double.maxFinite,
                    child: ListView(
                      children: providers.map((p) {
                        String host = p['host'];

                        return CheckboxListTile(
                          title: Text(host),
                          value: selectedProviders.contains(host),
                          onChanged: (bool? value) {
                            setStateModal(() {
                              if (value == true) {
                                selectedProviders.add(host);
                              } else {
                                selectedProviders.remove(host);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () async {
                        await saveProviders(selectedProviders);
                        Navigator.pop(context);
                      },
                      child: const Text("Valider"),
                    )
                  ],
                );
              },
            );
          },
        );

        if (selectedProviders.isNotEmpty) {
          await fetchArticlesSequential(selectedProviders);
        }
      }
    }
  }

  Future<void> loadProviders() async {
    /// 👉 SINON APPEL API
    final response = await http.post(
      Uri.parse(
          'https://backend-node-js-mega-news-mobile-six.vercel.app/api/gestion_app/getListeProvidersByTheme'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        "key_section": widget.sectionKey,
        "key_theme": widget.themeKey,
      }),
    );

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);

      if (decoded['reponse'] == true) {
        List providers = decoded['data'];

        List<String> selectedProviders = [];

        /// 🔥 MODAL CHECKBOX
        await showDialog(
          context: context,
          builder: (context) {
            return StatefulBuilder(
              builder: (context, setStateModal) {
                return AlertDialog(
                  title: const Text("Choisir les sources"),
                  content: SizedBox(
                    width: double.maxFinite,
                    child: ListView(
                      children: providers.map((p) {
                        String host = p['host'];

                        return CheckboxListTile(
                          title: Text(host),
                          value: selectedProviders.contains(host),
                          onChanged: (bool? value) {
                            setStateModal(() {
                              if (value == true) {
                                selectedProviders.add(host);
                              } else {
                                selectedProviders.remove(host);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () async {
                        await saveProviders(selectedProviders);
                        Navigator.pop(context);
                      },
                      child: const Text("Valider"),
                    )
                  ],
                );
              },
            );
          },
        );

        if (selectedProviders.isNotEmpty) {
          await fetchArticlesSequential(selectedProviders);
        }
      }
    }
  }

  // 🚀 ✅ 4. FETCH SÉQUENTIEL (🔥 IMPORTANT)
  Future<void> fetchArticlesSequential(List<String> providers) async {
    for (String provider in providers) {
      await fetchArticlesByProvider(provider);

      /// 🔥 DELAY ENTRE LES APPELS
      await Future.delayed(const Duration(milliseconds: 800));

      articlesTemp = articles;

      ////////////////////////////////////////////////////////////
      /// 🔥 APPLY FILTER AUTO
      ////////////////////////////////////////////////////////////
      applySavedFilters();
    }
  }

  Future<void> fetchArticlesByProvider(String provider) async {
    setState(() => isLoading = true);

    final response = await http.post(
      Uri.parse(
          'https://backend-node-js-mega-news-mobile-six.vercel.app/api/gestion_app/getListeNewArticlesBThemeAndSource'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        "keySection": widget.sectionKey,
        "keyTheme": widget.themeKey,
        "nameProvider": provider,
        "numPage": currentPage
      }),
    );

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);

      if (decoded['reponse'] == true) {
        List newArticles = decoded['listArticles'];

        List<Article> fetched =
            newArticles.map((e) => Article.fromJson(e)).toList();

////////////////////////////////////////////////////////////
        /// 🔥 LOAD SEEN URLS
////////////////////////////////////////////////////////////
        final seenUrls = await getSeenUrls();
        // final seenUrls = <String>[];

        List<Article> newItems = [];
        List<Article> oldItems = [];

////////////////////////////////////////////////////////////
        /// 🔥 SPLIT NEW / OLD
////////////////////////////////////////////////////////////
        if (seenUrls.isNotEmpty) {
          for (var article in fetched) {
            if (!seenUrls.contains(article.href)) {
              article.isNew = true; // 🔥 ajoute champ dans model
              newItems.add(article);

              seenUrls.add(article.href); // update session
            } else {
              article.isNew = false;
              oldItems.add(article);
            }
          }
        }

        if (seenUrls.isEmpty) {
          for (var article in fetched) {
            newItems.add(article);
            seenUrls.add(article.href); // update session
          }
        }

////////////////////////////////////////////////////////////
        /// 🔥 SORT (optionnel)
////////////////////////////////////////////////////////////
        // newItems.sort((a, b) => _scoreArticle(b).compareTo(_scoreArticle(a)));
        // oldItems.sort((a, b) => _scoreArticle(b).compareTo(_scoreArticle(a)));

////////////////////////////////////////////////////////////
        /// 🔥 MERGE (NEW FIRST)
////////////////////////////////////////////////////////////
        List<Article> finalList = [...newItems, ...oldItems];

////////////////////////////////////////////////////////////
        /// 🔥 SAVE SESSION
////////////////////////////////////////////////////////////
        await saveSeenUrls(seenUrls);

////////////////////////////////////////////////////////////
        /// 🔥 UPDATE UI
////////////////////////////////////////////////////////////
        setState(() {
          articles = [...finalList, ...articles]; // 🔥 NEW en haut
          articlesTemp = articles;
          currentPage++;
          if (fetched.isEmpty) hasMore = false;
        });

        /*   List<Article> fetched =
            newArticles.map((e) => Article.fromJson(e)).toList();

        fetched.sort((a, b) => _scoreArticle(b).compareTo(_scoreArticle(a)));

        setState(() {
          articles.addAll(fetched);
          articlesTemp = articles;
          currentPage++;
          if (fetched.isEmpty) hasMore = false;
        }); */
      }
    }

    setState(() => isLoading = false);
  }

////////////////////////////////////////////////////////////
  /// 🔥 API CALL + PAGINATION
////////////////////////////////////////////////////////////
  Future<void> fetchArticles() async {
    setState(() => isLoading = true);

    final response = await http.post(
      Uri.parse(
          'https://backend-node-js-mega-news-mobile-six.vercel.app/api/gestion_app/getListeNewArticlesBThemeAndSource'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        "keySection": widget.sectionKey,
        "keyTheme": widget.themeKey,
        "nameProvider": "01net.com",
        "categorieArticles": "securite",
        "numPage": currentPage
      }),
    );

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);

      if (decoded['reponse'] == true) {
        List newArticles = decoded['listArticles'];

        List<Article> fetched =
            newArticles.map((e) => Article.fromJson(e)).toList();

        /// 🔥 IA RANKING (simple scoring local)
        fetched.sort((a, b) => _scoreArticle(b).compareTo(_scoreArticle(a)));

        setState(() {
          currentPage++;
          articles.addAll(fetched);
          articlesTemp = articles;
          isLoading = false;
          if (fetched.isEmpty) hasMore = false;
        });
      }
    } else {
      setState(() => isLoading = false);
    }
  }

////////////////////////////////////////////////////////////
  /// 🔥 IA SCORING (simple version)
////////////////////////////////////////////////////////////
  double _scoreArticle(Article a) {
    double score = 0;

    if (a.titre.toLowerCase().contains("google")) score += 2;
    if (a.titre.toLowerCase().contains("ia")) score += 2;
    if (a.categorie == "securite") score += 1;

    return score;
  }

  ////////////////////////////////////////////////////////////
  /// 🔥 Filtre la liste suivant le provider
////////////////////////////////////////////////////////////

  void applyFilter({
    required List<String> providers,
    required List<String> tags,
    required String keyword,
  }) {
    List<Article> filtered = articlesTemp;

    ////////////////////////////////////////////////////////////
    /// 🔍 FILTRE KEYWORD (PRIORITAIRE)
    ////////////////////////////////////////////////////////////
    if (keyword.isNotEmpty) {
      filtered = filtered.where((a) {
        final titre = a.titre.toLowerCase();
        final subtitle = a.subtitle.toLowerCase();

        return titre.contains(keyword) || subtitle.contains(keyword);
      }).toList();
    }

    ////////////////////////////////////////////////////////////
    /// 🎯 FILTRE PROVIDER
    ////////////////////////////////////////////////////////////
    if (providers.isNotEmpty) {
      filtered = filtered.where((a) => providers.contains(a.source)).toList();
    }

    ////////////////////////////////////////////////////////////
    /// 🏷️ FILTRE TAG
    ////////////////////////////////////////////////////////////
    if (tags.isNotEmpty) {
      filtered = filtered.where((a) => tags.contains(a.categorie)).toList();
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
