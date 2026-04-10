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
  final String favKey = "offline_articles";
  List<Map<String, dynamic>> articles = [];
  bool isLoading = true;

////////////////////////////////////////////////////////////
  /// INIT
////////////////////////////////////////////////////////////
  @override
  void initState() {
    super.initState();
    loadArticles();
  }

  ////////////////////////////////////////////////////////////
  /// LOAD
  ////////////////////////////////////////////////////////////
  Future<void> loadArticles() async {
    final prefs = await SharedPreferences.getInstance();

    print("📦 SharedPreferences OK");

    final stored = prefs.getStringList(favKey) ?? [];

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
      isLoading = false;
    });

    print("🎯 Articles finaux: ${articles.length}");
  }

  ////////////////////////////////////////////////////////////
  /// DELETE
  ////////////////////////////////////////////////////////////
  Future<void> deleteArticle(int index) async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(favKey) ?? [];

    stored.removeAt(index);
    await prefs.setStringList(favKey, stored);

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
