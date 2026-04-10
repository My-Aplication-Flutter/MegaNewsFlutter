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

  // ✅ AJOUT CRITIQUE
  Map<String, dynamic> toJson() {
    return {
      'titre': titre,
      'image': image,
      'time': time,
      'author': author,
      'childrenDom': childrenDom,
    };
  }
}
