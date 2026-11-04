import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import '../menu.dart';
import "article_detail_page.dart";
import "./../Models/Article.dart";
// import 'package:url_launcher/url_launcher.dart';

class FavoritesArticlesPage extends StatefulWidget {
  const FavoritesArticlesPage({super.key});

  @override
  State<FavoritesArticlesPage> createState() => _FavoritesArticlesPageState();
}

class _FavoritesArticlesPageState extends State<FavoritesArticlesPage> {
  List<Map<String, dynamic>> favorites = [];
  final String favKey = "favorites_articles";
  bool isLoading = true;

  // Recherche dynamique
  final TextEditingController searchController = TextEditingController();
  String searchQuery = "";

  // Filtres par thème et par source
  String selectedTheme = "Tous";
  String selectedProvider = "Toutes";

  List<String> get availableProviders {
    final providers = <String>{"Toutes"};
    for (final article in favorites) {
      final provider = (article['provider'] ?? '').toString().trim();
      if (provider.isNotEmpty) providers.add(provider);
    }
    final providerList = providers.toList();
    providerList.sort((a, b) {
      if (a == "Toutes") return -1;
      if (b == "Toutes") return 1;
      return a.toLowerCase().compareTo(b.toLowerCase());
    });
    return providerList;
  }

  // Tri : dateAjout (récent/ancien) ou source
  String sortCriteria = "dateAjoutDesc";

  // Compteur de favoris
  int favoritesCount = 0;

  // Journal des suppressions pour annulation (Snackbar)
  Map<String, dynamic>? lastRemovedArticle;
  int lastRemovedIndex = -1;

  // Clé d'annulation pour le SnackBar
  final GlobalKey<ScaffoldMessengerState> snackBarKey =
      GlobalKey<ScaffoldMessengerState>();

  // Listes dérivées pour l'affichage
  List<Map<String, dynamic>> displayFavorites = [];

  List<String> get availableThemes {
    final themes = <String>{"Tous"};

    for (final article in favorites) {
      final theme = (article['theme'] ?? '').toString().trim();

      if (theme.isNotEmpty) {
        themes.add(theme);
      }
    }

    final themeList = themes.toList();
    themeList.sort();

    return themeList;
  }

////////////////////////////////////////////////////////////
  /// INIT
////////////////////////////////////////////////////////////
  @override
  void initState() {
    super.initState();
    loadFavorites();
    searchController.addListener(() {
      setState(() {
        searchQuery = searchController.text;
      });
    });
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

////////////////////////////////////////////////////////////
  /// LOAD FAVORITES
////////////////////////////////////////////////////////////
  Future<void> loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(favKey) ?? [];

    final loaded =
        stored.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();

    // Migration : ajoute dateAjout si absent (première exécution)
    final migrated = <Map<String, dynamic>>[];
    bool needsMigration = false;

    for (final fav in loaded) {
      final copy = Map<String, dynamic>.from(fav);
      if (copy['dateAjout'] == null) {
        copy['dateAjout'] = DateTime.now().millisecondsSinceEpoch;
        needsMigration = true;
      }
      migrated.add(copy);
    }

    if (needsMigration) {
      await prefs.setStringList(
        favKey,
        migrated.map((e) => jsonEncode(e)).toList(),
      );
    }

    setState(() {
      favorites = migrated;
      favoritesCount = favorites.length;
      isLoading = false;
      applyFilters();
    });
  }

////////////////////////////////////////////////////////////
  /// APPLY FILTERS / SORT / SEARCH
////////////////////////////////////////////////////////////
  void applyFilters() {
    List<Map<String, dynamic>> result = favorites;

    // Filtre par thème
    if (selectedTheme != "Tous") {
      result = result
          .where(
              (fav) => (fav['theme'] as String? ?? "").trim() == selectedTheme)
          .toList();
    }

    // Filtre par source
    if (selectedProvider != "Toutes") {
      result = result.where((fav) {
        return (fav['provider'] ?? '').toString().trim() == selectedProvider;
      }).toList();
    }

    // Recherche dynamique
    if (searchQuery.isNotEmpty) {
      final query = searchQuery.toLowerCase();
      result = result.where((fav) {
        final title =
            ((fav['title'] ?? fav['titre'] ?? "") as String).toLowerCase();
        final titre = ((fav['titre'] ?? "") as String).toLowerCase();
        final provider = ((fav['provider'] ?? "") as String).toLowerCase();
        final theme = ((fav['theme'] ?? "") as String).toLowerCase();
        return title.contains(query) ||
            titre.contains(query) ||
            provider.contains(query) ||
            theme.contains(query);
      }).toList();
    }

    // Tri
    result.sort((a, b) {
      final dateA = (a['dateAjout'] ?? 0) as int;
      final dateB = (b['dateAjout'] ?? 0) as int;

      switch (sortCriteria) {
        case "dateAjoutAsc":
          return dateA.compareTo(dateB);
        case "sourceAsc":
          final provA = (a['provider'] ?? "").toString().toLowerCase();
          final provB = (b['provider'] ?? "").toString().toLowerCase();
          return provA.compareTo(provB);
        case "dateAjoutDesc":
        default:
          return dateB.compareTo(dateA);
      }
    });

    setState(() {
      displayFavorites = result;
    });
  }

////////////////////////////////////////////////////////////
  /// REFRESH THEMES LIST (pour le menu déroulant)
////////////////////////////////////////////////////////////
  /* void refreshThemes() {
    final themes = <String>{};
    for (final fav in favorites) {
      final theme = ((fav['theme'] ?? "") as String).trim();
      if (theme.isNotEmpty) {
        themes.add(theme);
      }
    }
    setState(() {
      availableThemes = ["Tous", ...themes.toList()..sort()];
    });
  }*/

////////////////////////////////////////////////////////////
  /// REMOVE FAVORITE AVEC CONFIRMATION
////////////////////////////////////////////////////////////
  void confirmRemoveFavorite(int index) {
    final article = displayFavorites[index];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Supprimer ce favori ?"),
        content: Text(
          "« ${article['title'] ?? article['titre'] ?? 'Cet article'} »",
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text("Annuler"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            onPressed: () {
              Navigator.of(context).pop();
              removeFavorite(article);
            },
            child: const Text("Supprimer"),
          ),
        ],
      ),
    );
  }

////////////////////////////////////////////////////////////
  /// REMOVE FAVORITE (à proprement parler)
////////////////////////////////////////////////////////////
  Future<void> removeFavorite(Map<String, dynamic> article) async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(favKey) ?? [];

    // Retrouve l'index réel dans la liste stockée (via dateAjout comme identifiant)
    int realIndex = -1;
    for (var i = 0; i < stored.length; i++) {
      final storedArticle = jsonDecode(stored[i]) as Map<String, dynamic>;
      if (storedArticle['dateAjout'] == article['dateAjout'] &&
          storedArticle['url'] == article['url']) {
        realIndex = i;
        break;
      }
    }

    if (realIndex == -1) {
      return;
    }

    lastRemovedArticle = Map<String, dynamic>.from(article);
    lastRemovedIndex = realIndex;

    stored.removeAt(realIndex);
    await prefs.setStringList(favKey, stored);

    final removedArticle = lastRemovedArticle!;

    setState(() {
      favorites.removeWhere(
        (fav) =>
            fav['dateAjout'] == removedArticle['dateAjout'] &&
            fav['url'] == removedArticle['url'],
      );
      favoritesCount = favorites.length;
      applyFilters();
      // refreshThemes();
    });

    // Affiche un SnackBar avec option Annuler
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Supprimé des favoris 🗑️"),
          action: SnackBarAction(
            label: "Annuler",
            onPressed: () {
              undoRemove();
            },
          ),
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

////////////////////////////////////////////////////////////
  /// UNDO (ANNULER LA SUPPRESSION)
////////////////////////////////////////////////////////////
  Future<void> undoRemove() async {
    if (lastRemovedArticle == null) return;

    final article = lastRemovedArticle!;
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(favKey) ?? [];

    stored.add(jsonEncode(article));
    await prefs.setStringList(favKey, stored);

    setState(() {
      favorites.add(article);
      favoritesCount = favorites.length;
      applyFilters();
      // refreshThemes();
    });

    lastRemovedArticle = null;
    lastRemovedIndex = -1;
  }

////////////////////////////////////////////////////////////
  /// PARTAGE D'ARTICLE
////////////////////////////////////////////////////////////
  void shareArticle(Map<String, dynamic> article) async {
    final url = article['url'] ?? '';
    final title = article['title'] ?? article['titre'] ?? 'Article';

    try {
      // Utilisation de Share Plus (package share_plus)
      // Si le package n'est pas disponible, on affiche une alerte.
      // import 'package:share_plus/share_plus.dart';
      // Share.share('$title\n\n$url');

      // Placeholder : affiche un SnackBar informatif si share_plus n'est pas configuré
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Partage : ajoutez 'share_plus' dans pubspec.yaml"),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Erreur lors du partage : $e")),
        );
      }
    }
  }

////////////////////////////////////////////////////////////
  /// FORMAT DATE AJOUT
////////////////////////////////////////////////////////////
  String formatDateTime(int milliseconds) {
    final date = DateTime.fromMillisecondsSinceEpoch(milliseconds);
    return "${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}";
  }

////////////////////////////////////////////////////////////
  /// UI : COMPTER + APPBAR
////////////////////////////////////////////////////////////
  Widget _buildCounter() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        "$favoritesCount favori${favoritesCount > 1 ? 's' : ''}",
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

////////////////////////////////////////////////////////////
  /// UI : BARRE DE RECHERCHE + FILTRES + TRI
////////////////////////////////////////////////////////////
  Widget _buildSearchAndFilters() {
    return Column(
      children: [
        // Recherche dynamique
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: TextField(
            controller: searchController,
            onChanged: (value) {
              setState(() => searchQuery = value);
              applyFilters();
            },
            decoration: InputDecoration(
              hintText: "Rechercher un favori...",
              prefixIcon: const Icon(Icons.search),
              suffixIcon: searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        searchController.clear();
                        setState(() => searchQuery = "");
                        applyFilters();
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              filled: true,
              fillColor: Colors.grey[200],
            ),
          ),
        ),

        // Filtres par thème et par source
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: availableThemes.contains(selectedTheme)
                      ? selectedTheme
                      : "Tous",
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: "Thème",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    filled: true,
                    fillColor: Colors.grey[200],
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                  items: availableThemes.map((theme) {
                    return DropdownMenuItem<String>(
                      value: theme,
                      child: Text(theme, overflow: TextOverflow.ellipsis),
                    );
                  }).toList(),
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
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    filled: true,
                    fillColor: Colors.grey[200],
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                  items: availableProviders.map((provider) {
                    return DropdownMenuItem<String>(
                      value: provider,
                      child: Text(provider, overflow: TextOverflow.ellipsis),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => selectedProvider = value);
                    applyFilters();
                  },
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 8),

        // Tri
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: DropdownButtonFormField<String>(
            value: sortCriteria,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: "Trier par",
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              filled: true,
              fillColor: Colors.grey[200],
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
            ),
            items: const [
              DropdownMenuItem(
                value: "dateAjoutDesc",
                child: Text("Ajout récent"),
              ),
              DropdownMenuItem(
                value: "dateAjoutAsc",
                child: Text("Ajout ancien"),
              ),
              DropdownMenuItem(
                value: "sourceAsc",
                child: Text("Source (A-Z)"),
              ),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() => sortCriteria = value);
              applyFilters();
            },
          ),
        ),
        const SizedBox(height: 8),
      ],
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
        title: Row(
          children: [
            const Text(
              "FAVORIS",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Spacer(),
            _buildCounter(),
          ],
        ),
        backgroundColor: Colors.deepPurple,
        iconTheme: const IconThemeData(color: Colors.white),
      ),

      ////////////////////////////////////////////////////////////
      /// BODY
      ////////////////////////////////////////////////////////////
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Recherche + Filtres + Tri
                _buildSearchAndFilters(),

                // Liste des favoris
                Expanded(
                  child: displayFavorites.isEmpty
                      ? Center(
                          child: Text(
                            searchQuery.isNotEmpty ||
                                    selectedTheme != "Tous" ||
                                    selectedProvider != "Toutes"
                                ? "Aucun résultat pour ce filtre 🔍"
                                : "Aucun favori 😢",
                            style: const TextStyle(fontSize: 18),
                          ),
                        )
                      : ListView.builder(
                          itemCount: displayFavorites.length,
                          itemBuilder: (context, index) {
                            final article = displayFavorites[index];

                            return GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => ArticleDetailPage(
                                      titre: article['titre'] ?? '',
                                      subtitle: article['title'] ?? '',
                                      image: article['image'] ?? '',
                                      url: article['url'],
                                      theme: article['theme'],
                                      provider: article['provider'],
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
                                        image: NetworkImage(
                                            article['image'] ?? ''),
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

                                          // Date d'ajout + Provider
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.calendar_today,
                                                color: Colors.white
                                                    .withOpacity(0.8),
                                                size: 14,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                formatDateTime(
                                                    (article['dateAjout'] ?? 0)
                                                        as int),
                                                style: TextStyle(
                                                  color: Colors.white
                                                      .withOpacity(0.9),
                                                  fontSize: 13,
                                                ),
                                              ),
                                              const Spacer(),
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
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                  ////////////////////////////////////////////////////////////
                                  /// 🔥 BOUTON SHARE (TOP LEFT)
                                  ////////////////////////////////////////////////////////////
                                  Positioned(
                                    top: 20,
                                    left: 20,
                                    child: GestureDetector(
                                      onTap: () => shareArticle(article),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: Colors.black.withOpacity(0.6),
                                          shape: BoxShape.circle,
                                        ),
                                        padding: const EdgeInsets.all(8),
                                        child: const Icon(
                                          Icons.share,
                                          color: Colors.white,
                                          size: 20,
                                        ),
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
                                      onTap: () => confirmRemoveFavorite(index),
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
