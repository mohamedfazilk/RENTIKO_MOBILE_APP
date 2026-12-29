import 'package:intl/intl.dart';
import 'package:rentiko/core/extensions/string_ext.dart';
import 'site_model.dart';

class RentalCustomerModel {
  final String? partyId;
  final String? name;
  final String? company;
  final String? mobile;

  RentalCustomerModel({this.partyId, this.name, this.company, this.mobile});

  factory RentalCustomerModel.fromJson(dynamic json) {
    if (json == null) return RentalCustomerModel();
    if (json is Map<String, dynamic>) {
      return RentalCustomerModel(
        partyId: json['partyId']?.toString() ?? json['id']?.toString(),
        name:
            json['contactName']?.toString() ??
            json['name']?.toString() ??
            json['displayName']?.toString() ??
            json['contact_name']?.toString(),
        company:
            json['companyName']?.toString() ??
            json['company']?.toString() ??
            json['company_name']?.toString(),
        mobile: json['mobile']?.toString() ?? json['phone']?.toString(),
      );
    }
    return RentalCustomerModel();
  }

  Map<String, dynamic> toJson() => {
    'partyId': partyId,
    'name': name,
    'company': company,
    'mobile': mobile,
  };

  String get displayName {
    if (name != null && name!.trim().isNotEmpty) return name!;
    if (company != null && company!.trim().isNotEmpty) return company!;
    return 'Unnamed Customer';
  }
}

class RentalItemCounts {
  final int atSite;
  final int inTransit;

  RentalItemCounts({this.atSite = 0, this.inTransit = 0});

  factory RentalItemCounts.fromJson(
    dynamic json, {
    int? atSiteCount,
    int? inTransitCount,
  }) {
    if (json is Map<String, dynamic>) {
      return RentalItemCounts(
        atSite: (json['atSite'] as num?)?.toInt() ?? atSiteCount ?? 0,
        inTransit: (json['inTransit'] as num?)?.toInt() ?? inTransitCount ?? 0,
      );
    }
    return RentalItemCounts(
      atSite: atSiteCount ?? 0,
      inTransit: inTransitCount ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {'atSite': atSite, 'inTransit': inTransit};
}

class RentalStageIssues {
  final int damaged;
  final int missing;

  RentalStageIssues({this.damaged = 0, this.missing = 0});

  factory RentalStageIssues.fromJson(dynamic json) {
    if (json is Map<String, dynamic>) {
      return RentalStageIssues(
        damaged: (json['damaged'] as num?)?.toInt() ?? 0,
        missing: (json['missing'] as num?)?.toInt() ?? 0,
      );
    }
    return RentalStageIssues();
  }

  Map<String, dynamic> toJson() => {'damaged': damaged, 'missing': missing};
}

class RentalIssues {
  final int damaged;
  final int missing;
  final RentalStageIssues? returnVerification;
  final RentalStageIssues? warehouseVerification;

  RentalIssues({
    this.damaged = 0,
    this.missing = 0,
    this.returnVerification,
    this.warehouseVerification,
  });

  factory RentalIssues.fromJson(dynamic json) {
    if (json is Map<String, dynamic>) {
      final byStage = json['byStage'] as Map<String, dynamic>?;
      return RentalIssues(
        damaged: (json['damaged'] as num?)?.toInt() ?? 0,
        missing: (json['missing'] as num?)?.toInt() ?? 0,
        returnVerification: byStage != null
            ? RentalStageIssues.fromJson(byStage['returnVerification'])
            : null,
        warehouseVerification: byStage != null
            ? RentalStageIssues.fromJson(byStage['warehouseVerification'])
            : null,
      );
    }
    return RentalIssues();
  }

  Map<String, dynamic> toJson() => {
    'damaged': damaged,
    'missing': missing,
    'byStage': {
      'returnVerification': returnVerification?.toJson(),
      'warehouseVerification': warehouseVerification?.toJson(),
    },
  };

  bool get hasIssues => damaged > 0 || missing > 0;
  bool get hasNoIssues => !hasIssues;
}

class RentalPageInfo {
  final String? nextCursor;
  final bool hasMore;
  final int limit;

  RentalPageInfo({this.nextCursor, this.hasMore = false, this.limit = 50});

  factory RentalPageInfo.fromJson(dynamic json) {
    if (json is Map<String, dynamic>) {
      return RentalPageInfo(
        nextCursor: json['nextCursor']?.toString(),
        hasMore: json['hasMore'] == true,
        limit: (json['limit'] as num?)?.toInt() ?? 50,
      );
    }
    return RentalPageInfo();
  }
}

class RentalModel {
  final String siteId;
  final RentalCustomerModel? customer;
  final String siteName;
  final String? eventLocation;
  final String? mobile;
  final String? date;
  final String? eventEndDate;
  final List<String> eventDays;
  final String stage;
  final String? nextAction;
  final List<String> availableActions;
  final bool eventEnded;
  final RentalItemCounts? itemCounts;
  final RentalIssues? issues;
  final String? closedAt;

  RentalModel({
    required this.siteId,
    this.customer,
    required this.siteName,
    this.eventLocation,
    this.mobile,
    this.date,
    this.eventEndDate,
    this.eventDays = const [],
    this.stage = 'ready',
    this.nextAction,
    this.availableActions = const [],
    this.eventEnded = false,
    this.itemCounts,
    this.issues,
    this.closedAt,
  });

  factory RentalModel.fromJson(Map<String, dynamic> json) {
    List<String> parseDays(dynamic days) {
      if (days is List) {
        return days.map((e) => e.toString()).toList();
      }
      return [];
    }

    final siteMap = (json['site'] is Map)
        ? Map<String, dynamic>.from(json['site'])
        : <String, dynamic>{};

    final customerMap = (json['customer'] is Map)
        ? Map<String, dynamic>.from(json['customer'])
        : null;

    final customerObj = customerMap != null
        ? RentalCustomerModel.fromJson(customerMap)
        : null;

    final String extractedSiteId =
        siteMap['siteId']?.toString() ??
        siteMap['id']?.toString() ??
        json['siteId']?.toString() ??
        json['id']?.toString() ??
        '';

    final String extractedSiteName =
        siteMap['siteName']?.toString() ??
        siteMap['name']?.toString() ??
        json['siteName']?.toString() ??
        json['name']?.toString() ??
        'Unnamed Event';

    final String? extractedEventLocation =
        siteMap['eventLocation']?.toString() ??
        json['eventLocation']?.toString();

    final String? extractedDate =
        siteMap['eventDate']?.toString() ??
        siteMap['date']?.toString() ??
        json['eventDate']?.toString() ??
        json['date']?.toString();

    final String? extractedEndDate =
        siteMap['eventEndDate']?.toString() ??
        siteMap['endDate']?.toString() ??
        json['eventEndDate']?.toString() ??
        json['event_end_date']?.toString();

    final String? extractedMobile =
        customerObj?.mobile ??
        customerMap?['mobile']?.toString() ??
        siteMap['mobile']?.toString() ??
        json['mobile']?.toString();

    List<String> parsedAvailableActions = [];
    if (json['availableActions'] is List) {
      parsedAvailableActions = (json['availableActions'] as List)
          .map((e) => e.toString())
          .toList();
    }

    String? extractedNextAction = json['nextAction']?.toString();
    if (extractedNextAction == null && parsedAvailableActions.isNotEmpty) {
      extractedNextAction = parsedAvailableActions.first;
    }

    final atSiteCount = (json['atSiteCount'] as num?)?.toInt();
    final inTransitCount = (json['inTransitCount'] as num?)?.toInt();

    RentalItemCounts? itemCounts;
    if (json['itemCounts'] != null ||
        atSiteCount != null ||
        inTransitCount != null) {
      itemCounts = RentalItemCounts.fromJson(
        json['itemCounts'],
        atSiteCount: atSiteCount,
        inTransitCount: inTransitCount,
      );
    }

    return RentalModel(
      siteId: extractedSiteId,
      customer: customerObj,
      siteName: extractedSiteName,
      eventLocation: extractedEventLocation,
      mobile: extractedMobile,
      date: extractedDate,
      eventEndDate: extractedEndDate,
      eventDays: parseDays(siteMap['eventDays'] ?? json['eventDays']),
      stage: json['stage']?.toString() ?? 'ready',
      nextAction: extractedNextAction,
      availableActions: parsedAvailableActions,
      eventEnded: json['eventEnded'] == true,
      itemCounts: itemCounts,
      issues: json['issues'] != null
          ? RentalIssues.fromJson(json['issues'])
          : null,
      closedAt: json['closedAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'siteId': siteId,
    'customer': customer?.toJson(),
    'siteName': siteName,
    'eventLocation': eventLocation,
    'mobile': mobile,
    'date': date,
    'eventEndDate': eventEndDate,
    'eventDays': eventDays,
    'stage': stage,
    'nextAction': nextAction,
    'eventEnded': eventEnded,
    'itemCounts': itemCounts?.toJson(),
    'issues': issues?.toJson(),
    'closedAt': closedAt,
  };

  // ── Helper Getters ────────────────────────────────────────────────────────
  bool get isClosed =>
      stage == 'closed' || stage == 'inventory_settled' || closedAt != null;

  String get customerName =>
      customer?.displayName.upperFirst ?? 'Unnamed Customer';
  String? get companyName => customer?.company.toString().upperFirst;

  /// Returns `eventLocation` when available, otherwise falls back to `siteName`.
  String get displayLocation {
    final loc = eventLocation?.trim();
    if (loc != null && loc.isNotEmpty) return loc;
    return siteName;
  }

  /// Returns month-year label like "JUL 2026" or "JUN 2026"
  String get monthGroupKey {
    final refDateStr = closedAt ?? date;
    if (refDateStr == null || refDateStr.isEmpty) return 'OTHER';

    try {
      final parsed = DateTime.parse(refDateStr);
      return DateFormat('MMM yyyy').format(parsed).toUpperCase();
    } catch (_) {
      return 'OTHER';
    }
  }

  /// Displays date range formatted e.g., "Jul 10 - Jul 12, 2025 (3 days)" or "Jul 18 - Jul 20, 2026"
  String get displayDateRange {
    if (date == null || date!.isEmpty) return 'No date specified';

    try {
      final startDt = DateTime.parse(date!);
      final startStr = DateFormat('MMM d').format(startDt);

      if (eventEndDate != null &&
          eventEndDate!.isNotEmpty &&
          eventEndDate != date) {
        final endDt = DateTime.parse(eventEndDate!);
        final endStr = DateFormat('MMM d, yyyy').format(endDt);

        final days = endDt.difference(startDt).inDays + 1;
        if (days > 1) {
          return '$startStr - $endStr ($days days)';
        }
        return '$startStr - $endStr';
      }

      return DateFormat('MMM d, yyyy').format(startDt);
    } catch (_) {
      return date!;
    }
  }

  String get formattedClosedDate {
    if (closedAt == null || closedAt!.isEmpty) return '';
    try {
      final dt = DateTime.parse(closedAt!);
      return DateFormat('MMM d, yyyy').format(dt);
    } catch (_) {
      return closedAt!;
    }
  }

  /// Human friendly stage label
  String get stageBadgeText {
    final s = stage.toLowerCase();
    switch (s) {
      case 'closed':
      case 'completed':
        return 'Completed';
      case 'inventory_settled':
        return 'Inventory Settled';
      case 'ongoing':
      case 'rented':
      case 'active':
        return 'Ongoing';
      case 'return_verified':
      case 'return_verification':
        return 'Return Verification';
      case 'upcoming':
      case 'ready':
        return 'Upcoming';
      default:
        final formatted = stage.replaceAll('_', ' ');
        if (formatted.isEmpty) return stage;
        return formatted
            .split(' ')
            .map((w) => w.isNotEmpty ? w[0].toUpperCase() + w.substring(1) : '')
            .join(' ');
    }
  }

  /// Next action display title
  String get actionButtonLabel {
    final action = nextAction?.toLowerCase() ?? '';
    if (action.contains('load_out') || stage == 'ready') {
      return 'Start Rental Load-Out';
    } else if (action.contains('return') || stage == 'rented') {
      return 'Verify Return';
    } else if (stage == 'closed') {
      return 'View Summary';
    }
    return 'View Rental';
  }

  /// Convert to `SiteModel` for seamless integration with existing load-out screens
  SiteModel toSiteModel() {
    return SiteModel(
      id: siteId,
      name: siteName,
      customer: SiteCustomerModel(
        name: customer?.name,
        company: customer?.company,
      ),
      mobile: mobile,
      date: date,
      eventEndDate: eventEndDate,
      eventDays: eventDays,
      status: stage,
      stage: stage,
    );
  }
}
