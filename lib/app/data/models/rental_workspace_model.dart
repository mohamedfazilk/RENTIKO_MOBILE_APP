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
  final String boxContentId;
  final String? boxUnitId;
  final String? productId;
  final String name;
  final String code;
  final String? unitCode;
  final int quantity;

  RentalBoxContent({
    required this.kind,
    required this.boxContentId,
    this.boxUnitId,
    this.productId,
    required this.name,
    required this.code,
    this.unitCode,
    this.quantity = 1,
  });

  factory RentalBoxContent.fromJson(Map<String, dynamic> json) {
    final subject = json['subject'] is Map
        ? Map<String, dynamic>.from(json['subject'])
        : <String, dynamic>{};
    final display = json['display'] is Map
        ? Map<String, dynamic>.from(json['display'])
        : <String, dynamic>{};

    return RentalBoxContent(
      kind: subject['kind']?.toString() ?? json['kind']?.toString() ?? 'box_content',
      boxContentId: subject['boxContentId']?.toString() ??
          json['boxContentId']?.toString() ??
          json['id']?.toString() ??
          '',
      boxUnitId: subject['boxUnitId']?.toString() ?? json['boxUnitId']?.toString(),
      productId: subject['productId']?.toString() ?? json['productId']?.toString(),
      name: display['productName']?.toString() ??
          json['name']?.toString() ??
          json['productName']?.toString() ??
          'Content Item',
      code: display['productCode']?.toString() ??
          json['code']?.toString() ??
          json['productCode']?.toString() ??
          '',
      unitCode: display['unitCode']?.toString() ?? json['unitCode']?.toString(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
    );
  }

  String get displayCode {
    if (unitCode != null && unitCode!.isNotEmpty) return unitCode!;
    if (code.isNotEmpty) return code;
    return '';
  }

  String get displayNameWithCode {
    final c = displayCode;
    if (c.isNotEmpty) return '$name ($c)';
    return name;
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
  final String kind; // 'product', 'unit_product', 'unit', 'box'
  final String productId;
  final String? unitId;
  final String? boxUnitId;
  final String name;
  final String code;
  final String? unitCode;
  final int quantity;
  final List<RentalUnitItem> units;
  final List<RentalBoxItem> boxes;
  final List<RentalBoxContent> contents;

  RentalAtSiteItem({
    required this.kind,
    required this.productId,
    this.unitId,
    this.boxUnitId,
    required this.name,
    required this.code,
    this.unitCode,
    this.quantity = 1,
    this.units = const [],
    this.boxes = const [],
    this.contents = const [],
  });

  factory RentalAtSiteItem.fromJson(Map<String, dynamic> json) {
    final subject = json['subject'] is Map
        ? Map<String, dynamic>.from(json['subject'])
        : <String, dynamic>{};
    final display = json['display'] is Map
        ? Map<String, dynamic>.from(json['display'])
        : <String, dynamic>{};

    final kindStr =
        subject['kind']?.toString() ?? json['kind']?.toString() ?? 'product';

    final pId =
        subject['productId']?.toString() ??
        json['productId']?.toString() ??
        json['id']?.toString() ??
        '';

    final uId = subject['unitId']?.toString() ?? json['unitId']?.toString();
    final bUnitId =
        subject['boxUnitId']?.toString() ?? json['boxUnitId']?.toString();
    final uCode =
        display['unitCode']?.toString() ?? json['unitCode']?.toString();

    final nameStr =
        display['productName']?.toString() ??
        json['name']?.toString() ??
        json['productName']?.toString() ??
        'Item';

    final codeStr =
        display['productCode']?.toString() ??
        json['code']?.toString() ??
        json['productCode']?.toString() ??
        '';

    List<RentalUnitItem> parseUnits(dynamic list) {
      if (list is List && list.isNotEmpty) {
        return list
            .map((e) => RentalUnitItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      if (uCode != null && uCode.isNotEmpty) {
        return [RentalUnitItem(id: uId ?? '', code: uCode)];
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

    List<RentalBoxContent> parseContents(dynamic list) {
      if (list is List) {
        return list
            .map((e) => RentalBoxContent.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      return [];
    }

    final parsedUnits = parseUnits(json['units']);
    final parsedBoxes = parseBoxes(json['boxes']);
    final parsedContents = parseContents(json['contents']);

    return RentalAtSiteItem(
      kind: kindStr,
      productId: pId,
      unitId: uId,
      boxUnitId: bUnitId,
      name: nameStr,
      code: codeStr,
      unitCode: uCode ?? (parsedUnits.isNotEmpty ? parsedUnits.first.code : null),
      quantity:
          (json['quantity'] as num?)?.toInt() ??
          ((json['units'] as List?)?.length ?? 1),
      units: parsedUnits,
      boxes: parsedBoxes,
      contents: parsedContents,
    );
  }

  String? get effectiveUnitCode {
    if (unitCode != null && unitCode!.isNotEmpty) return unitCode;
    if (units.isNotEmpty && units.first.code.isNotEmpty) return units.first.code;
    return null;
  }

  String get displayCode {
    final uCode = effectiveUnitCode;
    if (uCode != null && uCode.isNotEmpty) return uCode;
    if (code.isNotEmpty) return code;
    return '';
  }

  String get displayNameWithCode {
    final c = displayCode;
    if (c.isNotEmpty) return '$name ($c)';
    return name;
  }

  int get effectiveTotalQuantity {
    if (kind == 'product') return quantity;
    if (kind == 'unit_product' || kind == 'unit') {
      return units.isNotEmpty ? units.length : quantity;
    }
    if (kind == 'box') return boxes.isNotEmpty ? boxes.length : quantity;
    return quantity;
  }

  RentalAtSiteItem copyWithQuantity(int newQuantity) {
    return RentalAtSiteItem(
      kind: kind,
      productId: productId,
      unitId: unitId,
      boxUnitId: boxUnitId,
      name: name,
      code: code,
      unitCode: unitCode,
      quantity: newQuantity,
      units: units,
      boxes: boxes,
      contents: contents,
    );
  }
}

class RentalIssueItem {
  final String issueId;
  final String checkpoint; // 'return', 'load_out'
  final String kind;
  final String productId;
  final String? unitId;
  final String productName;
  final String productCode;
  final String? unitCode;
  final int quantity;
  final String openedAt;
  final String issueKind; // 'damaged', 'missing'
  final String? damageDescription;
  final String? damageReportId;
  final List<String> damageEvidence;

  RentalIssueItem({
    required this.issueId,
    required this.checkpoint,
    required this.kind,
    required this.productId,
    this.unitId,
    required this.productName,
    required this.productCode,
    this.unitCode,
    required this.quantity,
    required this.openedAt,
    required this.issueKind,
    this.damageDescription,
    this.damageReportId,
    this.damageEvidence = const [],
  });

  factory RentalIssueItem.fromJson(Map<String, dynamic> json) {
    final subject = json['subject'] is Map
        ? Map<String, dynamic>.from(json['subject'])
        : <String, dynamic>{};
    final display = json['display'] is Map
        ? Map<String, dynamic>.from(json['display'])
        : <String, dynamic>{};
    final damage = json['damage'] is Map
        ? Map<String, dynamic>.from(json['damage'])
        : null;

    final uId = subject['unitId']?.toString() ?? json['unitId']?.toString();
    final uCode =
        display['unitCode']?.toString() ?? json['unitCode']?.toString();

    final evidenceList = <String>[];
    if (damage != null && damage['evidence'] is List) {
      for (final e in (damage['evidence'] as List)) {
        if (e is Map) {
          final url = e['imageUrl']?.toString() ??
              e['url']?.toString() ??
              e['image']?.toString() ??
              '';
          if (url.isNotEmpty) evidenceList.add(url);
        } else if (e is String && e.isNotEmpty) {
          evidenceList.add(e);
        }
      }
    }

    return RentalIssueItem(
      issueId: json['issueId']?.toString() ?? json['id']?.toString() ?? '',
      checkpoint: json['checkpoint']?.toString() ?? 'return',
      kind:
          subject['kind']?.toString() ?? json['kind']?.toString() ?? 'product',
      productId:
          subject['productId']?.toString() ??
          json['productId']?.toString() ??
          '',
      unitId: uId,
      productName:
          display['productName']?.toString() ??
          json['productName']?.toString() ??
          'Item',
      productCode:
          display['productCode']?.toString() ??
          json['productCode']?.toString() ??
          '',
      unitCode: uCode,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      openedAt: json['openedAt']?.toString() ?? '',
      issueKind: json['issueKind']?.toString() ?? 'damaged',
      damageDescription: damage?['description']?.toString(),
      damageReportId: damage?['damageReportId']?.toString(),
      damageEvidence: evidenceList,
    );
  }

  String get displayCode {
    if (unitCode != null && unitCode!.isNotEmpty) return unitCode!;
    if (productCode.isNotEmpty) return productCode;
    return '';
  }

  String get displayNameWithCode {
    final c = displayCode;
    if (c.isNotEmpty) return '$productName ($c)';
    return productName;
  }

  RentalAtSiteItem toAtSiteItem() {
    return RentalAtSiteItem(
      kind: kind,
      productId: productId,
      unitId: unitId,
      name: productName,
      code: productCode,
      unitCode: unitCode,
      quantity: quantity,
    );
  }
}

class RentalWorkspaceModel {
  final SiteModel site;
  final String stage;
  final String? nextAction;
  final List<RentalAtSiteItem> atSite;
  final List<RentalAtSiteItem> inTransit;
  final List<RentalAtSiteItem> rentalItems;
  final List<RentalAtSiteItem> warehouseCandidates;
  final List<RentalIssueItem> issuesList;
  final RentalIssues? issues;

  RentalWorkspaceModel({
    required this.site,
    this.stage = 'rented',
    this.nextAction,
    this.atSite = const [],
    this.inTransit = const [],
    this.rentalItems = const [],
    this.warehouseCandidates = const [],
    this.issuesList = const [],
    this.issues,
  });

  factory RentalWorkspaceModel.fromJson(Map<String, dynamic> json) {
    final stageStr = json['stage']?.toString() ?? 'ongoing';

    SiteModel parseSite(dynamic siteJson, dynamic customerJson) {
      final siteMap = siteJson is Map
          ? Map<String, dynamic>.from(siteJson)
          : <String, dynamic>{};
      final custMap = customerJson is Map
          ? Map<String, dynamic>.from(customerJson)
          : null;

      final mergedJson = <String, dynamic>{
        ...siteMap,
        if (custMap != null) 'customer': custMap,
        if (custMap?['mobile'] != null) 'mobile': custMap!['mobile'],
        'status': stageStr,
        'stage': stageStr,
        'eventDate': siteMap['eventDate'] ?? siteMap['date'],
        'date': siteMap['date'] ?? siteMap['eventDate'],
        'eventEndDate': siteMap['eventEndDate'],
      };

      return SiteModel.fromJson(mergedJson);
    }

    List<RentalAtSiteItem> parseItems(dynamic list) {
      if (list is List) {
        return list
            .map((e) => RentalAtSiteItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      return [];
    }

    List<RentalIssueItem> parseIssues(dynamic list) {
      if (list is List) {
        return list
            .map((e) => RentalIssueItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      return [];
    }

    final rentalItemsList = parseItems(json['rentalItems']);
    final warehouseCandidatesList = parseItems(json['warehouseCandidates']);
    final atSiteList = json['atSite'] != null
        ? parseItems(json['atSite'])
        : rentalItemsList;
    final effectiveAtSite = atSiteList;

    final issuesRaw = json['issues'];
    final parsedIssuesList = parseIssues(issuesRaw);
    RentalIssues? parsedIssuesSummary;
    if (issuesRaw is Map<String, dynamic>) {
      parsedIssuesSummary = RentalIssues.fromJson(issuesRaw);
    }

    return RentalWorkspaceModel(
      site: parseSite(json['site'], json['customer']),
      stage: stageStr,
      nextAction: json['nextAction']?.toString(),
      atSite: effectiveAtSite,
      inTransit: parseItems(json['inTransit']),
      rentalItems: rentalItemsList,
      warehouseCandidates: warehouseCandidatesList,
      issuesList: parsedIssuesList,
      issues: parsedIssuesSummary,
    );
  }
}
