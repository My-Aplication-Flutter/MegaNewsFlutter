import 'package:flutter/material.dart';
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

  static const Color primaryColor = Color(0xFF5535A5);
  static const Color secondaryColor = Color(0xFF8063D6);
  static const Color backgroundColor = Color(0xFFF7F6FB);

  @override
  void initState() {
    super.initState();
    fetchCategories();
  }

  ////////////////////////////////////////////////////////////
  /// FETCH CATEGORIES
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
  /// RESPONSIVE GRID
  ////////////////////////////////////////////////////////////

  int getGridColumns(double width) {
    if (width >= 1200) return 4;
    if (width >= 850) return 3;
    if (width >= 550) return 2;
    return 1;
  }

  ////////////////////////////////////////////////////////////
  /// CATEGORY ICON
  ////////////////////////////////////////////////////////////

  IconData getCategoryIcon(int index) {
    final icons = [
      Icons.auto_stories_rounded,
      Icons.science_rounded,
      Icons.computer_rounded,
      Icons.public_rounded,
      Icons.lightbulb_rounded,
      Icons.newspaper_rounded,
      Icons.school_rounded,
      Icons.trending_up_rounded,
    ];

    return icons[index % icons.length];
  }

  ////////////////////////////////////////////////////////////
  /// CATEGORY CARD
  ////////////////////////////////////////////////////////////

  Widget buildCategoryCard(Category category, int index) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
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
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: primaryColor.withOpacity(0.08),
            ),
            boxShadow: [
              BoxShadow(
                color: primaryColor.withOpacity(0.045),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              // ICON
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      primaryColor.withOpacity(0.13),
                      secondaryColor.withOpacity(0.08),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  getCategoryIcon(index),
                  color: primaryColor,
                  size: 27,
                ),
              ),

              const SizedBox(width: 14),

              // TITLE
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      category.value,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF252238),
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      "Explorer les actualités",
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.black45,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // ARROW
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.07),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 13,
                  color: primaryColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  ////////////////////////////////////////////////////////////
  /// HEADER
  ////////////////////////////////////////////////////////////

  Widget buildHeader() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 18, 16, 20),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            primaryColor,
            secondaryColor,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withOpacity(0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.17),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.dashboard_rounded,
                  color: Colors.white,
                  size: 23,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  "${categories.length} catégories",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            "Explorez vos thèmes",
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            "Retrouvez les dernières actualités "
            "classées par thématique dans ${widget.sectionValue}.",
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: Colors.white.withOpacity(0.85),
            ),
          ),
        ],
      ),
    );
  }

  ////////////////////////////////////////////////////////////
  /// LOADING
  ////////////////////////////////////////////////////////////

  Widget buildLoading() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            color: primaryColor,
            strokeWidth: 3,
          ),
          SizedBox(height: 18),
          Text(
            "Chargement des catégories...",
            style: TextStyle(
              color: Colors.black54,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  ////////////////////////////////////////////////////////////
  /// ERROR
  ////////////////////////////////////////////////////////////

  Widget buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.07),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.cloud_off_rounded,
                color: Colors.redAccent,
                size: 45,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              "Impossible de charger les catégories",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              errorMessage ?? "Une erreur est survenue.",
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.black54,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 22),
            ElevatedButton.icon(
              onPressed: fetchCategories,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text("Réessayer"),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 13,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  ////////////////////////////////////////////////////////////
  /// EMPTY STATE
  ////////////////////////////////////////////////////////////

  Widget buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.folder_open_rounded,
            size: 65,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          const Text(
            "Aucune catégorie disponible",
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333044),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "Les catégories apparaîtront ici.",
            style: TextStyle(
              color: Colors.black45,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 20),
          TextButton.icon(
            onPressed: fetchCategories,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text("Actualiser"),
          ),
        ],
      ),
    );
  }

  ////////////////////////////////////////////////////////////
  /// MAIN UI
  ////////////////////////////////////////////////////////////

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      drawer: const SideMenu(),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        centerTitle: false,
        title: Text(
          widget.sectionValue.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.7,
          ),
        ),
        actions: [
          IconButton(
            tooltip: "Actualiser",
            onPressed: isLoading ? null : fetchCategories,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 5),
        ],
      ),
      body: isLoading
          ? buildLoading()
          : errorMessage != null
              ? buildError()
              : categories.isEmpty
                  ? buildEmpty()
                  : RefreshIndicator(
                      color: primaryColor,
                      onRefresh: fetchCategories,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final columns = getGridColumns(constraints.maxWidth);

                          return CustomScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            slivers: [
                              SliverToBoxAdapter(
                                child: buildHeader(),
                              ),
                              SliverPadding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  0,
                                  16,
                                  25,
                                ),
                                sliver: SliverGrid(
                                  delegate: SliverChildBuilderDelegate(
                                    (context, index) {
                                      final category = categories[index];

                                      return buildCategoryCard(
                                        category,
                                        index,
                                      );
                                    },
                                    childCount: categories.length,
                                  ),
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: columns,
                                    mainAxisSpacing: 13,
                                    crossAxisSpacing: 13,
                                    mainAxisExtent: 100,
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
    );
  }
}
