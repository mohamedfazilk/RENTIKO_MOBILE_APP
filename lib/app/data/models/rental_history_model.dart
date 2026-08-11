/// Model for rental history operations returned by
/// GET /api/tenant/sites/{siteId}/rental/history?limit=N
class RentalHistoryOperation {
  final String operationId;
  final String kind; // 'rental_items', 'return', 'warehouse'
  final DateTime committedAt;
  final RentalHistoryActor actor;
  final List<RentalHistoryLine> lines;

  RentalHistoryOperation({
    required this.operationId,
    required this.kind,
    required this.committedAt,
    required this.actor,
    required this.lines,
  });

  factory RentalHistoryOperation.fromJson(Map<String, dynamic> json) {
    return RentalHistoryOperation(
      operationId: json['operationId']?.toString() ?? '',
      kind: json['kind']?.toString() ?? 'rental_items',
      committedAt:
          DateTime.tryParse(json['committedAt']?.toString() ?? '') ??
          DateTime.now(),
      actor: RentalHistoryActor.fromJson(
        json['actor'] is Map
            ? Map<String, dynamic>.from(json['actor'])
            : <String, dynamic>{},
      ),
      lines: (json['lines'] is List)
          ? (json['lines'] as List)
                .map(
                  (e) => RentalHistoryLine.fromJson(
                    Map<String, dynamic>.from(e as Map),
                  ),
                )
                .toList()
          : [],
    );
  }

  /// Human-readable label for the operation kind
  String get kindLabel {
    switch (kind) {
      case 'rental_items':
        return 'Load-Out';
      case 'return':
        return 'Site Verification';
      case 'warehouse':
        return 'Warehouse Check';
      default:
        return kind.replaceAll('_', ' ').toUpperCase();
    }
  }
}

class RentalHistoryActor {
  final String userId;
  final String name;

  RentalHistoryActor({required this.userId, required this.name});

  factory RentalHistoryActor.fromJson(Map<String, dynamic> json) {
    return RentalHistoryActor(
      userId: json['userId']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unknown',
    );
  }
}

class RentalHistoryLine {
  final String clientLineId;
  final String kind; // 'product', 'unit', 'box'
  final String? productId;
  final String? unitId;
  final String? boxUnitId;
  final String productName;
  final String productCode;
  final String? unitCode;
  final int quantity;
  final String? verdict; // 'okay', 'damaged', 'missing', null
  final String? resolvedIssueId;
  final List<dynamic> issueEvents;
  final List<DamageRecord> damageRecords;

  RentalHistoryLine({
    required this.clientLineId,
    required this.kind,
    this.productId,
    this.unitId,
    this.boxUnitId,
    required this.productName,
    required this.productCode,
    this.unitCode,
    required this.quantity,
    this.verdict,
    this.resolvedIssueId,
    this.issueEvents = const [],
    this.damageRecords = const [],
  });

  factory RentalHistoryLine.fromJson(Map<String, dynamic> json) {
    final subject = json['subject'] is Map
        ? Map<String, dynamic>.from(json['subject'])
        : <String, dynamic>{};
    final display = json['display'] is Map
        ? Map<String, dynamic>.from(json['display'])
        : <String, dynamic>{};

    return RentalHistoryLine(
      clientLineId: json['clientLineId']?.toString() ?? '',
      kind:
          subject['kind']?.toString() ?? json['kind']?.toString() ?? 'product',
      productId: subject['productId']?.toString(),
      unitId: subject['unitId']?.toString(),
      boxUnitId: subject['boxUnitId']?.toString(),
      productName:
          display['productName']?.toString() ??
          json['productName']?.toString() ??
          'Item',
      productCode:
          display['productCode']?.toString() ??
          json['productCode']?.toString() ??
          '',
      unitCode: display['unitCode']?.toString(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      verdict: json['verdict']?.toString(),
      resolvedIssueId: json['resolvedIssueId']?.toString(),
      issueEvents: json['issueEvents'] is List
          ? json['issueEvents'] as List
          : [],
      damageRecords: (json['damageRecords'] is List)
          ? (json['damageRecords'] as List)
                .map(
                  (e) => DamageRecord.fromJson(
                    Map<String, dynamic>.from(e as Map),
                  ),
                )
                .toList()
          : [],
    );
  }
}

class DamageEvidence {
  final String evidenceId;
  final String imageUrl;

  DamageEvidence({required this.evidenceId, required this.imageUrl});

  factory DamageEvidence.fromJson(dynamic json) {
    if (json is Map) {
      return DamageEvidence(
        evidenceId:
            json['evidenceId']?.toString() ??
            json['photoId']?.toString() ??
            json['id']?.toString() ??
            '',
        imageUrl:
            json['imageUrl']?.toString() ??
            json['url']?.toString() ??
            json['image']?.toString() ??
            '',
      );
    }
    return DamageEvidence(evidenceId: '', imageUrl: json?.toString() ?? '');
  }
}

class DamageRecord {
  final String damageReportId;
  final String description;
  final List<DamageEvidence> evidenceItems;

  DamageRecord({
    required this.damageReportId,
    required this.description,
    this.evidenceItems = const [],
  });

  List<String> get evidence => evidenceItems.map((e) => e.imageUrl).toList();

  factory DamageRecord.fromJson(Map<String, dynamic> json) {
    return DamageRecord(
      damageReportId: json['damageReportId']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      evidenceItems: (json['evidence'] is List)
          ? (json['evidence'] as List)
                .map((e) => DamageEvidence.fromJson(e))
                .where((e) => e.imageUrl.isNotEmpty)
                .toList()
          : [],
    );
  }
}
