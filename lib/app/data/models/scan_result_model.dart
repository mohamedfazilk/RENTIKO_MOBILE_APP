import 'product_model.dart';

class ScanResultModel {
  final String kind;
  final ProductModel? product;
  final ProductUnitModel? unit;

  ScanResultModel({
    required this.kind,
    this.product,
    this.unit,
  });

  factory ScanResultModel.fromJson(Map<String, dynamic> json) {
    final dataMap = (json['data'] != null && json['data'] is Map)
        ? Map<String, dynamic>.from(json['data'])
        : json;

    final kindStr = dataMap['kind']?.toString() ?? json['kind']?.toString() ?? '';

    ProductModel? parsedProduct;
    if (dataMap['product'] != null && dataMap['product'] is Map) {
      parsedProduct =
          ProductModel.fromJson(Map<String, dynamic>.from(dataMap['product']));
    } else if (dataMap['unit'] != null &&
        dataMap['unit'] is Map &&
        dataMap['unit']['product'] is Map) {
      parsedProduct = ProductModel.fromJson(
          Map<String, dynamic>.from(dataMap['unit']['product']));
    } else if (dataMap['box'] != null && dataMap['box'] is Map) {
      final b = Map<String, dynamic>.from(dataMap['box']);
      if (b['product'] is Map) {
        parsedProduct =
            ProductModel.fromJson(Map<String, dynamic>.from(b['product']));
      } else {
        parsedProduct = ProductModel.fromJson(b);
      }
    } else if (dataMap['boxUnit'] != null && dataMap['boxUnit'] is Map) {
      final bu = Map<String, dynamic>.from(dataMap['boxUnit']);
      if (bu['product'] is Map) {
        parsedProduct =
            ProductModel.fromJson(Map<String, dynamic>.from(bu['product']));
      } else {
        parsedProduct = ProductModel.fromJson(bu);
      }
    } else if (kindStr == 'product' && dataMap['id'] != null) {
      parsedProduct = ProductModel.fromJson(dataMap);
    }

    ProductUnitModel? parsedUnit;
    if (dataMap['unit'] != null && dataMap['unit'] is Map) {
      parsedUnit = ProductUnitModel.fromJson(
          Map<String, dynamic>.from(dataMap['unit']));
    }

    return ScanResultModel(
      kind: kindStr,
      product: parsedProduct,
      unit: parsedUnit,
    );
  }

  bool get isProduct =>
      (kind == 'product' || kind == 'item') && product != null;
  bool get isUnit =>
      (kind == 'unit' || kind == 'unit_product') && (unit != null || product != null);
  bool get isBox =>
      (kind == 'box' || kind == 'box_unit' || kind == 'boxUnit') || (product != null && product!.isBox);
  bool get isValid => product != null || unit != null;
}

