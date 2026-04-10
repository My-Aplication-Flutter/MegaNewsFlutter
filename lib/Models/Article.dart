class Article {
  final String titre;
  final String subtitle;
  final String href;
  final String image;
  final String source;
  final String categorie;
  bool isNew;

  Article({
    required this.titre,
    required this.subtitle,
    required this.href,
    required this.image,
    required this.source,
    required this.categorie,
    this.isNew = false,
  });

  factory Article.fromJson(Map<String, dynamic> json) {
    return Article(
      titre: json['titre'] ?? '',
      subtitle: json['subtitle'] ?? '',
      href: json['href'] ?? '',
      image: json['image'] ?? '',
      source: json['source'] ?? '',
      categorie: json['categorie'] ?? '',
    );
  }
}
