import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../menu.dart';
import './../Models/Category.dart';
import './../Screens/listNewsByCategorie.dart';
import './../Services/api_service.dart';

class CategoriesListNewsBySection extends StatefulWidget {
  final String sectionKey;

  const CategoriesListNewsBySection({
    super.key,
    required this.sectionKey,
  });

  @override
  State<CategoriesListNewsBySection> createState() =>
      CategoriesListNewsBySectionState();
}

class CategoriesListNewsBySectionState
    extends State<CategoriesListNewsBySection> {
  late Future<List<Category>> futureCategories;

  bool hasError = false; // 🔥 NEW

  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    futureCategories = fetchCategories();
  }

////////////////////////////////////////////////////////////
  /// 🔥 API CALL
////////////////////////////////////////////////////////////

  Future<List<Category>> fetchCategories() async {
    setState(() {
      hasError = false; // reset error
    });

    try {
      final response = await http.post(
        Uri.parse(
            'https://backend-node-js-mega-news-mobile-six.vercel.app/api/gestion_app/getListeCategoriesBySection'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode({
          "nom_section": widget.sectionKey,
        }),
      );

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);

        if (decoded['reponse'] == true) {
          final List data = decoded['data'];

          return data.map((json) => Category.fromJson(json)).toList();
        } else {
          return [];
        }
      } else {
        throw Exception('Erreur serveur');
      }
    } catch (e) {
      setState(() {
        hasError = true; // 🔥 trigger FAB
      });
      rethrow;
    }
  }

////////////////////////////////////////////////////////////
  /// 🔥 RELOAD
////////////////////////////////////////////////////////////
  void reload() {
    setState(() {
      futureCategories = fetchCategories();
    });
  }

////////////////////////////////////////////////////////////
  /// 🔥 UI
////////////////////////////////////////////////////////////
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.sectionKey.toUpperCase(),
          style:
              const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.deepPurple,
        centerTitle: true,
      ),
      drawer: const SideMenu(),

////////////////////////////////////////////////////////////
      /// 🔥 FAB (VISIBLE SI ERREUR)
////////////////////////////////////////////////////////////
      floatingActionButton: hasError
          ? FloatingActionButton.extended(
              onPressed: reload,
              backgroundColor: Colors.deepPurple,
              icon: const Icon(Icons.refresh),
              label: const Text("Réessayer"),
            )
          : null,

////////////////////////////////////////////////////////////
      /// 🔥 BODY
////////////////////////////////////////////////////////////
      body: FutureBuilder<List<Category>>(
        future: futureCategories,
        builder: (context, snapshot) {
          /// LOADING
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          /// ERROR
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.error_outline, size: 60, color: Colors.redAccent),
                  SizedBox(height: 16),
                  Text(
                    "Erreur de chargement",
                    style: TextStyle(fontSize: 18),
                  ),
                  SizedBox(height: 8),
                  Text("Clique sur le bouton pour réessayer"),
                ],
              ),
            );
          }

          /// EMPTY
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text("Aucune catégorie trouvée"),
            );
          }

          final categories = snapshot.data!;

////////////////////////////////////////////////////////////
          /// 🔥 LIST UI
////////////////////////////////////////////////////////////
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final category = categories[index];

              return GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => NewsByCategoryPage(
                        sectionKey: widget.sectionKey,
                        themeKey: category.key,
                        provider: "01net.com",
                        keyCategorie: "securite",
                      ),
                    ),
                  );
                },
                child: Card(
                  elevation: 4,
                  shadowColor: Colors.deepPurple.withOpacity(0.3),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  margin:
                      const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 16),
                    leading: CircleAvatar(
                      backgroundColor: Colors.deepPurple.shade100,
                      child:
                          const Icon(Icons.article, color: Colors.deepPurple),
                    ),
                    title: Text(
                      category.value,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios,
                        size: 18, color: Colors.grey),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
