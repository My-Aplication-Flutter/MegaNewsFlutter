import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../menu.dart';
import './../Models/Category.dart';
import './../Screens/listNewsByCategorie.dart';
import './../Services/api_service.dart';

class CategoriesListNewsBySection extends StatefulWidget {
  final String sectionKey;
  final String sectionValue;

  const CategoriesListNewsBySection({
    super.key,
    required this.sectionKey,
    required this.sectionValue,
  });

  @override
  State<CategoriesListNewsBySection> createState() =>
      CategoriesListNewsBySectionState();
}

class CategoriesListNewsBySectionState
    extends State<CategoriesListNewsBySection> {
  List<Category> categories = [];

  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    fetchCategories();
  }

  double getResponsiveFontSize(BuildContext context) {
    double width = MediaQuery.of(context).size.width;

    if (width < 600) return 16; // 📱 Mobile
    if (width < 1024) return 22; // 📱 Grande tablette
    return 26; // 💻 Desktop
  }

  ////////////////////////////////////////////////////////////
  /// FETCH
  ////////////////////////////////////////////////////////////
  Future<void> fetchCategories() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final data = await ApiService.fetchCategories(
        sectionKey: widget.sectionKey,
      );

      if (!mounted) return;

      setState(() {
        categories = data;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  ////////////////////////////////////////////////////////////
  /// UI
  ////////////////////////////////////////////////////////////
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.sectionValue.toUpperCase(),
          style:
              const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.deepPurple,
        centerTitle: true,
      ),
      drawer: const SideMenu(),

      ////////////////////////////////////////////////////////////
      /// FAB (ERREUR)
      ////////////////////////////////////////////////////////////
      floatingActionButton: errorMessage != null
          ? FloatingActionButton.extended(
              onPressed: fetchCategories,
              backgroundColor: Colors.deepPurple,
              icon: const Icon(Icons.refresh),
              label: const Text("Réessayer"),
            )
          : null,

      ////////////////////////////////////////////////////////////
      /// BODY
      ////////////////////////////////////////////////////////////
      body: isLoading
          ? const Center(child: CircularProgressIndicator())

          /// ERROR
          : errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline,
                          size: 60, color: Colors.redAccent),
                      const SizedBox(height: 16),
                      const Text("Erreur de chargement"),
                      const SizedBox(height: 8),
                      Text(errorMessage!),
                    ],
                  ),
                )

              /// EMPTY
              : categories.isEmpty
                  ? const Center(
                      child: Text("Aucune catégorie trouvée"),
                    )

                  ////////////////////////////////////////////////////////////
                  /// LIST
                  ////////////////////////////////////////////////////////////
                  : ListView.builder(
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
                                  sectionValue: widget.sectionValue,
                                  themeKey: category.key,
                                  themeValue: category.value,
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
                            margin: const EdgeInsets.symmetric(
                                vertical: 8, horizontal: 4),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                  vertical: 12, horizontal: 16),
                              leading: CircleAvatar(
                                backgroundColor: Colors.deepPurple.shade100,
                                child: const Icon(Icons.article,
                                    color: Colors.deepPurple),
                              ),
                              title: Text(
                                category.value,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: getResponsiveFontSize(context),
                                ),
                              ),
                              trailing: const Icon(
                                Icons.arrow_forward_ios,
                                size: 18,
                                color: Colors.grey,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
