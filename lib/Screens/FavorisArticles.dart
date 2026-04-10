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

////////////////////////////////////////////////////////////
  /// INIT
////////////////////////////////////////////////////////////
  @override
  void initState() {
    super.initState();
    loadFavorites();
  }

////////////////////////////////////////////////////////////
  /// LOAD FAVORITES
////////////////////////////////////////////////////////////
  Future<void> loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(favKey) ?? [];

    setState(() {
      favorites =
          stored.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
      isLoading = false;
    });
  }

////////////////////////////////////////////////////////////
  /// REMOVE FAVORITE
////////////////////////////////////////////////////////////
  Future<void> removeFavorite(int index) async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(favKey) ?? [];

    stored.removeAt(index);
    await prefs.setStringList(favKey, stored);

    setState(() {
      favorites.removeAt(index);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Supprimé des favoris 🗑️")),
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
          "FAVORIS",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.deepPurple,
        iconTheme: const IconThemeData(color: Colors.white),
      ),

      ////////////////////////////////////////////////////////////
      /// BODY
      ////////////////////////////////////////////////////////////
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : favorites.isEmpty
              ? const Center(
                  child: Text(
                    "Aucun favori 😢",
                    style: TextStyle(fontSize: 18),
                  ),
                )
              : ListView.builder(
                  itemCount: favorites.length,
                  itemBuilder: (context, index) {
                    final article = favorites[index];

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
                                image: NetworkImage(article['image'] ?? ''),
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
                              onTap: () => removeFavorite(index),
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
