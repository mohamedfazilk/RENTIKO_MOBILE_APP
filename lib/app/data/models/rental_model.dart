import 'package:intl/intl.dart';
import 'site_model.dart';

class RentalCustomerModel {
  final String? name;
  final String? company;

  RentalCustomerModel({
    this.name,
    this.company,
  });

  factory RentalCustomerModel.fromJson(dynamic json) {
    if (json == null) return RentalCustomerModel();
    if (json is Map<String, dynamic>) {
      return RentalCustomerModel(
        name: json['name']?.toString(),
        company: json['company']?.toString(),
      );
    }
    return RentalCustomerModel();
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'company': company,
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

  RentalItemCounts({
    this.atSite = 0,
    this.inTransit = 0,
  });

  factory RentalItemCounts.fromJson(dynamic json) {
    if (json is Map<String, dynamic>) {
      return RentalItemCounts(
        atSite: (json['atSite'] as num?)?.toInt() ?? 0,
        inTransit: (json['inTransit'] as num?)?.toInt() ?? 0,
      );
    }
    return RentalItemCounts();
  }

  Map<String, dynamic> toJson() => {
        'atSite': atSite,
        'inTransit': inTransit,
      };
}

class RentalStageIssues {
  final int damaged;
  final int missing;

  RentalStageIssues({
    this.damaged = 0,
    this.missing = 0,
  });

  factory RentalStageIssues.fromJson(dynamic json) {
    if (json is Map<String, dynamic>) {
      return RentalStageIssues(
        damaged: (json['damaged'] as num?)?.toInt() ?? 0,
        missing: (json['missing'] as num?)?.toInt() ?? 0,
      );
    }
    return RentalStageIssues();
  }

  Map<String, dynamic> toJson() => {
        'damaged': damaged,
        'missing': missing,
      };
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

  RentalPageInfo({
    this.nextCursor,
    this.hasMore = false,
    this.limit = 50,
  });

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
  final String? mobile;
  final String? date;
  final String? eventEndDate;
  final List<String> eventDays;
  final String stage;
  final String? nextAction;
  final bool eventEnded;
  final RentalItemCounts? itemCounts;
  final RentalIssues? issues;
  final String? closedAt;

  RentalModel({
    required this.siteId,
    this.customer,
    required this.siteName,
    this.mobile,
    this.date,
    this.eventEndDate,
    this.eventDays = const [],
    this.stage = 'ready',
    this.nextAction,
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

    return RentalModel(
      siteId: json['siteId']?.toString() ?? json['id']?.toString() ?? '',
      customer: json['customer'] != null
          ? RentalCustomerModel.fromJson(json['customer'])
          : null,
      siteName: json['siteName']?.toString() ?? json['name']?.toString() ?? 'Unnamed Event',
      mobile: json['mobile']?.toString(),
      date: json['date']?.toString(),
      eventEndDate: json['eventEndDate']?.toString(),
      eventDays: parseDays(json['eventDays']),
      stage: json['stage']?.toString() ?? 'ready',
      nextAction: json['nextAction']?.toString(),
      eventEnded: json['eventEnded'] == true,
      itemCounts: json['itemCounts'] != null
          ? RentalItemCounts.fromJson(json['itemCounts'])
          : null,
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
  bool get isClosed => stage == 'closed' || closedAt != null;

  String get customerName => customer?.displayName ?? 'Unnamed Customer';
  String? get companyName => customer?.company;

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

      if (eventEndDate != null && eventEndDate!.isNotEmpty && eventEndDate != date) {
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
    switch (stage.toLowerCase()) {
      case 'closed':
        return 'Completed';
      case 'rented':
        return 'Ongoing';
      case 'return_verified':
      case 'return_verification':
        return 'Return Verification';
      case 'ready':
        return 'Upcoming';
      default:
        final formatted = stage.replaceAll('_', ' ');
        if (formatted.isEmpty) return stage;
        return formatted[0].toUpperCase() + formatted.substring(1);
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
      status: stage == 'closed' ? 'closed' : 'upcoming',
      stage: stage,
    );
  }
}
