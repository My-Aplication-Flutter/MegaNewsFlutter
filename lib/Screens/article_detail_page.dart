import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

////////////////////////////////////////////////////////////
/// 🔥 MODEL
////////////////////////////////////////////////////////////
class ArticleDetail {
  final String titre;
  final String image;
  final String time;
  final String author;
  final List<dynamic> childrenDom;

  ArticleDetail({
    required this.titre,
    required this.image,
    required this.time,
    required this.author,
    required this.childrenDom,
  });

  factory ArticleDetail.fromJson(Map<String, dynamic> json) {
    return ArticleDetail(
      titre: json['titre'] ?? '',
      image: json['image'] ?? '',
      time: json['time'] ?? '',
      author: json['author'] ?? '',
      childrenDom: json['childrenDom'] ?? [],
    );
  }
}

////////////////////////////////////////////////////////////
/// 🔥 PAGE
////////////////////////////////////////////////////////////
class ArticleDetailPage extends StatefulWidget {
  final String url;
  final String theme;
  final String provider;

  const ArticleDetailPage({
    super.key,
    required this.url,
    required this.theme,
    required this.provider,
  });

  @override
  State<ArticleDetailPage> createState() => _ArticleDetailPageState();
}

class _ArticleDetailPageState extends State<ArticleDetailPage> {
  ArticleDetail? article;
  bool isLoading = true;

////////////////////////////////////////////////////////////
  /// 🔥 FETCH DATA
////////////////////////////////////////////////////////////
  @override
  void initState() {
    super.initState();
    fetchArticle();
  }

  Future<void> fetchArticle() async {
    final response = await http.post(
      Uri.parse(
          'https://backend-node-js-mega-news-mobile-six.vercel.app/api/gestion_app/getDataArticleByUrl'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        "urlArticle": widget.url,
        "keyTheme": widget.theme,
        "nameProvider": widget.provider
      }),
    );

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);

      if (decoded['reponse'] == true) {
        setState(() {
          article = ArticleDetail.fromJson(decoded['infosArticle']);
          isLoading = false;
        });
      }
    } else {
      setState(() => isLoading = false);
    }
  }

////////////////////////////////////////////////////////////
  /// 🔥 RENDER DOM
////////////////////////////////////////////////////////////
  Widget buildContent() {
    if (article == null) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: article!.childrenDom.map<Widget>((item) {
        switch (item['balise']) {
          case 'h2':
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                item['content'],
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            );

          case 'p':
          default:
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                item['content'],
                style: TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: Colors.grey.shade800,
                ),
              ),
            );
        }
      }).toList(),
    );
  }

////////////////////////////////////////////////////////////
  /// 🔥 UI
////////////////////////////////////////////////////////////
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Article"),
        backgroundColor: Colors.black,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : article == null
              ? const Center(child: Text("Erreur chargement"))
              : SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ////////////////////////////////////////////////////////////
                      /// 🔥 IMAGE
                      ////////////////////////////////////////////////////////////
                      Stack(
                        children: [
                          Image.network(
                            article!.image,
                            width: double.infinity,
                            height: 250,
                            fit: BoxFit.cover,
                          ),
                          Container(
                            height: 250,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.black.withOpacity(0.7),
                                  Colors.transparent
                                ],
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 16,
                            left: 16,
                            right: 16,
                            child: Text(
                              article!.titre,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          )
                        ],
                      ),

                      ////////////////////////////////////////////////////////////
                      /// 🔥 META
                      ////////////////////////////////////////////////////////////
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Text(
                              article!.time,
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                            const Spacer(),
                            Text(
                              widget.provider,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.deepPurple,
                              ),
                            ),
                          ],
                        ),
                      ),

                      ////////////////////////////////////////////////////////////
                      /// 🔥 CONTENT
                      ////////////////////////////////////////////////////////////
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: buildContent(),
                      ),

                      const SizedBox(height: 40),
                    ],
                  ),
                ),
    );
  }
}
