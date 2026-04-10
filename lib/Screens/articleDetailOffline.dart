import 'dart:io';
import 'package:flutter/material.dart';

class ArticleDetailOfflinePage extends StatelessWidget {
  final Map<String, dynamic> article;

  const ArticleDetailOfflinePage({super.key, required this.article});

  @override
  Widget build(BuildContext context) {
    final details = article['details'] ?? {};
    final content = details['childrenDom'] ?? [];

    final localImage = article['image_local'];
    final networkImage = article['image'];

    return Scaffold(
      appBar: AppBar(
        title: Text(article['title'] ?? article['titre'] ?? ''),
        backgroundColor: Colors.deepPurple,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ////////////////////////////////////////////////////////////
            /// 🖼️ IMAGE OFFLINE PRIORITAIRE
            ////////////////////////////////////////////////////////////
            if (localImage != null && localImage.toString().isNotEmpty)
              Image.file(
                File(localImage),
                width: double.infinity,
                height: 220,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return _fallbackImage(networkImage);
                },
              )
            else if (networkImage != null)
              _fallbackImage(networkImage),

            ////////////////////////////////////////////////////////////
            /// 📰 TITLE
            ////////////////////////////////////////////////////////////
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                details['titre'] ?? article['title'] ?? '',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            ////////////////////////////////////////////////////////////
            /// 📄 CONTENT (childrenDom)
            ////////////////////////////////////////////////////////////
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: content.map<Widget>((item) {
                  final type = item['balise'];
                  final text = item['content'] ?? '';
                  final img = item['src']; // 🔥 si image dans contenu

                  ////////////////////////////////////////////////////
                  /// 🖼️ IMAGE DANS CONTENU (OFFLINE SI POSSIBLE)
                  ////////////////////////////////////////////////////
                  if (type == 'img' && img != null) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Image.network(
                        img,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.broken_image),
                      ),
                    );
                  }

                  ////////////////////////////////////////////////////
                  /// 🔠 H2
                  ////////////////////////////////////////////////////
                  if (type == 'h2') {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        text,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  }

                  ////////////////////////////////////////////////////
                  /// 📄 PARAGRAPHE
                  ////////////////////////////////////////////////////
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      text,
                      style: const TextStyle(fontSize: 16, height: 1.5),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  ////////////////////////////////////////////////////////////
  /// 🌐 FALLBACK IMAGE NETWORK
  ////////////////////////////////////////////////////////////
  Widget _fallbackImage(String? url) {
    if (url == null) {
      return const SizedBox(
        height: 220,
        child: Center(child: Icon(Icons.image_not_supported)),
      );
    }

    return Image.network(
      url,
      width: double.infinity,
      height: 220,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => const SizedBox(
        height: 220,
        child: Center(child: Icon(Icons.broken_image)),
      ),
    );
  }
}
