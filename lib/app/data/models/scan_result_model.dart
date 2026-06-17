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
    return ScanResultModel(
      kind: json['kind']?.toString() ?? '',
      product: json['product'] != null && json['product'] is Map
          ? ProductModel.fromJson(Map<String, dynamic>.from(json['product']))
          : null,
      unit: json['unit'] != null && json['unit'] is Map
          ? ProductUnitModel.fromJson(Map<String, dynamic>.from(json['unit']))
          : null,
    );
  }

  bool get isProduct => kind == 'product' && product != null;
  bool get isUnit => kind == 'unit' && unit != null && product != null;
  bool get isValid => isProduct || isUnit;
}
