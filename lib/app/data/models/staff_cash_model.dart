import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class StaffCashSummaryModel {
  final int collectedPaise;
  final int spentPaise;
  final int returnedPaise;
  final int withStaffPaise;
  final int officeOwesPaise;
  final String? lastEntryDate;

  StaffCashSummaryModel({
    this.collectedPaise = 0,
    this.spentPaise = 0,
    this.returnedPaise = 0,
    this.withStaffPaise = 0,
    this.officeOwesPaise = 0,
    this.lastEntryDate,
  });

  factory StaffCashSummaryModel.fromJson(dynamic json) {
    if (json == null || json is! Map) {
      return StaffCashSummaryModel();
    }
    final map = json['data'] is Map ? json['data'] as Map : json;
    return StaffCashSummaryModel(
      collectedPaise: _toInt(map['collectedPaise']),
      spentPaise: _toInt(map['spentPaise']),
      returnedPaise: _toInt(map['returnedPaise']),
      withStaffPaise: _toInt(map['withStaffPaise']),
      officeOwesPaise: _toInt(map['officeOwesPaise']),
      lastEntryDate: map['lastEntryDate']?.toString(),
    );
  }

  bool get isOfficeOwes => officeOwesPaise > 0;
  bool get hasCashWithStaff => withStaffPaise > 0;
  bool get isSettled => !isOfficeOwes && !hasCashWithStaff;

  double get collectedRupees => collectedPaise / 100.0;
  double get spentRupees => spentPaise / 100.0;
  double get returnedRupees => returnedPaise / 100.0;
  double get withStaffRupees => withStaffPaise / 100.0;
  double get officeOwesRupees => officeOwesPaise / 100.0;

  String get formattedCollected => formatPaise(collectedPaise);
  String get formattedSpent => formatPaise(spentPaise);
  String get formattedReturned => formatPaise(returnedPaise);
  String get formattedWithStaff => formatPaise(withStaffPaise);
  String get formattedOfficeOwes => formatPaise(officeOwesPaise);

  String get formattedLastEntryDate {
    if (lastEntryDate == null || lastEntryDate!.trim().isEmpty) return '';
    try {
      final dt = DateTime.parse(lastEntryDate!).toLocal();
      return DateFormat('d MMM yyyy').format(dt);
    } catch (_) {
      return lastEntryDate!;
    }
  }

  static String formatPaise(int paise) {
    final rupees = paise / 100.0;
    final formatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: rupees % 1 == 0 ? 0 : 2,
    );
    return formatter.format(rupees);
  }

  static int _toInt(dynamic val) {
    if (val == null) return 0;
    if (val is int) return val;
    if (val is num) return val.toInt();
    return int.tryParse(val.toString()) ?? 0;
  }
}

class StaffCashLedgerEntryModel {
  final String id;
  final String date;
  final String entry;
  final String? siteName;
  final String kind; // collected | spent | returned | opening
  final int inPaise;
  final int outPaise;
  final int withStaffPaise;
  final int officeOwesPaise;

  StaffCashLedgerEntryModel({
    required this.id,
    required this.date,
    required this.entry,
    this.siteName,
    required this.kind,
    this.inPaise = 0,
    this.outPaise = 0,
    this.withStaffPaise = 0,
    this.officeOwesPaise = 0,
  });

  factory StaffCashLedgerEntryModel.fromJson(dynamic json) {
    if (json == null || json is! Map) {
      return StaffCashLedgerEntryModel(
        id: '',
        date: '',
        entry: '',
        kind: 'opening',
      );
    }
    return StaffCashLedgerEntryModel(
      id: json['id']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      entry: json['entry']?.toString() ?? '',
      siteName: json['siteName']?.toString(),
      kind: json['kind']?.toString().toLowerCase() ?? 'opening',
      inPaise: StaffCashSummaryModel._toInt(json['inPaise']),
      outPaise: StaffCashSummaryModel._toInt(json['outPaise']),
      withStaffPaise: StaffCashSummaryModel._toInt(json['withStaffPaise']),
      officeOwesPaise: StaffCashSummaryModel._toInt(json['officeOwesPaise']),
    );
  }

  bool get isInflow => inPaise > 0;
  bool get isOutflow => outPaise > 0;

  String get formattedDate {
    if (date.trim().isEmpty) return '';
    try {
      final dt = DateTime.parse(date).toLocal();
      return DateFormat('d MMM yyyy').format(dt);
    } catch (_) {
      return date;
    }
  }

  String get formattedSignedAmount {
    if (inPaise > 0) return '+${StaffCashSummaryModel.formatPaise(inPaise)}';
    if (outPaise > 0) return '-${StaffCashSummaryModel.formatPaise(outPaise)}';
    return '₹0';
  }

  String get formattedBalanceLabel {
    if (officeOwesPaise > 0) {
      return 'Office owes ${StaffCashSummaryModel.formatPaise(officeOwesPaise)}';
    }
    return 'With staff ${StaffCashSummaryModel.formatPaise(withStaffPaise)}';
  }

  String get kindLabel {
    switch (kind) {
      case 'collected':
        return 'Collected';
      case 'spent':
        return 'Spent';
      case 'returned':
        return 'Returned';
      case 'opening':
        return 'Opening';
      default:
        return kind;
    }
  }

  Color get kindColor {
    switch (kind) {
      case 'collected':
        return const Color(0xFF059669);
      case 'spent':
        return const Color(0xFFDC2626);
      case 'returned':
        return const Color(0xFF2563EB);
      case 'opening':
      default:
        return const Color(0xFF64748B);
    }
  }

  IconData get kindIcon {
    switch (kind) {
      case 'collected':
        return Icons.arrow_downward_rounded;
      case 'spent':
        return Icons.arrow_upward_rounded;
      case 'returned':
        return Icons.keyboard_return_rounded;
      case 'opening':
      default:
        return Icons.account_balance_wallet_outlined;
    }
  }
}
