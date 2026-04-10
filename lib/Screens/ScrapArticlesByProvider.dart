import 'package:flutter/material.dart';
import '../Models/Category.dart';
import '../Models/ArticleDetail.dart';
import '../Services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

class NewsScraperFormPage extends StatefulWidget {
  const NewsScraperFormPage({super.key});

  @override
  State<NewsScraperFormPage> createState() => _NewsScraperFormPageState();
}

class _NewsScraperFormPageState extends State<NewsScraperFormPage> {
  String? selectedSection;
  String? selectedTheme;
  String? selectedProvider;

  List<Category> themes = [];
  List<dynamic> providers = [];
  List<Map<String, dynamic>> articles = [];

  final String offlineKey = "offline_articles";

  bool isLoadingThemes = false;
  bool isLoadingProviders = false;
  bool isLoadingArticles = false;

  int currentPage = 1;
  final TextEditingController pageController = TextEditingController(text: "1");

  ////////////////////////////////////////////////////////////
  /// Sauvegarde image localement
  ////////////////////////////////////////////////////////////
  Future<String> cacheImage(String url) async {
    final file = await DefaultCacheManager().getSingleFile(url);

    print("📦 Image cachée: ${file.path}");

    return file.path; // 🔥 chemin local
  }

  ////////////////////////////////////////////////////////////
  /// FETCH THEMES (DYNAMIQUE)
  ////////////////////////////////////////////////////////////
  Future<void> loadThemes(String section) async {
    setState(() {
      isLoadingThemes = true;
      isLoadingProviders = true;
      themes = [];
      providers = [];
      selectedTheme = null;
      selectedProvider = null;
    });

    final data = await ApiService.fetchCategories(sectionKey: section);

    setState(() {
      themes = data;
      isLoadingThemes = false;
      selectedSection = section;
    });
  }

  ////////////////////////////////////////////////////////////
  /// FETCH Providers (DYNAMIQUE)
  ////////////////////////////////////////////////////////////
  Future<void> loadProviders(String theme) async {
    if (selectedSection == null) return;
    setState(() {
      isLoadingProviders = true;
      providers = [];
    });

    final data = await ApiService.fetchProvidersByTheme(
        sectionKey: selectedSection!, themeKey: theme);

    setState(() {
      providers = data;
      isLoadingProviders = false;
    });
  }

  ////////////////////////////////////////////////////////////
  /// PIPELINE SEQUENTIEL
  ////////////////////////////////////////////////////////////
  Future<void> startScraping() async {
    if (selectedSection == null ||
        selectedTheme == null ||
        selectedProvider == null) return;

    setState(() {
      isLoadingArticles = true;
      articles = [];
    });

    try {
      ////////////////////////////////////////////////////////////
      /// STEP 1 : FETCH ARTICLES
      ////////////////////////////////////////////////////////////

      print("📡 CALL API fetchArticlesByProvider");
      print("➡️ section: $selectedSection");
      print("➡️ theme: $selectedTheme");
      print("➡️ provider: $selectedProvider");
      print("➡️ page: $currentPage");

      final newsList = await ApiService.fetchArticlesByProvider(
          sectionKey: selectedSection!,
          themeKey: selectedTheme!,
          provider: selectedProvider!,
          currentPage: currentPage);

      print("✅ RESULT API:");
      // print(newsList);
      print("📊 Nombre d'articles: ${newsList.length}");

      /*  for (var article in newsList) {
        print("📰 Article:");
        print("title: ${article['titre']}");
        print("subtitle: ${article['subtitle']}");
        print("title: ${article['titre']}");
        print("image: ${article['image']}");
        print("source: ${article['source']}");
        print("href: ${article['href']}");
      }*/

      fetchAndSaveArticles(newsList);

      ////////////////////////////////////////////////////////////
      /// STEP 2 : FETCH DETAILS SEQUENTIELLEMENT
      ////////////////////////////////////////////////////////////
      /*  List<Map<String, dynamic>> fullArticles = [];

      for (var article in newsList) {
        final details = await ApiService.fetchArticle(
          url: article['href'],
          theme: selectedTheme!,
          provider: selectedProvider!,
        );

        fullArticles.add({
          ...article,
          "details": details,
        });
      }

      setState(() {
        articles = fullArticles;
      }); */
    } catch (e) {
      print("Erreur scraping: $e");
    }

    setState(() {
      isLoadingArticles = false;
    });
  }

  fetchAndSaveArticles(List newsList) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> storedArticles = prefs.getStringList(offlineKey) ?? [];
    List<Map<String, dynamic>> fullArticles = [];
    for (var article in newsList) {
      try {
        //////////////////////////////////////////////////////////// /// ⏸️ PAUSE ENTRE CHAQUE API ////////////////////////////////////////////////////////////

        await Future.delayed(const Duration(milliseconds: 2000));

        //////////////////////////////////////////////////////////// /// FETCH DETAILS ////////////////////////////////////////////////////////////

        final details = await ApiService.fetchArticle(
          url: article['href'],
          theme: selectedTheme!,
          provider: selectedProvider!,
        );

        final imageUrl = details.image; // adapte si autre champ
        final localImagePath = await cacheImage(imageUrl);

        final fullArticle = {
          ...Map<String, dynamic>.from(article),
          "details": details.toJson(),
          "image_local": localImagePath, // 🔥 clé importante
        };

        fullArticles.add(fullArticle);

        //////////////////////////////////////////////////////////// /// 💾 CHECK SI EXISTE (ANTI DOUBLON) ////////////////////////////////////////////////////////////

        final exists = storedArticles.any((item) {
          final decoded = jsonDecode(item);
          return decoded['href'] == article['href'];
        });

        //////////////////////////////////////////////////////////// /// 💾 SAVE SI PAS EXISTANT ////////////////////////////////////////////////////////////

        if (!exists) {
          storedArticles.add(jsonEncode(fullArticle));
          print("💾 Ajouté offline: ${article['href']}");
        } else {
          print("⚠️ Déjà existant: ${article['href']}");
        }
        //////////////////////////////////////////////////////////// /// DEBUG ////////////////////////////////////////////////////////////
        print("✅ Article ajouté: ${article['titre']}");
      } catch (e) {
        print("❌ Erreur article: $e");
      }
    }

    ////////////////////////////////////////////////////////////
    /// SAVE FINAL
    ////////////////////////////////////////////////////////////
    await prefs.setStringList(offlineKey, storedArticles);

    ////////////////////////////////////////////////////////////
    /// UI UPDATE
    ////////////////////////////////////////////////////////////
    if (!mounted) return;

    setState(() {
      articles = fullArticles;
    });

    ////////////////////////////////////////////////////////////
    /// MESSAGE
    ////////////////////////////////////////////////////////////
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Articles sauvegardés hors ligne ✅"),
        duration: Duration(seconds: 2),
      ),
    );
  }

  ////////////////////////////////////////////////////////////
  /// UI
  ////////////////////////////////////////////////////////////
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("News Scraper IA")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ////////////////////////////////////////////////////////////
            /// SECTION
            ////////////////////////////////////////////////////////////
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(labelText: "Section"),
              items: const [
                DropdownMenuItem(
                    value: "informatique", child: Text("INFORMATIQUE")),
                DropdownMenuItem(value: "science", child: Text("SCIENCE")),
                DropdownMenuItem(
                    value: "criminalite", child: Text("CRIMINALITÉ")),
                DropdownMenuItem(
                    value: "crypto_monnaie", child: Text("CRYPTO MONNAIE")),
                DropdownMenuItem(
                    value: "News-Arabic", child: Text("أخبار و مقالات")),
              ],
              onChanged: (value) {
                selectedSection = value;
                loadThemes(value!);
              },
            ),

            const SizedBox(height: 12),

            ////////////////////////////////////////////////////////////
            /// THEMES (DYNAMIQUE)
            ////////////////////////////////////////////////////////////
            isLoadingThemes
                ? const CircularProgressIndicator()
                : DropdownButtonFormField<String>(
                    decoration: const InputDecoration(labelText: "Thème"),
                    value: selectedTheme,
                    items: themes
                        .map((e) => DropdownMenuItem(
                              value: e.key,
                              child: Text(e.value),
                            ))
                        .toList(),
                    onChanged: (value) {
                      setState(() {
                        selectedTheme = value;
                        loadProviders(value!);
                      });
                    },
                  ),

            const SizedBox(height: 12),

            ////////////////////////////////////////////////////////////
            /// PROVIDERS
            ////////////////////////////////////////////////////////////
            isLoadingProviders
                ? const CircularProgressIndicator()
                : DropdownButtonFormField<String>(
                    decoration: const InputDecoration(labelText: "Providers"),
                    value: selectedProvider,
                    items: providers
                        .map((e) => DropdownMenuItem<String>(
                              value: e['host'].toString(),
                              child: Text(e['host'].toString()),
                            ))
                        .toList(),
                    onChanged: (value) {
                      setState(() {
                        selectedProvider = value;
                      });
                    },
                  ),

            const SizedBox(height: 12),

            ////////////////////////////////////////////////////////////
            /// Numero de la page
            ////////////////////////////////////////////////////////////

            TextFormField(
              controller: pageController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Numéro de page",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.pages),
              ),
              onChanged: (value) {
                final parsed = int.tryParse(value);

                if (parsed != null && parsed > 0) {
                  currentPage = parsed;
                } else {
                  currentPage = 1; // fallback safe
                }
              },
            ),

            ////////////////////////////////////////////////////////////
            /// BUTTON
            ////////////////////////////////////////////////////////////
            ElevatedButton(
              onPressed: startScraping,
              child: const Text("🚀 Démarrer récupération"),
            ),

            const SizedBox(height: 20),

            ////////////////////////////////////////////////////////////
            /// RESULTATS
            ////////////////////////////////////////////////////////////
            Expanded(
              child: isLoadingArticles
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      itemCount: articles.length,
                      itemBuilder: (context, index) {
                        final article = articles[index];

                        return Card(
                          child: ListTile(
                            title: Text(article['titre'] ?? ''),
                            subtitle: Text(article['subtitle'] ?? ''),
                            /* subtitle: Text(article['details']?['childrenDom']
                                    ?.length
                                    .toString() ??
                                "0 paragraphes"),*/
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
