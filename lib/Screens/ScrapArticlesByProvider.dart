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

  // Progression du scraping
  int totalArticles = 0;
  int processedArticles = 0;
  int savedArticles = 0;
  int failedArticles = 0;
  String scrapingStatus = '';

  double get scrapingProgress => totalArticles == 0
      ? 0
      : (processedArticles / totalArticles).clamp(0.0, 1.0).toDouble();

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
    if (isLoadingArticles) return;

    if (selectedSection == null ||
        selectedTheme == null ||
        selectedProvider == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Veuillez sélectionner une section, un thème et une source.'),
        ),
      );
      return;
    }

    setState(() {
      isLoadingArticles = true;
      articles = [];
      totalArticles = 0;
      processedArticles = 0;
      savedArticles = 0;
      failedArticles = 0;
      scrapingStatus = 'Récupération de la liste des articles...';
    });

    try {
      print("📡 CALL API fetchArticlesByProvider");
      print("➡️ section: $selectedSection");
      print("➡️ theme: $selectedTheme");
      print("➡️ provider: $selectedProvider");
      print("➡️ page: $currentPage");

      final newsList = await ApiService.fetchArticlesByProvider(
        sectionKey: selectedSection!,
        themeKey: selectedTheme!,
        provider: selectedProvider!,
        currentPage: currentPage,
      );

      print("📊 Nombre d'articles: ${newsList.length}");

      if (!mounted) return;
      setState(() {
        totalArticles = newsList.length;
        scrapingStatus = newsList.isEmpty
            ? 'Aucun article trouvé.'
            : 'Préparation du téléchargement...';
      });

      if (newsList.isEmpty) return;

      await fetchAndSaveArticles(newsList);
    } catch (e) {
      print("Erreur scraping: $e");
      if (mounted) {
        setState(() {
          scrapingStatus = 'Erreur lors du scraping : $e';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors du scraping : $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoadingArticles = false;
          if (totalArticles > 0 && processedArticles == totalArticles) {
            scrapingStatus = 'Scraping terminé.';
          }
        });
      }
    }
  }

  Future<void> fetchAndSaveArticles(List newsList) async {
    final prefs = await SharedPreferences.getInstance();
    final storedArticles = prefs.getStringList(offlineKey) ?? [];
    final fullArticles = <Map<String, dynamic>>[];

    for (var article in newsList) {
      final articleTitle =
          (article['titre'] ?? article['title'] ?? 'Article').toString();

      if (mounted) {
        setState(() {
          scrapingStatus = 'Traitement : $articleTitle';
        });
      }

      try {
        // Petite pause entre les appels API
        await Future.delayed(const Duration(milliseconds: 2000));

        final details = await ApiService.fetchArticle(
          url: article['href'],
          theme: selectedTheme!,
          provider: selectedProvider!,
        );

        final imageUrl = details.image;
        String? localImagePath;
        if (imageUrl != null && imageUrl.toString().trim().isNotEmpty) {
          try {
            localImagePath = await cacheImage(imageUrl.toString());
          } catch (imageError) {
            // L'échec du cache image ne doit pas empêcher la sauvegarde du texte.
            print('⚠️ Image non mise en cache : $imageError');
          }
        }

        final fullArticle = {
          ...Map<String, dynamic>.from(article),
          'theme': selectedTheme,
          'categorie': selectedTheme,
          'section': selectedSection,
          'provider': selectedProvider,
          'source': selectedProvider,
          'details': details.toJson(),
          if (localImagePath != null) 'image_local': localImagePath,
        };

        fullArticles.add(fullArticle);

        // Recherche du doublon par URL ; mise à jour si déjà enregistré.
        final existingIndex = storedArticles.indexWhere((item) {
          try {
            final decoded = jsonDecode(item);
            return decoded is Map && decoded['href'] == article['href'];
          } catch (_) {
            return false;
          }
        });

        if (existingIndex == -1) {
          storedArticles.add(jsonEncode(fullArticle));
        } else {
          storedArticles[existingIndex] = jsonEncode(fullArticle);
        }

        savedArticles++;
        print('✅ Article traité : $articleTitle');
      } catch (e) {
        failedArticles++;
        print('❌ Erreur article $articleTitle : $e');
      } finally {
        processedArticles++;
        if (mounted) {
          setState(() {
            scrapingStatus = 'Article $processedArticles/$totalArticles traité';
          });
        }
      }
    }

    // Sauvegarde de la liste complète dans SharedPreferences.
    await prefs.setStringList(offlineKey, storedArticles);

    if (!mounted) return;

    setState(() {
      articles = fullArticles;
      scrapingStatus =
          'Terminé : $savedArticles réussi(s), $failedArticles erreur(s).';
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Scraping terminé : $savedArticles/${totalArticles} article(s) traité(s).',
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  void dispose() {
    pageController.dispose();
    super.dispose();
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
            ElevatedButton.icon(
              onPressed: isLoadingArticles ? null : startScraping,
              icon: Icon(isLoadingArticles
                  ? Icons.hourglass_top
                  : Icons.cloud_download),
              label: Text(
                isLoadingArticles
                    ? 'Scraping en cours...'
                    : '🚀 Démarrer récupération',
              ),
            ),

            // Barre de progression et état détaillé du scraping.
            if (isLoadingArticles || totalArticles > 0) ...[
              const SizedBox(height: 14),
              Card(
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.downloading,
                              color: Colors.deepPurple),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Progression du scraping',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          Text(
                            totalArticles == 0
                                ? '...'
                                : '${(scrapingProgress * 100).round()}%',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.deepPurple,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      LinearProgressIndicator(
                        value: totalArticles == 0 ? null : scrapingProgress,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(8),
                        backgroundColor: Colors.deepPurple.withOpacity(0.12),
                        color: Colors.deepPurple,
                      ),
                      const SizedBox(height: 9),
                      Text(
                        totalArticles == 0
                            ? scrapingStatus
                            : '$processedArticles / $totalArticles articles traités',
                        style: const TextStyle(fontSize: 12),
                      ),
                      if (scrapingStatus.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          scrapingStatus,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                      if (totalArticles > 0) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Text('Réussis : $savedArticles',
                                style: const TextStyle(
                                    fontSize: 11, color: Colors.green)),
                            const SizedBox(width: 14),
                            Text('Erreurs : $failedArticles',
                                style: const TextStyle(
                                    fontSize: 11, color: Colors.red)),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],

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
