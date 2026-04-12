class ArticleDetail {
  final String titre;
  final String image;
  final String time;
  final String author;
  final List<dynamic> childrenDom;

  ////////////////////////////////////////////////////////////
  /// 🔥 NOUVEAUX CHAMPS (OPTIONNELS)
  ////////////////////////////////////////////////////////////
  final String provider;
  final String theme;

  ArticleDetail({
    required this.titre,
    required this.image,
    required this.time,
    required this.author,
    required this.childrenDom,
    // 🔥 valeurs par défaut (IMPORTANT)
    this.provider = "Unknown",
    this.theme = "general",
  });

  factory ArticleDetail.fromJson(Map<String, dynamic> json) {
    return ArticleDetail(
      titre: json['titre'] ?? '',
      image: json['image'] ?? '',
      time: json['time'] ?? '',
      author: json['author'] ?? '',
      childrenDom: json['childrenDom'] ?? [],
      // 🔥 SAFE (ne casse rien si absent)
      provider: json['provider'] ?? "Unknown",
      theme: json['theme'] ?? "general",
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
      // 🔥 ajout sans impact
      'provider': provider,
      'theme': theme,
    };
  }

  ArticleDetail copyWith({
    String? provider,
    String? theme,
  }) {
    return ArticleDetail(
      titre: titre,
      image: image,
      time: time,
      author: author,
      childrenDom: childrenDom,
      provider: provider ?? this.provider,
      theme: theme ?? this.theme,
    );
  }
}
