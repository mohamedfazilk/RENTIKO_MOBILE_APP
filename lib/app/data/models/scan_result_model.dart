import 'product_model.dart';

class ScanResultModel {
  final String kind;
  final ProductModel? product;

  ScanResultModel({
    required this.kind,
    this.product,
  });

  factory ScanResultModel.fromJson(Map<String, dynamic> json) {
    return ScanResultModel(
      kind: json['kind']?.toString() ?? '',
      product: json['product'] != null && json['product'] is Map
          ? ProductModel.fromJson(Map<String, dynamic>.from(json['product']))
          : null,
    );
  }

  bool get isProduct => kind == 'product' && product != null;
}
