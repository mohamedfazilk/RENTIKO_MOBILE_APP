import 'package:flutter/material.dart';

import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../../core/dialog/app_snackbar.dart';
import '../../data/models/work_entry_model.dart';
import '../../data/services/api.dart';
import '../../data/services/urls.dart';

class WorkEntriesController extends GetxController {
  final Api _api = Api();

  // Site context
  late String siteId;
  String siteName = 'Site Work Entries';

  // Scroll & Pagination
  final ScrollController scrollController = ScrollController();

  // Observables
  final RxList<WorkEntryModel> workEntries = <WorkEntryModel>[].obs;
  final RxBool isLoading = true.obs;
  final RxBool isLoadingMore = false.obs;
  final RxBool hasMore = false.obs;
  final Rx<String?> nextCursor = Rx<String?>(null);
  final RxBool isSubmitting = false.obs;

  // Filter & Search state
  final RxBool includeRemoved = false.obs;
  final RxString selectedFilter =
      'all'.obs; // 'all', 'pending', 'approved', 'removed'
  final RxString searchQuery = ''.obs;

  // Submit / Edit state
  final Rx<DateTime?> selectedStartTime = Rx<DateTime?>(null);
  final Rx<DateTime?> selectedEndTime = Rx<DateTime?>(null);
  final TextEditingController searchCtrl = TextEditingController();
  final TextEditingController removalReasonCtrl = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map) {
      siteId = args['siteId']?.toString() ?? '';
      siteName = args['siteName']?.toString() ?? 'Site Work Entries';
    } else if (args is String) {
      siteId = args;
    } else {
      siteId = '';
    }

    _setupScrollListener();
    fetchWorkEntries(isRefresh: true);
  }

  void _setupScrollListener() {
    scrollController.addListener(() {
      if (scrollController.position.pixels >=
              scrollController.position.maxScrollExtent - 200 &&
          !isLoadingMore.value &&
          hasMore.value) {
        fetchWorkEntries(isRefresh: false);
      }
    });
  }

  // ── Fetch Work Entries ─────────────────────────────────────────────────────
  Future<void> fetchWorkEntries({bool isRefresh = false}) async {
    if (siteId.isEmpty) return;

    if (isRefresh) {
      isLoading.value = true;
      nextCursor.value = null;
      hasMore.value = false;
    } else {
      if (isLoadingMore.value || !hasMore.value) return;
      isLoadingMore.value = true;
    }

    final queryParams = <String, String>{
      'limit': '50',
      if (includeRemoved.value) 'includeRemoved': 'true',
      if (nextCursor.value != null && nextCursor.value!.isNotEmpty)
        'cursor': nextCursor.value!,
    };

    final response = await _api.call(
      endPoint: siteWorkEntriesUrl(siteId),
      method: Method.get,
      queryParams: queryParams,
      isShowToast: false,
    );

    isLoading.value = false;
    isLoadingMore.value = false;

    if (response.success && response.data != null) {
      final parsedResp = WorkEntryPageResponse.fromJson(
        response.data as Map<String, dynamic>,
      );

      if (isRefresh) {
        workEntries.assignAll(parsedResp.items);
      } else {
        workEntries.addAll(parsedResp.items);
      }

      nextCursor.value = parsedResp.nextCursor;
      hasMore.value = parsedResp.hasMore;
    } else {
      if (isRefresh) {
        workEntries.clear();
      }
      showToast(response.message, isError: true);
    }
  }

  String _formatIso8601(DateTime dateTime) {
    final utc = dateTime.toUtc();
    final iso = utc.toIso8601String();
    if (iso.contains('.')) {
      return '${iso.split('.').first}Z';
    }
    return iso;
  }

  // ── Submit Work Entry ──────────────────────────────────────────────────────
  Future<bool> submitWorkEntry({
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    if (!endTime.isAfter(startTime)) {
      showToast('End time must be later than start time.', isError: true);
      return false;
    }

    if (endTime.isAfter(DateTime.now())) {
      showToast('Work must end before you record it.', isError: true);
      return false;
    }

    isSubmitting.value = true;
    final body = {
      'startTime': _formatIso8601(startTime),
      'endTime': _formatIso8601(endTime),
    };

    final response = await _api.call(
      endPoint: siteWorkEntriesUrl(siteId),
      method: Method.post,
      body: body,
      isShowToast: true,
    );

    isSubmitting.value = false;

    if (response.success && response.data != null) {
      showToast('Work entry submitted successfully!', isError: false);
      fetchWorkEntries(isRefresh: true);
      return true;
    }
    return false;
  }

  // ── Revise Pending Work Entry ─────────────────────────────────────────────
  Future<bool> reviseWorkEntry({
    required String workEntryId,
    required num expectedVersion,
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    if (!endTime.isAfter(startTime)) {
      showToast('End time must be later than start time.', isError: true);
      return false;
    }

    if (endTime.isAfter(DateTime.now())) {
      showToast('Work must end before you record it.', isError: true);
      return false;
    }

    isSubmitting.value = true;
    final body = {
      'expectedVersion': expectedVersion,
      'startTime': _formatIso8601(startTime),
      'endTime': _formatIso8601(endTime),
    };

    final response = await _api.call(
      endPoint: siteWorkEntryRevisionsUrl(siteId, workEntryId),
      method: Method.post,
      body: body,
      isShowToast: true,
    );

    isSubmitting.value = false;

    if (response.success) {
      showToast('Work entry revised successfully!', isError: false);
      fetchWorkEntries(isRefresh: true);
      return true;
    }
    return false;
  }

  // ── Remove Pending Work Entry ─────────────────────────────────────────────
  Future<bool> removeWorkEntry({
    required String workEntryId,
    required num expectedVersion,
    required String reason,
  }) async {
    if (reason.trim().isEmpty) {
      showToast('Please provide a reason for removal', isError: true);
      return false;
    }

    isSubmitting.value = true;
    final body = {'expectedVersion': expectedVersion, 'reason': reason.trim()};

    final response = await _api.call(
      endPoint: siteWorkEntryRemovalUrl(siteId, workEntryId),
      method: Method.post,
      body: body,
      isShowToast: true,
    );

    isSubmitting.value = false;

    if (response.success) {
      showToast('Work entry removed successfully', isError: false);
      fetchWorkEntries(isRefresh: true);
      return true;
    }
    return false;
  }

  // ── Get Work Entry History ─────────────────────────────────────────────────
  Future<List<WorkEntryHistoryModel>> fetchWorkEntryHistory(
    String workEntryId,
  ) async {
    final response = await _api.call(
      endPoint: siteWorkEntryHistoryUrl(siteId, workEntryId),
      method: Method.get,
      isShowToast: false,
    );

    if (response.success && response.data != null) {
      final items =
          (response.data['items'] as List?)
              ?.map(
                (e) =>
                    WorkEntryHistoryModel.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [];
      return items;
    }
    return [];
  }

  // ── Filtered Work Entries ──────────────────────────────────────────────────
  List<WorkEntryModel> get filteredEntries {
    return workEntries.where((entry) {
      // Condition Filter
      if (selectedFilter.value == 'pending' && !entry.isPending) {
        return false;
      }
      if (selectedFilter.value == 'approved' && !entry.isApproved) {
        return false;
      }
      if (selectedFilter.value == 'removed' && !entry.isRemoved) {
        return false;
      }

      // Search Query
      if (searchQuery.value.trim().isNotEmpty) {
        final query = searchQuery.value.trim().toLowerCase();
        final idMatch = entry.id.toLowerCase().contains(query);
        final dateMatch = entry.formattedDate.toLowerCase().contains(query);
        final kindMatch = entry.kind.toLowerCase().contains(query);
        final condMatch = entry.condition.toLowerCase().contains(query);
        final timeMatch = entry.timeRange.toLowerCase().contains(query);
        final durationMatch = entry.displayDuration.toLowerCase().contains(
          query,
        );
        final reasonMatch = (entry.removalReason ?? '').toLowerCase().contains(
          query,
        );
        return idMatch ||
            dateMatch ||
            kindMatch ||
            condMatch ||
            timeMatch ||
            durationMatch ||
            reasonMatch;
      }

      return true;
    }).toList();
  }

  void clearSearch() {
    searchCtrl.clear();
    searchQuery.value = '';
  }

  // ── Summary Stats ──────────────────────────────────────────────────────────
  num get totalDurationMinutes {
    num total = 0;
    for (var entry in workEntries) {
      if (!entry.isRemoved && entry.durationMinutes != null) {
        total += entry.durationMinutes!;
      }
    }
    return total;
  }

  String get formattedTotalDuration {
    final total = totalDurationMinutes.toInt();
    final hours = total ~/ 60;
    final mins = total % 60;
    if (hours > 0 && mins > 0) return '${hours}h ${mins}m';
    if (hours > 0) return '${hours}h';
    return '${mins}m';
  }

  num get totalEstimatedAmountPaise {
    num total = 0;
    for (var entry in workEntries) {
      if (!entry.isRemoved) {
        total += entry.effectiveAmountPaise;
      }
    }
    return total;
  }

  String get formattedTotalAmount {
    final rupees = totalEstimatedAmountPaise / 100;
    final formatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    );
    return formatter.format(rupees);
  }

  int get pendingCount => workEntries.where((e) => e.isPending).length;
  int get approvedCount => workEntries.where((e) => e.isApproved).length;
  int get removedCount => workEntries.where((e) => e.isRemoved).length;

  @override
  void onClose() {
    scrollController.dispose();
    searchCtrl.dispose();
    removalReasonCtrl.dispose();
    super.onClose();
  }
}
