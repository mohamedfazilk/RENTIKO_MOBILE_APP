import 'package:intl/intl.dart';

class ExpenseCategoryModel {
  final String id;
  final String name;
  final String kind;
  final int displayOrder;
  final String state;
  final bool required;

  ExpenseCategoryModel({
    required this.id,
    required this.name,
    required this.kind,
    required this.displayOrder,
    required this.state,
    required this.required,
  });

  factory ExpenseCategoryModel.fromJson(Map<String, dynamic> json) {
    return ExpenseCategoryModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      kind: json['kind']?.toString() ?? 'operating',
      displayOrder: (json['displayOrder'] is int)
          ? json['displayOrder']
          : int.tryParse(json['displayOrder']?.toString() ?? '0') ?? 0,
      state: json['state']?.toString() ?? 'active',
      required: json['required'] == true,
    );
  }
}

class ExpenseSubjectModel {
  final String id;
  final String label;
  final String kind;
  final String? productId;
  final String? productUnitId;
  final String state;

  ExpenseSubjectModel({
    required this.id,
    required this.label,
    required this.kind,
    this.productId,
    this.productUnitId,
    required this.state,
  });

  factory ExpenseSubjectModel.fromJson(Map<String, dynamic> json) {
    return ExpenseSubjectModel(
      id: json['id']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      kind: json['kind']?.toString() ?? 'other',
      productId: json['productId']?.toString(),
      productUnitId: json['productUnitId']?.toString(),
      state: json['state']?.toString() ?? 'active',
    );
  }
}

class ExpenseCounterpartyModel {
  final String kind; // 'none', 'party', 'staff'
  final String? partyId;
  final String? staffUserId;

  ExpenseCounterpartyModel({
    required this.kind,
    this.partyId,
    this.staffUserId,
  });

  factory ExpenseCounterpartyModel.fromJson(Map<String, dynamic> json) {
    return ExpenseCounterpartyModel(
      kind: json['kind']?.toString() ?? 'none',
      partyId: json['partyId']?.toString(),
      staffUserId: json['staffUserId']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{'kind': kind};
    if (kind == 'party' && partyId != null && partyId!.isNotEmpty) {
      map['partyId'] = partyId;
    }
    if (kind == 'staff' && staffUserId != null && staffUserId!.isNotEmpty) {
      map['staffUserId'] = staffUserId;
    }
    return map;
  }
}

class ExpenseModel {
  final String id;
  final String label;
  final int amountPaise;
  final int allocatedPaise;
  final int unpaidPaise;
  final String incurredOn;
  final String kind;
  final String? categoryId;
  final String? siteId;
  final String? subjectId;
  final ExpenseCounterpartyModel? counterparty;
  final String? templateId;
  final String? billImageUrl;
  final int? version;

  ExpenseModel({
    required this.id,
    required this.label,
    required this.amountPaise,
    this.allocatedPaise = 0,
    this.unpaidPaise = 0,
    required this.incurredOn,
    required this.kind,
    this.categoryId,
    this.siteId,
    this.subjectId,
    this.counterparty,
    this.templateId,
    this.billImageUrl,
    this.version,
  });

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    return ExpenseModel(
      id: json['id']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      amountPaise: (json['amountPaise'] is int)
          ? json['amountPaise']
          : int.tryParse(json['amountPaise']?.toString() ?? '0') ?? 0,
      allocatedPaise: (json['allocatedPaise'] is int)
          ? json['allocatedPaise']
          : int.tryParse(json['allocatedPaise']?.toString() ?? '0') ?? 0,
      unpaidPaise: (json['unpaidPaise'] is int)
          ? json['unpaidPaise']
          : int.tryParse(json['unpaidPaise']?.toString() ?? '0') ?? 0,
      incurredOn: json['incurredOn']?.toString() ?? '',
      kind: json['kind']?.toString() ?? 'operating',
      categoryId: json['categoryId']?.toString(),
      siteId: json['siteId']?.toString(),
      subjectId: json['subjectId']?.toString(),
      counterparty: json['counterparty'] is Map<String, dynamic>
          ? ExpenseCounterpartyModel.fromJson(json['counterparty'])
          : null,
      templateId: json['templateId']?.toString(),
      billImageUrl: json['billImageUrl']?.toString(),
      version: json['version'] is int ? json['version'] : null,
    );
  }

  double get amountRupees => amountPaise / 100.0;
  double get allocatedRupees => allocatedPaise / 100.0;
  double get unpaidRupees => unpaidPaise / 100.0;

  bool get isUnpaid => unpaidPaise > 0;
  bool get hasBill => billImageUrl != null && billImageUrl!.trim().isNotEmpty;

  String get formattedAmount {
    final formatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: amountRupees % 1 == 0 ? 0 : 2,
    );
    return formatter.format(amountRupees);
  }

  String get formattedUnpaid {
    final formatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: unpaidRupees % 1 == 0 ? 0 : 2,
    );
    return formatter.format(unpaidRupees);
  }

  String get formattedIncurredDate {
    if (incurredOn.isEmpty) return '';
    try {
      final date = DateTime.parse(incurredOn);
      return DateFormat('d MMM yyyy').format(date);
    } catch (_) {
      return incurredOn;
    }
  }

  ExpenseModel copyWith({
    String? id,
    String? label,
    int? amountPaise,
    int? allocatedPaise,
    int? unpaidPaise,
    String? incurredOn,
    String? kind,
    String? categoryId,
    String? siteId,
    String? subjectId,
    ExpenseCounterpartyModel? counterparty,
    String? templateId,
    String? billImageUrl,
    int? version,
  }) {
    return ExpenseModel(
      id: id ?? this.id,
      label: label ?? this.label,
      amountPaise: amountPaise ?? this.amountPaise,
      allocatedPaise: allocatedPaise ?? this.allocatedPaise,
      unpaidPaise: unpaidPaise ?? this.unpaidPaise,
      incurredOn: incurredOn ?? this.incurredOn,
      kind: kind ?? this.kind,
      categoryId: categoryId ?? this.categoryId,
      siteId: siteId ?? this.siteId,
      subjectId: subjectId ?? this.subjectId,
      counterparty: counterparty ?? this.counterparty,
      templateId: templateId ?? this.templateId,
      billImageUrl: billImageUrl ?? this.billImageUrl,
      version: version ?? this.version,
    );
  }
}
