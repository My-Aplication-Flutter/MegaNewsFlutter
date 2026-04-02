
////////////////////////////////////////////////////////////
/// 🔥 MODEL CATEGORY
////////////////////////////////////////////////////////////
class Category {
  final String key;
  final String value;

  Category({required this.key, required this.value});

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      key: json['key'],
      value: json['value'],
    );
  }
}