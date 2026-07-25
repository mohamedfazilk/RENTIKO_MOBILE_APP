import 'rental_model.dart';
import 'site_model.dart';

class RentalUnitItem {
  final String id;
  final String code;
  final String status;

  RentalUnitItem({
    required this.id,
    required this.code,
    this.status = 'in_service',
  });

  factory RentalUnitItem.fromJson(Map<String, dynamic> json) {
    return RentalUnitItem(
      id: json['id']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      status: json['status']?.toString() ?? 'in_service',
    );
  }
}

class RentalBoxContent {
  final String kind;
  final String productId;
  final String name;
  final String code;
  final int quantity;

  RentalBoxContent({
    required this.kind,
    required this.productId,
    required this.name,
    required this.code,
    this.quantity = 1,
  });

  factory RentalBoxContent.fromJson(Map<String, dynamic> json) {
    return RentalBoxContent(
      kind: json['kind']?.toString() ?? 'product',
      productId: json['productId']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unnamed Product',
      code: json['code']?.toString() ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
    );
  }
}

class RentalBoxItem {
  final String id;
  final String code;
  final String status;
  final List<RentalBoxContent> contents;

  RentalBoxItem({
    required this.id,
    required this.code,
    this.status = 'in_service',
    this.contents = const [],
  });

  factory RentalBoxItem.fromJson(Map<String, dynamic> json) {
    List<RentalBoxContent> parseContents(dynamic list) {
      if (list is List) {
        return list
            .map((e) => RentalBoxContent.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      return [];
    }

    return RentalBoxItem(
      id: json['id']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      status: json['status']?.toString() ?? 'in_service',
      contents: parseContents(json['contents']),
    );
  }
}

class RentalAtSiteItem {
  final String kind; // 'product', 'unit_product', 'box'
  final String productId;
  final String name;
  final String code;
  final int quantity;
  final List<RentalUnitItem> units;
  final List<RentalBoxItem> boxes;

  RentalAtSiteItem({
    required this.kind,
    required this.productId,
    required this.name,
    required this.code,
    this.quantity = 1,
    this.units = const [],
    this.boxes = const [],
  });

  factory RentalAtSiteItem.fromJson(Map<String, dynamic> json) {
    List<RentalUnitItem> parseUnits(dynamic list) {
      if (list is List) {
        return list
            .map((e) => RentalUnitItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      return [];
    }

    List<RentalBoxItem> parseBoxes(dynamic list) {
      if (list is List) {
        return list
            .map((e) => RentalBoxItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      return [];
    }

    return RentalAtSiteItem(
      kind: json['kind']?.toString() ?? 'product',
      productId: json['productId']?.toString() ?? '',
      name: json['name']?.toString() ?? json['productName']?.toString() ?? 'Item',
      code: json['code']?.toString() ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ??
          ((json['units'] as List?)?.length ?? 1),
      units: parseUnits(json['units']),
      boxes: parseBoxes(json['boxes']),
    );
  }

  int get effectiveTotalQuantity {
    if (kind == 'product') return quantity;
    if (kind == 'unit_product') return units.isNotEmpty ? units.length : quantity;
    if (kind == 'box') return boxes.isNotEmpty ? boxes.length : quantity;
    return quantity;
  }
}

class RentalWorkspaceModel {
  final SiteModel site;
  final String stage;
  final String? nextAction;
  final List<RentalAtSiteItem> atSite;
  final List<RentalAtSiteItem> inTransit;
  final RentalIssues? issues;

  RentalWorkspaceModel({
    required this.site,
    this.stage = 'rented',
    this.nextAction,
    this.atSite = const [],
    this.inTransit = const [],
    this.issues,
  });

  factory RentalWorkspaceModel.fromJson(Map<String, dynamic> json) {
    SiteModel parseSite(dynamic siteJson) {
      if (siteJson is Map<String, dynamic>) {
        return SiteModel.fromJson(siteJson);
      }
      return SiteModel(id: '', name: 'Unnamed Site');
    }

    List<RentalAtSiteItem> parseItems(dynamic list) {
      if (list is List) {
        return list
            .map((e) => RentalAtSiteItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      return [];
    }

    return RentalWorkspaceModel(
      site: parseSite(json['site']),
      stage: json['stage']?.toString() ?? 'rented',
      nextAction: json['nextAction']?.toString(),
      atSite: parseItems(json['atSite']),
      inTransit: parseItems(json['inTransit']),
      issues: json['issues'] != null
          ? RentalIssues.fromJson(json['issues'])
          : null,
    );
  }
}
