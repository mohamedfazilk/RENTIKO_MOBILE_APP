class CustomerPartyModel {
  final String id;
  final String? tenantId;
  final String contactName;
  final String? companyName;
  final String? companyLocation;
  final String? mobile;
  final String? email;
  final String? address;
  final String displayName;
  final int enquiryCount;

  CustomerPartyModel({
    required this.id,
    this.tenantId,
    required this.contactName,
    this.companyName,
    this.companyLocation,
    this.mobile,
    this.email,
    this.address,
    required this.displayName,
    this.enquiryCount = 0,
  });

  factory CustomerPartyModel.fromJson(Map<String, dynamic> json) {
    return CustomerPartyModel(
      id: json['id']?.toString() ?? '',
      tenantId: json['tenantId']?.toString(),
      contactName: json['contactName']?.toString() ?? '',
      companyName: json['companyName']?.toString(),
      companyLocation: json['companyLocation']?.toString(),
      mobile: json['mobile']?.toString(),
      email: json['email']?.toString(),
      address: json['address']?.toString(),
      displayName: json['displayName']?.toString() ??
          json['contactName']?.toString() ??
          json['companyName']?.toString() ??
          'Customer',
      enquiryCount: json['enquiryCount'] is int ? json['enquiryCount'] : 0,
    );
  }

  String get subtitleText {
    final List<String> parts = [];
    if (companyName != null && companyName!.trim().isNotEmpty) {
      parts.add(companyName!.trim());
    }
    if (contactName.trim().isNotEmpty && contactName.trim() != companyName?.trim()) {
      parts.add(contactName.trim());
    }
    if (mobile != null && mobile!.trim().isNotEmpty) {
      parts.add(mobile!.trim());
    }
    return parts.join(' · ');
  }
}
