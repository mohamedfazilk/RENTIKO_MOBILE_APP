import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/dialog/app_snackbar.dart';
import '../../data/models/site_model.dart';
import '../../data/services/api.dart';
import '../../data/services/urls.dart';

class SitesController extends GetxController {
  final Api _api = Api();

  // ── Scroll & Pagination ───────────────────────────────────────────────────
  final ScrollController scrollController = ScrollController();

  // ── Observables ────────────────────────────────────────────────────────────
  final RxList<SiteModel> sites = <SiteModel>[].obs;
  final RxBool isLoading = true.obs;
  final RxBool isLoadingMore = false.obs;
  final RxBool hasMore = false.obs;
  final Rx<String?> nextCursor = Rx<String?>(null);
  final RxBool isSubmitting = false.obs;

  // Search & Filter
  final RxString selectedFilter = 'all'.obs;
  final RxString searchQuery = ''.obs;

  List<SiteModel> get filteredSites => sites;

  // ── Quick Create Form ──────────────────────────────────────────────────────
  final createFormKey = GlobalKey<FormState>();
  final createSiteNameCtrl = TextEditingController();
  final createMobileCtrl = TextEditingController();
  final createNotesCtrl = TextEditingController();
  final Rx<String?> selectedPartyId = Rx<String?>(null);
  final Rx<String?> selectedPartyName = Rx<String?>(null);
  final Rx<DateTime?> selectedDate = Rx<DateTime?>(null);

  // ── Edit Basic Info Form ───────────────────────────────────────────────────
  final editFormKey = GlobalKey<FormState>();
  final RxString editingSiteId = ''.obs;
  final editSiteNameCtrl = TextEditingController();
  final editMobileCtrl = TextEditingController();
  final editNotesCtrl = TextEditingController();
  final Rx<DateTime?> editDate = Rx<DateTime?>(null);
  final RxList<DateTime> editEventDays = <DateTime>[].obs;
  final Rx<TimeOfDay?> editStartTime = Rx<TimeOfDay?>(null);
  final Rx<TimeOfDay?> editEndTime = Rx<TimeOfDay?>(null);

  @override
  void onInit() {
    super.onInit();
    _setupScrollListener();
    fetchSites(isRefresh: true);

    // Auto fetch API when search query or filter changes
    debounce(
      searchQuery,
      (_) => fetchSites(isRefresh: true),
      time: const Duration(milliseconds: 400),
    );
    ever(selectedFilter, (_) => fetchSites(isRefresh: true));
  }

  @override
  void onClose() {
    scrollController.dispose();
    createSiteNameCtrl.dispose();
    createMobileCtrl.dispose();
    createNotesCtrl.dispose();
    editSiteNameCtrl.dispose();
    editMobileCtrl.dispose();
    editNotesCtrl.dispose();
    super.onClose();
  }

  void _setupScrollListener() {
    scrollController.addListener(() {
      if (scrollController.position.pixels >=
          scrollController.position.maxScrollExtent - 200) {
        if (hasMore.value && !isLoadingMore.value && !isLoading.value) {
          loadNextPage();
        }
      }
    });
  }

  // ── API Fetch Sites (with Server Filter, Search, Pagination) ────────────────
  Future<void> fetchSites({bool isRefresh = false}) async {
    if (isRefresh) {
      isLoading.value = true;
      nextCursor.value = null;
      hasMore.value = false;
    }

    final queryParams = <String, String>{'limit': '10'};

    if (searchQuery.value.trim().isNotEmpty) {
      queryParams['q'] = searchQuery.value.trim();
    }

    if (selectedFilter.value != 'all') {
      queryParams['status'] = selectedFilter.value;
    }

    try {
      final response = await _api.call(
        endPoint: sitesUrl,
        method: Method.get,
        queryParams: queryParams,
        isShowToast: false,
      );

      if (response.success && response.data != null) {
        _parseSitesResponse(response.data, isLoadMore: false);
      } else {
        sites.clear();
        hasMore.value = false;
        nextCursor.value = null;
      }
    } catch (e) {
      log('Error fetching sites: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // ── Load Next Page (Pagination) ────────────────────────────────────────────
  Future<void> loadNextPage() async {
    if (isLoadingMore.value || !hasMore.value || nextCursor.value == null) {
      return;
    }

    isLoadingMore.value = true;

    final queryParams = <String, String>{
      'limit': '10',
      'cursor': nextCursor.value!,
    };

    if (searchQuery.value.trim().isNotEmpty) {
      queryParams['q'] = searchQuery.value.trim();
    }

    if (selectedFilter.value != 'all') {
      queryParams['status'] = selectedFilter.value;
    }

    try {
      final response = await _api.call(
        endPoint: sitesUrl,
        method: Method.get,
        queryParams: queryParams,
        isShowToast: false,
      );

      if (response.success && response.data != null) {
        _parseSitesResponse(response.data, isLoadMore: true);
      }
    } catch (e) {
      log('Error loading next page: $e');
    } finally {
      isLoadingMore.value = false;
    }
  }

  void _parseSitesResponse(dynamic responseData, {required bool isLoadMore}) {
    List itemsList = [];
    if (responseData is List) {
      itemsList = responseData;
    } else if (responseData is Map) {
      if (responseData['items'] is List) {
        itemsList = responseData['items'];
      } else if (responseData['sites'] is List) {
        itemsList = responseData['sites'];
      } else if (responseData['data'] is List) {
        itemsList = responseData['data'];
      }

      // Parse pagination pageInfo
      if (responseData['pageInfo'] is Map) {
        final pageInfo = responseData['pageInfo'];
        nextCursor.value = pageInfo['nextCursor']?.toString();
        hasMore.value = pageInfo['hasMore'] == true;
      } else {
        hasMore.value = false;
        nextCursor.value = null;
      }
    }

    final fetched = itemsList.map((item) => SiteModel.fromJson(item)).toList();

    if (isLoadMore) {
      sites.addAll(fetched);
    } else {
      sites.assignAll(fetched);
    }
  }

  // ── Quick Create Site ──────────────────────────────────────────────────────
  Future<void> createQuickSite() async {
    if (createSiteNameCtrl.text.trim().isEmpty) {
      showToast('Please enter site name', isError: true);
      return;
    }

    if (selectedDate.value == null) {
      showToast('Please pick a date for the site', isError: true);
      return;
    }

    isSubmitting.value = true;

    final formattedDate = _formatDate(selectedDate.value!);
    final partyId =
        selectedPartyId.value ?? '11111111-1111-4111-8111-111111111111';

    final body = {
      "customer": {"partyId": partyId},
      "siteName": createSiteNameCtrl.text.trim(),
      "date": formattedDate,
      "mobile": createMobileCtrl.text.trim(),
      "notes": createNotesCtrl.text.trim(),
    };

    try {
      final response = await _api.call(
        endPoint: quickSiteUrl,
        method: Method.post,
        body: body,
        isShowToast: true,
      );

      if (response.success) {
        showToast('Site created successfully!');
        resetCreateForm();
        if (Get.isBottomSheetOpen == true || Get.isDialogOpen == true) {
          Get.back();
        }
        await fetchSites(isRefresh: true);
      }
    } catch (e) {
      log('Error creating quick site: $e');
      showToast('Failed to create site: $e', isError: true);
    } finally {
      isSubmitting.value = false;
    }
  }

  void resetCreateForm() {
    createSiteNameCtrl.clear();
    createMobileCtrl.clear();
    createNotesCtrl.clear();
    selectedPartyId.value = null;
    selectedPartyName.value = null;
    selectedDate.value = null;
  }

  // ── Edit Site Basic Info ───────────────────────────────────────────────────
  void initEditForm(SiteModel site) {
    editingSiteId.value = site.id;
    editSiteNameCtrl.text = site.name;
    editMobileCtrl.text = site.mobile ?? '';
    editNotesCtrl.text = site.notes ?? '';

    if (site.date != null && site.date!.isNotEmpty) {
      try {
        editDate.value = DateTime.parse(site.date!);
      } catch (_) {
        editDate.value = null;
      }
    } else {
      editDate.value = null;
    }

    editEventDays.clear();
    for (var dayStr in site.eventDays) {
      try {
        editEventDays.add(DateTime.parse(dayStr));
      } catch (_) {}
    }
    if (editEventDays.isEmpty && editDate.value != null) {
      editEventDays.add(editDate.value!);
    }

    // Time parsing if present
    if (site.programStartTime != null && site.programStartTime!.isNotEmpty) {
      editStartTime.value = _parseTimeOfDay(site.programStartTime!);
    } else {
      editStartTime.value = null;
    }

    if (site.programEndTime != null && site.programEndTime!.isNotEmpty) {
      editEndTime.value = _parseTimeOfDay(site.programEndTime!);
    } else {
      editEndTime.value = null;
    }
  }

  Future<void> updateSiteBasicInfo() async {
    if (editingSiteId.value.isEmpty) {
      showToast('Invalid site selected', isError: true);
      return;
    }

    isSubmitting.value = true;

    final dateStr = editDate.value != null
        ? _formatDate(editDate.value!)
        : _formatDate(DateTime.now());
    final List<String> eventDaysStrs = editEventDays.isNotEmpty
        ? editEventDays.map((d) => _formatDate(d)).toList()
        : [dateStr];

    final body = <String, dynamic>{"date": dateStr, "eventDays": eventDaysStrs};

    if (editStartTime.value != null) {
      body["programStartTime"] = _formatTimeOfDay(editStartTime.value!);
    }
    if (editEndTime.value != null) {
      body["programEndTime"] = _formatTimeOfDay(editEndTime.value!);
    }

    try {
      final response = await _api.call(
        endPoint: siteBasicInfoUrl(editingSiteId.value),
        method: Method.patch,
        body: body,
        isShowToast: true,
      );

      if (response.success) {
        showToast('Site basic info updated successfully!');
        if (Get.isBottomSheetOpen == true || Get.isDialogOpen == true) {
          Get.back();
        }
        await fetchSites(isRefresh: true);
      }
    } catch (e) {
      log('Error updating site info: $e');
      showToast('Failed to update site info: $e', isError: true);
    } finally {
      isSubmitting.value = false;
    }
  }

  // ── Utility Formatters ─────────────────────────────────────────────────────
  String _formatDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _formatTimeOfDay(TimeOfDay tod) {
    final h = tod.hour.toString().padLeft(2, '0');
    final m = tod.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  TimeOfDay? _parseTimeOfDay(String timeStr) {
    try {
      final parts = timeStr.split(':');
      if (parts.length >= 2) {
        return TimeOfDay(
          hour: int.parse(parts[0]),
          minute: int.parse(parts[1]),
        );
      }
    } catch (_) {}
    return null;
  }
}
