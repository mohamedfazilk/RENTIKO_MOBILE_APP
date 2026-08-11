class SiteCustomerModel {
  final String? partyId;
  final String? name;
  final String? company;

  SiteCustomerModel({this.partyId, this.name, this.company});

  factory SiteCustomerModel.fromJson(dynamic json) {
    if (json == null) return SiteCustomerModel();
    if (json is String) {
      return SiteCustomerModel(partyId: json);
    }
    if (json is Map<String, dynamic>) {
      return SiteCustomerModel(
        partyId: json['partyId'] ?? json['id'],
        name: json['contactName'] ?? json['displayName'] ?? json['name'],
        company: json['companyName'] ?? json['company'],
      );
    }
    return SiteCustomerModel();
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (partyId != null && partyId!.isNotEmpty) map['partyId'] = partyId;
    if (name != null && name!.isNotEmpty) map['name'] = name;
    if (company != null && company!.isNotEmpty) map['company'] = company;
    return map;
  }

  String get displayName {
    if (name != null && name!.trim().isNotEmpty) return name!;
    if (company != null && company!.trim().isNotEmpty) return company!;
    if (partyId != null && partyId!.trim().isNotEmpty) return partyId!;
    return 'N/A';
  }
}

class SiteModel {
  final String id;
  final String name;
  final SiteCustomerModel? customer;
  final String? mobile;
  final String? date;
  final String? eventEndDate;
  final List<String> eventDays;
  final String? testDate;
  final String? testTime;
  final String? programTime;
  final String? programStartTime;
  final String? programEndTime;
  final String? eventLocation;
  final String? notes;
  final String status;
  final String? stage;
  final String? createdAt;
  final String? updatedAt;

  SiteModel({
    required this.id,
    required this.name,
    this.customer,
    this.mobile,
    this.date,
    this.eventEndDate,
    this.eventDays = const [],
    this.testDate,
    this.testTime,
    this.programTime,
    this.programStartTime,
    this.programEndTime,
    this.eventLocation,
    this.notes,
    this.status = 'upcoming',
    this.stage,
    this.createdAt,
    this.updatedAt,
  });

  factory SiteModel.fromJson(Map<String, dynamic> json) {
    List<String> parseDays(dynamic days) {
      if (days is List) {
        return days.map((e) => e.toString()).toList();
      }
      return [];
    }

    final siteMap = (json['site'] is Map)
        ? Map<String, dynamic>.from(json['site'])
        : <String, dynamic>{};

    final partyData = json['party'] ?? json['customer'] ?? siteMap['customer'] ?? siteMap['party'];

    return SiteModel(
      id:
          json['id']?.toString() ??
          json['siteId']?.toString() ??
          siteMap['siteId']?.toString() ??
          siteMap['id']?.toString() ??
          '',
      name:
          json['siteName']?.toString() ??
          json['name']?.toString() ??
          siteMap['siteName']?.toString() ??
          siteMap['name']?.toString() ??
          'Unnamed Site',
      customer: partyData != null
          ? SiteCustomerModel.fromJson(partyData)
          : null,
      mobile: json['mobile']?.toString() ?? siteMap['mobile']?.toString(),
      date:
          json['date']?.toString() ??
          json['eventDate']?.toString() ??
          siteMap['eventDate']?.toString() ??
          siteMap['date']?.toString(),
      eventEndDate:
          json['eventEndDate']?.toString() ??
          siteMap['eventEndDate']?.toString() ??
          siteMap['eventDateEnd']?.toString(),
      eventDays: parseDays(json['eventDays'] ?? siteMap['eventDays']),
      testDate: json['testDate']?.toString(),
      testTime: json['testTime']?.toString(),
      programTime: json['programTime']?.toString(),
      programStartTime: json['programStartTime']?.toString(),
      programEndTime: json['programEndTime']?.toString(),
      eventLocation: json['eventLocation']?.toString() ?? siteMap['eventLocation']?.toString(),
      notes: json['notes']?.toString(),
      status:
          json['status']?.toString() ?? json['stage']?.toString() ?? 'upcoming',
      stage: json['stage']?.toString() ?? json['status']?.toString(),
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'customer': customer?.toJson(),
      'mobile': mobile,
      'date': date,
      'eventEndDate': eventEndDate,
      'eventDays': eventDays,
      'testDate': testDate,
      'testTime': testTime,
      'programTime': programTime,
      'programStartTime': programStartTime,
      'programEndTime': programEndTime,
      'notes': notes,
      'status': status,
      'stage': stage,
    };
  }

  String get formattedStatus {
    final s = status.toLowerCase();
    if (s.isEmpty || s == 'upcoming' || s == 'ready') return 'Upcoming';
    if (s == 'ongoing' || s == 'rented' || s == 'active') return 'Ongoing';
    if (s == 'closed' || s == 'completed') return 'Completed';
    if (s == 'inventory_settled') return 'Inventory Settled';
    return status[0].toUpperCase() + status.substring(1);
  }

  String get displayDates {
    if (eventDays.isNotEmpty) {
      if (eventDays.length == 1) return eventDays.first;
      return '${eventDays.first} - ${eventDays.last} (${eventDays.length} days)';
    }
    if (date != null && date!.isNotEmpty) {
      if (eventEndDate != null &&
          eventEndDate!.isNotEmpty &&
          eventEndDate != date) {
        return '$date to $eventEndDate';
      }
      return date!;
    }
    return 'No date set';
  }

  String get displayTimes {
    if (programStartTime != null &&
        programStartTime!.isNotEmpty &&
        programEndTime != null &&
        programEndTime!.isNotEmpty) {
      return '${_formatTime12Hr(programStartTime!)} - ${_formatTime12Hr(programEndTime!)}';
    }
    if (programStartTime != null && programStartTime!.isNotEmpty) {
      return _formatTime12Hr(programStartTime!);
    }
    if (programTime != null && programTime!.isNotEmpty) {
      return _formatTimeRange(programTime!);
    }
    return 'Time not set';
  }

  String _formatTime12Hr(String timeStr) {
    final clean = timeStr.trim();
    if (clean.isEmpty) return timeStr;
    try {
      final parts = clean.split(':');
      if (parts.length >= 2) {
        int hour = int.parse(parts[0]);
        int minute = int.parse(parts[1]);
        final period = hour >= 12 ? 'PM' : 'AM';
        int hour12 = hour % 12;
        if (hour12 == 0) hour12 = 12;
        final minuteStr = minute.toString().padLeft(2, '0');
        return '$hour12:$minuteStr $period';
      }
    } catch (_) {}
    return timeStr;
  }

  String _formatTimeRange(String timeRangeStr) {
    if (timeRangeStr.contains('-')) {
      final parts = timeRangeStr.split('-');
      if (parts.length == 2) {
        final start = _formatTime12Hr(parts[0]);
        final end = _formatTime12Hr(parts[1]);
        return '$start - $end';
      }
    }
    return _formatTime12Hr(timeRangeStr);
  }

  bool get isTodayOrFuture {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    DateTime? parseDateOnly(String? dateStr) {
      if (dateStr == null || dateStr.trim().isEmpty) return null;
      final dt = DateTime.tryParse(dateStr);
      if (dt == null) return null;
      final local = dt.toLocal();
      return DateTime(local.year, local.month, local.day);
    }

    if (eventDays.isNotEmpty) {
      for (final dayStr in eventDays) {
        final d = parseDateOnly(dayStr);
        if (d != null && !d.isBefore(today)) {
          return true;
        }
      }
    }

    final endD = parseDateOnly(eventEndDate);
    if (endD != null && !endD.isBefore(today)) {
      return true;
    }

    final startD = parseDateOnly(date);
    if (startD != null) {
      return !startD.isBefore(today);
    }

    return true;
  }
}
