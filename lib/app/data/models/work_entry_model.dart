import 'package:intl/intl.dart';

class WorkEntryModel {
  final String kind;
  final String? origin;
  final String id;
  final String? siteId;
  final String? siteStaffId;
  final String? staffUserId;
  final DateTime? startTime;
  final DateTime? endTime;
  final num? durationMinutes;
  final num? ratePaise;
  final num? estimatedAmountPaise;
  final num? amountPaise;
  final DateTime? approvedAt;
  final String? approvedBy;
  final DateTime? removedAt;
  final String? removedBy;
  final String? removalReason;
  final String? replacementForId;
  final String? replacementId;
  final String? expenseId;
  final List<String> expenseIds;
  final String condition;
  final num? version;
  final String? createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  WorkEntryModel({
    required this.kind,
    this.origin,
    required this.id,
    this.siteId,
    this.siteStaffId,
    this.staffUserId,
    this.startTime,
    this.endTime,
    this.durationMinutes,
    this.ratePaise,
    this.estimatedAmountPaise,
    this.amountPaise,
    this.approvedAt,
    this.approvedBy,
    this.removedAt,
    this.removedBy,
    this.removalReason,
    this.replacementForId,
    this.replacementId,
    this.expenseId,
    this.expenseIds = const [],
    this.condition = 'pending',
    this.version,
    this.createdBy,
    this.createdAt,
    this.updatedAt,
  });

  factory WorkEntryModel.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      if (val is DateTime) return val;
      try {
        return DateTime.parse(val.toString());
      } catch (_) {
        return null;
      }
    }

    List<String> parseList(dynamic val) {
      if (val is List) {
        return val.map((e) => e.toString()).toList();
      }
      return [];
    }

    return WorkEntryModel(
      kind: json['kind']?.toString() ?? 'timed',
      origin: json['origin']?.toString(),
      id: json['id']?.toString() ?? '',
      siteId: json['siteId']?.toString(),
      siteStaffId: json['siteStaffId']?.toString(),
      staffUserId: json['staffUserId']?.toString(),
      startTime: parseDate(json['startTime']),
      endTime: parseDate(json['endTime']),
      durationMinutes: json['durationMinutes'] is num
          ? json['durationMinutes'] as num
          : null,
      ratePaise: json['ratePaise'] is num ? json['ratePaise'] as num : null,
      estimatedAmountPaise: json['estimatedAmountPaise'] is num
          ? json['estimatedAmountPaise'] as num
          : null,
      amountPaise: json['amountPaise'] is num
          ? json['amountPaise'] as num
          : null,
      approvedAt: parseDate(json['approvedAt']),
      approvedBy: json['approvedBy']?.toString(),
      removedAt: parseDate(json['removedAt']),
      removedBy: json['removedBy']?.toString(),
      removalReason: json['removalReason']?.toString(),
      replacementForId: json['replacementForId']?.toString(),
      replacementId: json['replacementId']?.toString(),
      expenseId: json['expenseId']?.toString(),
      expenseIds: parseList(json['expenseIds']),
      condition: json['condition']?.toString() ?? 'pending',
      version: json['version'] is num ? json['version'] as num : null,
      createdBy: json['createdBy']?.toString(),
      createdAt: parseDate(json['createdAt']),
      updatedAt: parseDate(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'kind': kind,
      if (origin != null) 'origin': origin,
      'id': id,
      if (siteId != null) 'siteId': siteId,
      if (siteStaffId != null) 'siteStaffId': siteStaffId,
      if (staffUserId != null) 'staffUserId': staffUserId,
      if (startTime != null) 'startTime': startTime!.toIso8601String(),
      if (endTime != null) 'endTime': endTime!.toIso8601String(),
      if (durationMinutes != null) 'durationMinutes': durationMinutes,
      if (ratePaise != null) 'ratePaise': ratePaise,
      if (estimatedAmountPaise != null)
        'estimatedAmountPaise': estimatedAmountPaise,
      if (amountPaise != null) 'amountPaise': amountPaise,
      if (approvedAt != null) 'approvedAt': approvedAt!.toIso8601String(),
      if (approvedBy != null) 'approvedBy': approvedBy,
      if (removedAt != null) 'removedAt': removedAt!.toIso8601String(),
      if (removedBy != null) 'removedBy': removedBy,
      if (removalReason != null) 'removalReason': removalReason,
      if (replacementForId != null) 'replacementForId': replacementForId,
      if (replacementId != null) 'replacementId': replacementId,
      if (expenseId != null) 'expenseId': expenseId,
      if (expenseIds.isNotEmpty) 'expenseIds': expenseIds,
      'condition': condition,
      if (version != null) 'version': version,
      if (createdBy != null) 'createdBy': createdBy,
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
    };
  }

  bool get isTimed => kind.toLowerCase() == 'timed';
  bool get isLegacy => kind.toLowerCase() == 'legacy';
  bool get isPending => condition.toLowerCase() == 'pending';
  bool get isApproved => condition.toLowerCase() == 'approved';
  bool get isRemoved =>
      condition.toLowerCase() == 'removed' || removedAt != null;

  num get effectiveAmountPaise => estimatedAmountPaise ?? amountPaise ?? 0;

  String get displayTotalAmount {
    final rupees = effectiveAmountPaise / 100;
    final formatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    );
    return formatter.format(rupees);
  }

  String get displayRate {
    if (ratePaise == null || ratePaise == 0) return 'N/A';
    final rupees = (ratePaise! / 100).toStringAsFixed(0);
    return '₹$rupees/hr';
  }

  String get displayDuration {
    if (durationMinutes == null || durationMinutes! <= 0) return '0m';
    final total = durationMinutes!.toInt();
    final hours = total ~/ 60;
    final mins = total % 60;

    if (hours > 0 && mins > 0) {
      return '${hours}h ${mins}m';
    } else if (hours > 0) {
      return '${hours}h';
    } else {
      return '${mins}m';
    }
  }

  String get formattedStartTime {
    if (startTime == null) return 'N/A';
    return DateFormat('dd MMM yyyy, hh:mm a').format(startTime!.toLocal());
  }

  String get formattedEndTime {
    if (endTime == null) return 'N/A';
    return DateFormat('dd MMM yyyy, hh:mm a').format(endTime!.toLocal());
  }

  String get formattedDate {
    final refDate = startTime ?? createdAt;
    if (refDate == null) return 'N/A';
    return DateFormat('dd MMM yyyy').format(refDate.toLocal());
  }

  String get timeRange {
    if (startTime == null || endTime == null) return 'Duration entry';
    final startFmt = DateFormat('hh:mm a').format(startTime!.toLocal());
    final endFmt = DateFormat('hh:mm a').format(endTime!.toLocal());
    return '$startFmt - $endFmt';
  }
}

class WorkEntryHistoryModel {
  final dynamic id;
  final String action;
  final String? actorUserId;
  final String? performedAs;
  final String? reason;
  final WorkEntryModel? previous;
  final WorkEntryModel? resulting;
  final DateTime? createdAt;

  WorkEntryHistoryModel({
    required this.id,
    required this.action,
    this.actorUserId,
    this.performedAs,
    this.reason,
    this.previous,
    this.resulting,
    this.createdAt,
  });

  factory WorkEntryHistoryModel.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      if (val is DateTime) return val;
      try {
        return DateTime.parse(val.toString());
      } catch (_) {
        return null;
      }
    }

    return WorkEntryHistoryModel(
      id: json['id'],
      action: json['action']?.toString() ?? 'unknown',
      actorUserId: json['actorUserId']?.toString(),
      performedAs: json['performedAs']?.toString(),
      reason: json['reason']?.toString(),
      previous: json['previous'] is Map<String, dynamic>
          ? WorkEntryModel.fromJson(json['previous'] as Map<String, dynamic>)
          : null,
      resulting: json['resulting'] is Map<String, dynamic>
          ? WorkEntryModel.fromJson(json['resulting'] as Map<String, dynamic>)
          : null,
      createdAt: parseDate(json['createdAt']),
    );
  }

  String get formattedCreatedAt {
    if (createdAt == null) return 'N/A';
    return DateFormat('dd MMM yyyy, hh:mm a').format(createdAt!.toLocal());
  }
}

class WorkEntryPageResponse {
  final List<WorkEntryModel> items;
  final String? nextCursor;
  final bool hasMore;
  final int limit;

  WorkEntryPageResponse({
    required this.items,
    this.nextCursor,
    required this.hasMore,
    required this.limit,
  });

  factory WorkEntryPageResponse.fromJson(Map<String, dynamic> json) {
    final list =
        (json['items'] as List?)
            ?.map((e) => WorkEntryModel.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];

    final pageInfo = json['pageInfo'] is Map
        ? json['pageInfo'] as Map<String, dynamic>
        : {};

    return WorkEntryPageResponse(
      items: list,
      nextCursor: pageInfo['nextCursor']?.toString(),
      hasMore: pageInfo['hasMore'] == true,
      limit: pageInfo['limit'] is int ? pageInfo['limit'] as int : 50,
    );
  }
}
