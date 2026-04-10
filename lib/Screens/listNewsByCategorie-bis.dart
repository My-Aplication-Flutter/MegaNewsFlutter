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
  int currentPage = 1;
  bool isLoading = false;
  bool hasMore = true;
  String get sessionKey => "providers_theme_${widget.themeKey}";

  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();

    loadProvidersIfNeeded();

    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 200 &&
          !isLoading &&
          hasMore) {
        loadProvidersIfNeeded(); // 🔥 pagination multi-provider
      }
    });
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

        fetched.sort((a, b) => _scoreArticle(b).compareTo(_scoreArticle(a)));

        setState(() {
          articles.addAll(fetched);
          currentPage++;
          if (fetched.isEmpty) hasMore = false;
        });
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

  FiltreListeNewsByProvider() {}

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
                title: const Text("Filtrer la liste suivant le fournisseur "),
                onTap: () {
                  Navigator.pop(context);
                  FiltreListeNewsByProvider();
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
                  Colors.white,
                  Colors.deepPurple
                ], // [Colors.white, Colors.deepPurple]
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
                            theme: widget.themeKey, // adapte selon ton modèle
                            provider: article.source, // adapte selon ton modèle
                          ),
                        ),
                      );
                    },
                    child: Container(
                      margin: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        image: DecorationImage(
                          image: NetworkImage(article.image),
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
                              article.titre,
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
                              article.subtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 20,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Text(
                                  article.source,
                                  style: const TextStyle(
                                      color: Colors.orange,
                                      fontWeight: FontWeight.bold),
                                ),
                                const Spacer(),
                                const Icon(Icons.open_in_new,
                                    color: Colors.white, size: 16)
                              ],
                            )
                          ],
                        ),
                      ),
                    ),
                  );
                }

                /// 🔥 LOADER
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
