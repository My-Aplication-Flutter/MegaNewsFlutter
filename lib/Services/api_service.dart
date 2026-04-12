import 'dart:convert';
import 'package:http/http.dart' as http;
import '../Models/ArticleDetail.dart';
import '../Models/Category.dart';

class ApiService {
  static const String baseUrl =
      'https://backend-node-js-mega-news-mobile-six.vercel.app/api/gestion_app';

////////////////////////////////////////////////////////////
  /// 🔥 FETCH ARTICLE
////////////////////////////////////////////////////////////
  static Future<ArticleDetail> fetchArticle({
    required String url,
    required String theme,
    required String provider,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/getDataArticleByUrl'),
            headers: {'Content-Type': 'application/json'},
            body: json.encode({
              "urlArticle": url,
              "keyTheme": theme,
              "nameProvider": provider
            }),
          )
          .timeout(const Duration(seconds: 10));

      final decoded = json.decode(response.body);

      if (response.statusCode == 200 && decoded['reponse'] == true) {
        return ArticleDetail.fromJson(decoded['infosArticle']).copyWith(
          theme: theme,
          provider: provider,
        );
        // return ArticleDetail.fromJson(decoded['infosArticle']);
      } else {
        throw Exception(decoded['message'] ?? 'Erreur API');
      }
    } catch (e) {
      throw Exception('Erreur réseau ou serveur: $e');
    }
  }

  static Future<List<Category>> fetchCategories(
      {required String sectionKey}) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/getListeCategoriesBySection'),
            headers: {
              'Content-Type': 'application/json',
            },
            body: json.encode({
              "nom_section": sectionKey,
            }),
          )
          .timeout(const Duration(seconds: 10));

      final decoded = json.decode(response.body);

      if (response.statusCode == 200 && decoded['reponse'] == true) {
        final List data = decoded['data'];

        return data.map((json) => Category.fromJson(json)).toList();
      } else {
        throw Exception(decoded['message'] ?? 'Erreur API');
      }
    } catch (e) {
      throw Exception('Erreur réseau ou serveur: $e');
    }
  }

  static Future<List> fetchProvidersByTheme(
      {required String sectionKey, required String themeKey}) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/getListeProvidersByTheme'),
            headers: {
              'Content-Type': 'application/json',
            },
            body: json.encode({
              "key_section": sectionKey,
              "key_theme": themeKey,
            }),
          )
          .timeout(const Duration(seconds: 10));

      final decoded = json.decode(response.body);

      if (response.statusCode == 200 && decoded['reponse'] == true) {
        final List data = decoded['data'];

        // return data.map((json) => Category.fromJson(json)).toList();
        return data;
      } else {
        throw Exception(decoded['message'] ?? 'Erreur API');
      }
    } catch (e) {
      throw Exception('Erreur réseau ou serveur: $e');
    }
  }

  static Future<List> fetchArticlesByProvider(
      {required String sectionKey,
      required String themeKey,
      required String provider,
      required num currentPage}) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/getListeNewArticlesBThemeAndSource'),
            headers: {
              'Content-Type': 'application/json',
            },
            body: json.encode({
              "keySection": sectionKey,
              "keyTheme": themeKey,
              "nameProvider": provider,
              "numPage": currentPage
            }),
          )
          .timeout(const Duration(seconds: 10));

      final decoded = json.decode(response.body);

      if (response.statusCode == 200 && decoded['reponse'] == true) {
        final List data = decoded['listArticles'];

        // return data.map((json) => Category.fromJson(json)).toList();
        return data;
      } else {
        throw Exception(decoded['message'] ?? 'Erreur API');
      }
    } catch (e) {
      throw Exception('Erreur réseau ou serveur: $e');
    }
  }
}
