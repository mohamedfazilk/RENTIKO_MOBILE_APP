import 'package:intl/intl.dart';

import 'rental_workspace_model.dart';

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

class WarehouseSiteHeader {
  final String siteId;
  final String siteName;
  final String eventDate;
  final String? eventEndDate;

  const WarehouseSiteHeader({
    required this.siteId,
    required this.siteName,
    required this.eventDate,
    this.eventEndDate,
  });

  factory WarehouseSiteHeader.fromJson(Map<String, dynamic> json) {
    return WarehouseSiteHeader(
      siteId: json['siteId']?.toString() ?? '',
      siteName: json['siteName']?.toString() ?? 'Site',
      eventDate: json['eventDate']?.toString() ?? '',
      eventEndDate: json['eventEndDate']?.toString(),
    );
  }

  static WarehouseSiteHeader? tryParse(dynamic json) {
    if (json is! Map) return null;
    final header = WarehouseSiteHeader.fromJson(_map(json));
    return header.siteId.isEmpty ? null : header;
  }

  String get displayDates {
    String format(String raw) {
      final parsed = DateTime.tryParse(raw);
      return parsed == null ? raw : DateFormat('dd MMM').format(parsed);
    }

    if (eventDate.isEmpty) return '';
    final start = format(eventDate);
    if (eventEndDate == null ||
        eventEndDate!.isEmpty ||
        eventEndDate == eventDate) {
      return start;
    }
    return '$start – ${format(eventEndDate!)}';
  }
}

class WarehouseCustomerHeader {
  final String partyId;
  final String contactName;
  final String? companyName;
  final String mobile;

  const WarehouseCustomerHeader({
    required this.partyId,
    required this.contactName,
    this.companyName,
    required this.mobile,
  });

  factory WarehouseCustomerHeader.fromJson(Map<String, dynamic> json) {
    return WarehouseCustomerHeader(
      partyId: json['partyId']?.toString() ?? '',
      contactName: json['contactName']?.toString() ?? '',
      companyName: json['companyName']?.toString(),
      mobile: json['mobile']?.toString() ?? '',
    );
  }

  static WarehouseCustomerHeader? tryParse(dynamic json) =>
      json is Map ? WarehouseCustomerHeader.fromJson(_map(json)) : null;

  String get displayName {
    final company = companyName?.trim() ?? '';
    if (company.isNotEmpty &&
        company.toLowerCase() != contactName.toLowerCase()) {
      return '$contactName ($company)';
    }
    return contactName;
  }
}

class WarehouseCandidateRow {
  final WarehouseSiteHeader site;
  final WarehouseCustomerHeader? customer;
  final String subjectKind; // 'product' | 'unit' | 'box'
  final String? productId;
  final String? unitId;
  final String? boxUnitId;
  final String productName;
  final String productCode;
  final String? unitCode;
  final int quantity;
  final String sourceCustody; // 'in_transit' | 'at_site'
  final List<RentalBoxContent> contents;

  const WarehouseCandidateRow({
    required this.site,
    this.customer,
    required this.subjectKind,
    this.productId,
    this.unitId,
    this.boxUnitId,
    required this.productName,
    required this.productCode,
    this.unitCode,
    required this.quantity,
    required this.sourceCustody,
    this.contents = const [],
  });

  factory WarehouseCandidateRow.fromJson(Map<String, dynamic> json) {
    final subject = _map(json['subject']);
    final display = _map(json['display']);
    final contents = json['contents'] is List
        ? (json['contents'] as List)
              .whereType<Map>()
              .map((c) => RentalBoxContent.fromJson(_map(c)))
              .toList()
        : <RentalBoxContent>[];
    return WarehouseCandidateRow(
      site: WarehouseSiteHeader.fromJson(_map(json['site'])),
      customer: WarehouseCustomerHeader.tryParse(json['customer']),
      subjectKind: subject['kind']?.toString() ?? 'product',
      productId: subject['productId']?.toString(),
      unitId: subject['unitId']?.toString(),
      boxUnitId: subject['boxUnitId']?.toString(),
      productName: display['productName']?.toString() ?? 'Item',
      productCode: display['productCode']?.toString() ?? '',
      unitCode: display['unitCode']?.toString(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      sourceCustody: json['sourceCustody']?.toString() ?? 'in_transit',
      contents: contents,
    );
  }

  /// The gear identity, without the Site. Two rows for the same Product on
  /// two Sites share this key.
  String get subjectKey => switch (subjectKind) {
    'unit' => 'unit:$unitId',
    'box' => 'box:$boxUnitId',
    _ => 'product:$productId',
  };
}

class WarehouseSiteChoice {
  final WarehouseSiteHeader site;
  final WarehouseCustomerHeader? customer;
  final String sourceCustody;
  final int quantity;

  const WarehouseSiteChoice({
    required this.site,
    this.customer,
    required this.sourceCustody,
    required this.quantity,
  });

  factory WarehouseSiteChoice.fromJson(Map<String, dynamic> json) {
    return WarehouseSiteChoice(
      site: WarehouseSiteHeader.fromJson(_map(json['site'])),
      customer: WarehouseCustomerHeader.tryParse(json['customer']),
      sourceCustody: json['sourceCustody']?.toString() ?? 'in_transit',
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
    );
  }

  factory WarehouseSiteChoice.fromRow(WarehouseCandidateRow row) {
    return WarehouseSiteChoice(
      site: row.site,
      customer: row.customer,
      sourceCustody: row.sourceCustody,
      quantity: row.quantity,
    );
  }
}

class MixedLineResult {
  final bool accepted;
  final String clientLineId;
  final WarehouseSiteHeader? site;
  final String? damageReportId;
  final String verdict;
  final int quantity;
  final String? errorCode;
  final String? errorMessage;
  final List<WarehouseSiteChoice> siteChoices;

  /// For a quantity rejection: how many the Site can still take.
  final int? available;

  const MixedLineResult({
    this.available,
    required this.accepted,
    required this.clientLineId,
    this.site,
    this.damageReportId,
    this.verdict = 'okay',
    this.quantity = 0,
    this.errorCode,
    this.errorMessage,
    this.siteChoices = const [],
  });

  factory MixedLineResult.fromJson(Map<String, dynamic> json) {
    final value = _map(json['value']);
    final error = _map(json['error']);
    final candidates = error['candidates'] is List
        ? (error['candidates'] as List)
              .whereType<Map>()
              .map((c) => WarehouseSiteChoice.fromJson(_map(c)))
              .toList()
        : <WarehouseSiteChoice>[];
    return MixedLineResult(
      accepted: json['kind'] == 'accepted',
      clientLineId: json['clientLineId']?.toString() ?? '',
      site: WarehouseSiteHeader.tryParse(json['site']),
      damageReportId: value['damageReportId']?.toString(),
      verdict: value['verdict']?.toString() ?? 'okay',
      quantity: (value['quantity'] as num?)?.toInt() ?? 0,
      errorCode: (error['code'] ?? error['_tag'])?.toString(),
      errorMessage: error['message']?.toString(),
      siteChoices: candidates,
      available: (error['available'] as num?)?.toInt(),
    );
  }

  bool get needsSiteChoice => errorCode == 'WarehouseSiteChoiceRequired';
}

class MixedSiteOutcome {
  final WarehouseSiteHeader site;
  final WarehouseCustomerHeader? customer;
  final String operationId;
  final String stage;
  final int warehouseCandidateCount;

  const MixedSiteOutcome({
    required this.site,
    this.customer,
    required this.operationId,
    required this.stage,
    required this.warehouseCandidateCount,
  });

  factory MixedSiteOutcome.fromJson(Map<String, dynamic> json) {
    return MixedSiteOutcome(
      site: WarehouseSiteHeader.fromJson(_map(json['site'])),
      customer: WarehouseCustomerHeader.tryParse(json['customer']),
      operationId: json['operationId']?.toString() ?? '',
      stage: json['stage']?.toString() ?? '',
      warehouseCandidateCount:
          (json['warehouseCandidateCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class MixedWarehouseResponse {
  final String batchId;
  final List<MixedLineResult> results;
  final List<MixedSiteOutcome> sites;

  const MixedWarehouseResponse({
    required this.batchId,
    required this.results,
    required this.sites,
  });

  factory MixedWarehouseResponse.fromJson(Map<String, dynamic> json) {
    return MixedWarehouseResponse(
      batchId: json['batchId']?.toString() ?? '',
      results: json['results'] is List
          ? (json['results'] as List)
                .whereType<Map>()
                .map((r) => MixedLineResult.fromJson(_map(r)))
                .toList()
          : const [],
      sites: json['sites'] is List
          ? (json['sites'] as List)
                .whereType<Map>()
                .map((s) => MixedSiteOutcome.fromJson(_map(s)))
                .toList()
          : const [],
    );
  }
}

class MissingIssue {
  final String issueId;
  final String checkpoint; // 'return' | 'warehouse'
  final String subjectKind; // 'product' | 'unit' | 'box' | 'box_content'
  final String? productId;
  final String? unitId;
  final String? boxUnitId;
  final String? boxContentId;
  final String productName;
  final String productCode;
  final String? unitCode;
  final int quantity;
  final WarehouseSiteHeader site;
  final WarehouseCustomerHeader? customer;

  const MissingIssue({
    required this.issueId,
    required this.checkpoint,
    required this.subjectKind,
    this.productId,
    this.unitId,
    this.boxUnitId,
    this.boxContentId,
    required this.productName,
    required this.productCode,
    this.unitCode,
    required this.quantity,
    required this.site,
    this.customer,
  });

  factory MissingIssue.fromJson(Map<String, dynamic> json) {
    final subject = _map(json['subject']);
    final display = _map(json['display']);
    final site = _map(json['site']);
    final customer = _map(json['customer']);
    return MissingIssue(
      issueId: (json['issueId'] ?? json['id'])?.toString() ?? '',
      checkpoint: json['checkpoint']?.toString() ?? 'return',
      subjectKind: subject['kind']?.toString() ?? 'product',
      productId: subject['productId']?.toString(),
      unitId: subject['unitId']?.toString(),
      boxUnitId: subject['boxUnitId']?.toString(),
      boxContentId: subject['boxContentId']?.toString(),
      productName: display['productName']?.toString() ?? 'Item',
      productCode: display['productCode']?.toString() ?? '',
      unitCode: display['unitCode']?.toString(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      site: WarehouseSiteHeader(
        siteId: site['siteId']?.toString() ?? '',
        siteName: site['siteName']?.toString() ?? 'Site',
        eventDate: site['eventDate']?.toString() ?? '',
        eventEndDate: site['eventEndDate']?.toString(),
      ),
      customer: customer.isEmpty
          ? null
          : WarehouseCustomerHeader(
              partyId: customer['partyId']?.toString() ?? '',
              contactName: customer['contactName']?.toString() ?? '',
              companyName: customer['companyName']?.toString(),
              mobile: customer['mobile']?.toString() ?? '',
            ),
    );
  }
}
