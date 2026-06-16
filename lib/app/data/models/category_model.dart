class CategoryModel {
  final String id;
  final String tenantId;
  final String name;
  final String createdAt;
  final String updatedAt;

  CategoryModel({
    required this.id,
    required this.tenantId,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'] ?? '',
      tenantId: json['tenantId'] ?? '',
      name: json['name'] ?? '',
      createdAt: json['createdAt'] ?? '',
      updatedAt: json['updatedAt'] ?? '',
    );
  }

  /// Get a category-appropriate emoji
  String get emoji {
    switch (name.toLowerCase()) {
      case 'audio':
        return '🎤';
      case 'lighting':
        return '💡';
      case 'cables':
        return '🔌';
      case 'computers':
        return '💻';
      case 'generators':
        return '⚡';
      case 'speakers':
        return '🔊';
      default:
        return '📦';
    }
  }
}
