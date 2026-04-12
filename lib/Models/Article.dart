class Article {
  final String titre;
  final String subtitle;
  final String href;
  final String image;
  final String source;
  final String categorie;
  bool isNew;

  ////////////////////////////////////////////////////////////
  /// 🔥 NOUVEAUX CHAMPS (OPTIONNELS)
  ////////////////////////////////////////////////////////////

  final String theme;

  Article({
    required this.titre,
    required this.subtitle,
    required this.href,
    required this.image,
    required this.source,
    required this.categorie,
    this.isNew = false,
    this.theme = "general",
  });

  factory Article.fromJson(Map<String, dynamic> json) {
    return Article(
      titre: json['titre'] ?? '',
      subtitle: json['subtitle'] ?? '',
      href: json['href'] ?? '',
      image: json['image'] ?? '',
      source: json['source'] ?? '',
      categorie: json['categorie'] ?? '',
      // 🔥 SAFE (ne casse rien si absent)
      theme: json['theme'] ?? "general",
    );
  }

  Article copyWith({
    String? theme,
  }) {
    return Article(
      titre: titre,
      subtitle: subtitle,
      href: href,
      image: image,
      source: source,
      categorie: categorie,
      theme: theme ?? this.theme,
    );
  }
}
