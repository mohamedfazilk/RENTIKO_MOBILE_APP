import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class SalaryTotalsModel {
  final int earnedPaise;
  final int paidPaise;
  final int unpaidPaise;
  final int trackedEarningsPaise;
  final int startingBalancePaise;
  final int paidThroughRentikoPaise;
  final int outstandingPaise;

  SalaryTotalsModel({
    this.earnedPaise = 0,
    this.paidPaise = 0,
    this.unpaidPaise = 0,
    this.trackedEarningsPaise = 0,
    this.startingBalancePaise = 0,
    this.paidThroughRentikoPaise = 0,
    this.outstandingPaise = 0,
  });

  factory SalaryTotalsModel.fromJson(dynamic json) {
    if (json == null) {
      return SalaryTotalsModel();
    }

    final Map<dynamic, dynamic> map = json is Map<dynamic, dynamic>
        ? (json['data'] is Map ? json['data'] : json)
        : {};

    final trackedEarnings = _toInt(
      map['trackedEarningsPaise'] ?? map['trackedEarnings'],
    );
    final startingBalance = _toInt(
      map['startingBalancePaise'] ?? map['startingBalance'],
    );
    final paidThroughRentiko = _toInt(
      map['paidThroughRentikoPaise'] ?? map['paidThroughRentiko'],
    );
    final outstanding = _toInt(map['outstandingPaise'] ?? map['outstanding']);

    // Total Earned: includes tracked salary + starting balance (matches web),
    // or explicit earnedPaise/totalEarnedPaise if backend provides it.
    final earned = map['earnedPaise'] != null
        ? _toInt(map['earnedPaise'])
        : map['totalEarnedPaise'] != null
        ? _toInt(map['totalEarnedPaise'])
        : (trackedEarnings + startingBalance);

    // Total Paid: paid through Rentiko or explicit paidPaise/totalPaidPaise
    final paid = map['paidPaise'] != null
        ? _toInt(map['paidPaise'])
        : map['totalPaidPaise'] != null
        ? _toInt(map['totalPaidPaise'])
        : paidThroughRentiko;

    // Unpaid / Outstanding balance
    final unpaid = map['unpaidPaise'] != null
        ? _toInt(map['unpaidPaise'])
        : map['outstandingPaise'] != null
        ? outstanding
        : map['unpaidSalaryPaise'] != null
        ? _toInt(map['unpaidSalaryPaise'])
        : (earned - paid);

    return SalaryTotalsModel(
      earnedPaise: earned,
      paidPaise: paid,
      unpaidPaise: unpaid,
      trackedEarningsPaise: trackedEarnings,
      startingBalancePaise: startingBalance,
      paidThroughRentikoPaise: paidThroughRentiko,
      outstandingPaise: outstanding != 0 ? outstanding : unpaid,
    );
  }

  double get earnedRupees => earnedPaise / 100.0;
  double get paidRupees => paidPaise / 100.0;
  double get unpaidRupees => unpaidPaise / 100.0;
  double get trackedEarningsRupees => trackedEarningsPaise / 100.0;
  double get startingBalanceRupees => startingBalancePaise / 100.0;
  double get outstandingRupees => outstandingPaise / 100.0;

  String get formattedEarned => _formatCurrency(earnedRupees);
  String get formattedPaid => _formatCurrency(paidRupees);
  String get formattedUnpaid => _formatCurrency(unpaidRupees);
  String get formattedTrackedEarnings => _formatCurrency(trackedEarningsRupees);
  String get formattedStartingBalance => _formatCurrency(startingBalanceRupees);
  String get formattedOutstanding => _formatCurrency(outstandingRupees);

  static int _toInt(dynamic val) {
    if (val == null) return 0;
    if (val is int) return val;
    if (val is num) return val.toInt();
    return int.tryParse(val.toString()) ?? 0;
  }

  static String _formatCurrency(double amount) {
    final formatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: amount % 1 == 0 ? 0 : 2,
    );
    return formatter.format(amount);
  }
}

class SalaryRequestModel {
  final String id;
  final int amountPaise;
  final String? note;
  final String? createdAt;
  final String status;
  final String? approvedAt;
  final String? approvedBy;
  final String? paymentId;
  final String? paymentStatus;
  final String? paymentVoidedAt;
  final String? paymentVoidReason;
  final String? rejectedAt;
  final String? rejectedBy;
  final String? rejectionReason;
  final String? cancelledAt;

  SalaryRequestModel({
    required this.id,
    required this.amountPaise,
    this.note,
    this.createdAt,
    this.status = 'pending',
    this.approvedAt,
    this.approvedBy,
    this.paymentId,
    this.paymentStatus,
    this.paymentVoidedAt,
    this.paymentVoidReason,
    this.rejectedAt,
    this.rejectedBy,
    this.rejectionReason,
    this.cancelledAt,
  });

  factory SalaryRequestModel.fromJson(dynamic json) {
    if (json == null || json is! Map<String, dynamic>) {
      return SalaryRequestModel(id: '', amountPaise: 0);
    }
    return SalaryRequestModel(
      id: json['id']?.toString() ?? '',
      amountPaise: _toInt(json['amountPaise'] ?? json['amount']),
      note: json['note']?.toString(),
      createdAt: json['createdAt']?.toString(),
      status: json['status']?.toString().toLowerCase() ?? 'pending',
      approvedAt: json['approvedAt']?.toString(),
      approvedBy: json['approvedBy']?.toString(),
      paymentId: json['paymentId']?.toString(),
      paymentStatus: json['paymentStatus']?.toString(),
      paymentVoidedAt: json['paymentVoidedAt']?.toString(),
      paymentVoidReason: json['paymentVoidReason']?.toString(),
      rejectedAt: json['rejectedAt']?.toString(),
      rejectedBy: json['rejectedBy']?.toString(),
      rejectionReason: json['rejectionReason']?.toString(),
      cancelledAt: json['cancelledAt']?.toString(),
    );
  }

  double get amountRupees => amountPaise / 100.0;

  String get formattedAmount {
    final formatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: amountRupees % 1 == 0 ? 0 : 2,
    );
    return formatter.format(amountRupees);
  }

  String get displayDate {
    if (createdAt == null || createdAt!.isEmpty) return 'N/A';
    try {
      final dt = DateTime.parse(createdAt!).toLocal();
      return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
    } catch (_) {
      return createdAt!;
    }
  }

  String? get displayApprovedAt {
    if (approvedAt == null || approvedAt!.isEmpty) return null;
    try {
      final dt = DateTime.parse(approvedAt!).toLocal();
      return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
    } catch (_) {
      return approvedAt;
    }
  }

  String? get displayRejectedAt {
    if (rejectedAt == null || rejectedAt!.isEmpty) return null;
    try {
      final dt = DateTime.parse(rejectedAt!).toLocal();
      return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
    } catch (_) {
      return rejectedAt;
    }
  }

  String? get displayCancelledAt {
    if (cancelledAt == null || cancelledAt!.isEmpty) return null;
    try {
      final dt = DateTime.parse(cancelledAt!).toLocal();
      return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
    } catch (_) {
      return cancelledAt;
    }
  }

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved' || status == 'paid';
  bool get isRejected => status == 'rejected';
  bool get isCancelled => status == 'cancelled';

  String get statusLabel {
    switch (status) {
      case 'approved':
      case 'paid':
        return 'Approved';
      case 'rejected':
        return 'Rejected';
      case 'cancelled':
        return 'Cancelled';
      case 'pending':
      default:
        return 'Pending';
    }
  }

  Color get statusColor {
    switch (status) {
      case 'approved':
      case 'paid':
        return const Color(0xFF10B981);
      case 'rejected':
        return const Color(0xFFEF4444);
      case 'cancelled':
        return const Color(0xFF6B7280);
      case 'pending':
      default:
        return const Color(0xFFF59E0B);
    }
  }

  Color get statusBgColor {
    switch (status) {
      case 'approved':
      case 'paid':
        return const Color(0xFF10B981).withValues(alpha: 0.12);
      case 'rejected':
        return const Color(0xFFEF4444).withValues(alpha: 0.12);
      case 'cancelled':
        return const Color(0xFF6B7280).withValues(alpha: 0.12);
      case 'pending':
      default:
        return const Color(0xFFF59E0B).withValues(alpha: 0.14);
    }
  }

  IconData get statusIcon {
    switch (status) {
      case 'approved':
      case 'paid':
        return Icons.check_circle_outline_rounded;
      case 'rejected':
        return Icons.cancel_outlined;
      case 'cancelled':
        return Icons.remove_circle_outline_rounded;
      case 'pending':
      default:
        return Icons.hourglass_top_rounded;
    }
  }

  static int _toInt(dynamic val) {
    if (val == null) return 0;
    if (val is int) return val;
    if (val is num) return val.toInt();
    return int.tryParse(val.toString()) ?? 0;
  }
}

class SalaryRequestsPageInfo {
  final String? nextCursor;
  final bool hasMore;
  final int limit;

  SalaryRequestsPageInfo({
    this.nextCursor,
    this.hasMore = false,
    this.limit = 50,
  });

  factory SalaryRequestsPageInfo.fromJson(dynamic json) {
    if (json == null || json is! Map<String, dynamic>) {
      return SalaryRequestsPageInfo();
    }
    return SalaryRequestsPageInfo(
      nextCursor: json['nextCursor']?.toString(),
      hasMore: json['hasMore'] == true,
      limit: json['limit'] is int ? json['limit'] : 50,
    );
  }
}

class SalaryLedgerEntryModel {
  final String id;
  final String kind;
  final String title;
  final String? subtitle;
  final String? siteName;
  final String? date;
  final int amountPaise;
  final int? durationMinutes;
  final int? ratePaise;
  final bool isCredit;

  SalaryLedgerEntryModel({
    required this.id,
    required this.kind,
    required this.title,
    this.subtitle,
    this.siteName,
    this.date,
    required this.amountPaise,
    this.durationMinutes,
    this.ratePaise,
    required this.isCredit,
  });

  factory SalaryLedgerEntryModel.fromJson(dynamic json) {
    if (json == null || json is! Map) {
      return SalaryLedgerEntryModel(
        id: '',
        kind: 'entry',
        title: 'Salary Entry',
        amountPaise: 0,
        isCredit: true,
      );
    }

    final map = Map<String, dynamic>.from(json);
    final rawKind = (map['kind'] ?? map['type'] ?? '').toString().toLowerCase();

    final rawAmount = _toInt(
      map['amount'] ?? map['amountPaise'] ?? map['signedAmountPaise'] ?? 0,
    );

    final isPayment = rawKind == 'payment' ||
        rawKind.contains('paid') ||
        rawKind.contains('debit') ||
        rawKind.contains('payout') ||
        rawAmount < 0;

    final rawLabel = map['label']?.toString() ?? map['expenseLabel']?.toString();
    final rawSite = map['siteName']?.toString();
    final rawDate = map['occurredOn']?.toString() ??
        map['date']?.toString() ??
        map['createdAt']?.toString();

    final durationMins = map['durationMinutes'] != null
        ? _toInt(map['durationMinutes'])
        : null;
    final rate = map['rate'] != null ? _toInt(map['rate']) : null;

    final String title = isPayment ? 'Salary paid' : 'Salary earned';

    final detailParts = <String>[];
    if (isPayment) {
      if (rawLabel != null && rawLabel.trim().isNotEmpty) {
        detailParts.add('Applied to ${rawLabel.trim()}');
      }
    } else {
      if (durationMins != null && durationMins > 0 && rate != null && rate > 0) {
        final hours = durationMins / 60.0;
        final hoursStr = hours % 1 == 0
            ? '${hours.toInt()}h'
            : '${hours.toStringAsFixed(1)}h';
        final rateRupees = rate / 100.0;
        final rateStr = rateRupees % 1 == 0
            ? '₹${rateRupees.toInt()}'
            : '₹${rateRupees.toStringAsFixed(2)}';
        detailParts.add('$hoursStr × $rateStr/hour');
      }
      if (rawLabel != null && rawLabel.trim().isNotEmpty) {
        detailParts.add(rawLabel.trim());
      }
    }

    return SalaryLedgerEntryModel(
      id: (map['paymentId'] ?? map['workEntryId'] ?? map['expenseId'] ?? map['id'] ?? '')
          .toString(),
      kind: rawKind,
      title: title,
      subtitle: detailParts.isEmpty ? null : detailParts.join(' · '),
      siteName: rawSite,
      date: rawDate,
      amountPaise: rawAmount.abs(),
      durationMinutes: durationMins,
      ratePaise: rate,
      isCredit: !isPayment,
    );
  }

  double get amountRupees => amountPaise / 100.0;

  String get formattedSignedAmount {
    final formatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: amountRupees % 1 == 0 ? 0 : 2,
    );
    return '${isCredit ? '+' : '-'}${formatter.format(amountRupees)}';
  }

  String get displayDate {
    if (date == null || date!.isEmpty) return '';
    try {
      final dt = DateTime.parse(date!).toLocal();
      return DateFormat('dd MMM yyyy').format(dt);
    } catch (_) {
      return date!;
    }
  }

  String get displaySubtitle {
    final parts = <String>[];
    if (siteName != null && siteName!.trim().isNotEmpty) {
      parts.add(siteName!.trim());
    }
    if (subtitle != null &&
        subtitle!.trim().isNotEmpty &&
        subtitle!.trim() != siteName?.trim()) {
      parts.add(subtitle!.trim());
    }
    return parts.join(' · ');
  }

  static int _toInt(dynamic val) {
    if (val == null) return 0;
    if (val is int) return val;
    if (val is num) return val.toInt();
    return int.tryParse(val.toString()) ?? 0;
  }
}
