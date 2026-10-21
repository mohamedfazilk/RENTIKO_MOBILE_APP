class ProductModel {
  final String id;
  final String tenantId;
  final String categoryId;
  final String name;
  final String? notes;
  final double purchasePrice;
  final double dailyRentalPrice;
  final String trackingMode;
  final int stockQuantity;
  final String productCode;
  final String? purchaseDate;
  final bool isActive;
  final bool isBox;
  final int availableStockQuantity;
  final String? imageUrl;
  final String? qrPayload;
  final ProductCategory? category;
  final List<ProductUnitModel> units;

  double get effectivePrice =>
      dailyRentalPrice > 0 ? dailyRentalPrice : purchasePrice;

  String get formattedPrice {
    final p = effectivePrice;
    if (p <= 0) return '0';
    return p % 1 == 0 ? p.toInt().toString() : p.toStringAsFixed(2);
  }

  ProductModel({
    required this.id,
    required this.tenantId,
    required this.categoryId,
    required this.name,
    this.notes,
    required this.purchasePrice,
    required this.dailyRentalPrice,
    required this.trackingMode,
    required this.stockQuantity,
    required this.productCode,
    this.purchaseDate,
    required this.isActive,
    required this.isBox,
    required this.availableStockQuantity,
    this.imageUrl,
    this.qrPayload,
    this.category,
    this.units = const [],
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final stock =
        (json['stockQuantity'] as num?)?.toInt() ??
        int.tryParse(json['stockQuantity']?.toString() ?? '0') ??
        0;
    final availRaw = json['availableStockQuantity'];
    final avail = availRaw != null
        ? ((availRaw as num?)?.toInt() ??
              int.tryParse(availRaw.toString()) ??
              stock)
        : stock;

    return ProductModel(
      id: json['id'] ?? '',
      tenantId: json['tenantId'] ?? '',
      categoryId: json['categoryId'] ?? '',
      name: json['name'] ?? '',
      notes: json['notes'],
      purchasePrice:
          double.tryParse(json['purchasePrice']?.toString() ?? '0') ?? 0,
      dailyRentalPrice:
          double.tryParse(json['dailyRentalPrice']?.toString() ?? '0') ?? 0,
      trackingMode: json['trackingMode'] ?? 'individual',
      stockQuantity: stock,
      productCode: json['productCode'] ?? '',
      purchaseDate: json['purchaseDate'],
      isActive: json['isActive'] ?? true,
      isBox: json['isBox'] ?? false,
      availableStockQuantity: avail,
      imageUrl: json['imageUrl']?.toString(),
      qrPayload: json['qrPayload'],
      category: json['category'] != null && json['category'] is Map
          ? ProductCategory.fromJson(
              Map<String, dynamic>.from(json['category']),
            )
          : null,
      units: json['units'] != null && json['units'] is List
          ? (json['units'] as List)
                .whereType<Map>()
                .map(
                  (u) =>
                      ProductUnitModel.fromJson(Map<String, dynamic>.from(u)),
                )
                .toList()
          : [],
    );
  }

  /// Effective max quantity available for load-out
  int get maxAvailableStock => availableStockQuantity > 0
      ? availableStockQuantity
      : (stockQuantity > 0 ? stockQuantity : 999);

  /// Category-based emoji for display
  String get emoji {
    final catName = category?.name.toLowerCase() ?? '';
    switch (catName) {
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

class ProductCategory {
  final String id;
  final String name;

  ProductCategory({required this.id, required this.name});

  factory ProductCategory.fromJson(Map<String, dynamic> json) {
    return ProductCategory(id: json['id'] ?? '', name: json['name'] ?? '');
  }
}

class ProductUnitModel {
  final String id;
  final String productId;
  final String unitCode;
  final String unitStatus;
  final String custodyStatus;
  final String? currentSiteId;
  final double purchasePrice;
  final String? purchaseDate;
  final String? notes;
  final String? qrPayload;
  final String? containedInBox;

  ProductUnitModel({
    required this.id,
    required this.productId,
    required this.unitCode,
    required this.unitStatus,
    required this.custodyStatus,
    this.currentSiteId,
    required this.purchasePrice,
    this.purchaseDate,
    this.notes,
    this.qrPayload,
    this.containedInBox,
  });

  factory ProductUnitModel.fromJson(Map<String, dynamic> json) {
    return ProductUnitModel(
      id: json['id'] ?? '',
      productId: json['productId'] ?? '',
      unitCode: json['unitCode'] ?? '',
      unitStatus: json['unitStatus'] ?? '',
      custodyStatus: json['custodyStatus'] ?? '',
      currentSiteId: json['currentSiteId'],
      purchasePrice:
          double.tryParse(json['purchasePrice']?.toString() ?? '0') ?? 0,
      purchaseDate: json['purchaseDate'],
      notes: json['notes'],
      qrPayload: json['qrPayload'],
      containedInBox: json['containedInBox'] is Map
          ? json['containedInBox']['unitId']?.toString()
          : json['containedInBox']?.toString(),
    );
  }
}
