import 'dart:convert';
import 'package:rentiko/app/data/models/product_model.dart';
import 'package:rentiko/app/data/models/scan_result_model.dart';

void main() {
  final jsonString = '''{
    "kind": "product",
    "product": {
      "id": "5ddb1a27-3ace-4e9d-a6fc-502024b30777",
      "tenantId": "b0a1d5e0-0000-4000-8000-000000000001",
      "categoryId": "1a76aad0-ac6f-4a51-a39d-168aec8141f9",
      "name": "1400 VTEC AMP 1200*2WAHAT 2/1 FYCASE",
      "notes": null,
      "purchasePrice": "30000.00",
      "dailyRentalPrice": "500.00",
      "trackingMode": "individual",
      "stockQuantity": 6,
      "productCode": "1400-VTEC",
      "purchaseDate": "2018-01-01",
      "isActive": true,
      "isBox": false,
      "createdAt": "2026-06-03T12:29:42.349Z",
      "updatedAt": "2026-06-03T12:29:42.349Z"
    }
  }''';

  try {
    dynamic decoded = jsonDecode(jsonString);
    final result = ScanResultModel.fromJson(decoded);
    print('Success: \${result.product?.name}');
  } catch (e, st) {
    print('Error: \$e\\n\$st');
  }
}
