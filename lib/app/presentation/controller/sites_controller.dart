import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_native_contact_picker/flutter_native_contact_picker.dart';
import 'package:get/get.dart';
import '../../../../core/dialog/app_snackbar.dart';
import '../../data/models/customer_party_model.dart';
import '../../data/models/site_model.dart';
import '../../data/services/api.dart';
import '../../data/services/urls.dart';

class SitesController extends GetxController {
  final Api _api = Api();
  final FlutterNativeContactPicker _contactPicker = FlutterNativeContactPicker();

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
  final searchCtrl = TextEditingController();
  final RxString selectedFilter = 'ongoing'.obs;
  final RxString searchQuery = ''.obs;

  // Date Range Filtering
  final Rx<DateTime?> dateFrom = Rx<DateTime?>(null);
  final Rx<DateTime?> dateTo = Rx<DateTime?>(null);
  final RxString dateFilterMode = 'all'.obs; // 'all', 'today', 'custom'

  int get activeFiltersCount {
    int count = 0;
    if (selectedFilter.value != 'ongoing') count++;
    if (dateFilterMode.value != 'all') count++;
    return count;
  }

  void resetAllFilters() {
    selectedFilter.value = 'ongoing';
    dateFilterMode.value = 'all';
    dateFrom.value = null;
    dateTo.value = null;
    fetchSites(isRefresh: true);
  }

  // Customer Parties
  final ScrollController partyScrollController = ScrollController();
  final RxList<CustomerPartyModel> parties = <CustomerPartyModel>[].obs;
  final RxBool isLoadingParties = false.obs;
  final RxBool isLoadingMoreParties = false.obs;
  final RxBool hasMoreParties = false.obs;
  final Rx<String?> nextPartyCursor = Rx<String?>(null);
  final RxString partySearchQuery = ''.obs;

  List<SiteModel> get filteredSites => sites;


  List<CustomerPartyModel> get filteredParties => parties;

  // ── Quick Create Form ──────────────────────────────────────────────────────
  final createFormKey = GlobalKey<FormState>();
  final createSiteNameCtrl = TextEditingController();
  final createMobileCtrl = TextEditingController();
  final createNotesCtrl = TextEditingController();
  final RxBool isExistingCustomer = true.obs;
  final Rx<CustomerPartyModel?> selectedParty = Rx<CustomerPartyModel?>(null);

  // New Customer Form Fields
  final newCustomerNameCtrl = TextEditingController();
  final newCustomerCompanyCtrl = TextEditingController();
  final newCustomerMobileCtrl = TextEditingController();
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
    _setupPartyScrollListener();
    fetchSites(isRefresh: true);
    fetchParties(isRefresh: true);

    // Auto fetch API when search query or filter changes
    debounce(
      searchQuery,
      (_) => fetchSites(isRefresh: true),
      time: const Duration(milliseconds: 400),
    );
    ever(selectedFilter, (_) => fetchSites(isRefresh: true));

    // Debounce for customer parties search API (GET /api/tenant/parties?search=...)
    debounce(
      partySearchQuery,
      (_) => fetchParties(isRefresh: true),
      time: const Duration(milliseconds: 350),
    );
  }

  @override
  void onClose() {
    scrollController.dispose();
    partyScrollController.dispose();
    createSiteNameCtrl.dispose();
    createMobileCtrl.dispose();
    createNotesCtrl.dispose();
    newCustomerNameCtrl.dispose();
    newCustomerCompanyCtrl.dispose();
    newCustomerMobileCtrl.dispose();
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

  void _setupPartyScrollListener() {
    partyScrollController.addListener(() {
      if (partyScrollController.position.pixels >=
          partyScrollController.position.maxScrollExtent - 150) {
        if (hasMoreParties.value &&
            !isLoadingMoreParties.value &&
            !isLoadingParties.value) {
          loadNextPartiesPage();
        }
      }
    });
  }

  // ── API Fetch Parties / Customers ──────────────────────────────────────────
  Future<void> fetchParties({bool isRefresh = false}) async {
    if (isRefresh) {
      isLoadingParties.value = true;
      nextPartyCursor.value = null;
      hasMoreParties.value = false;
    }

    final queryParams = <String, String>{
      'limit': '10',
      'sort': 'displayName',
    };

    if (partySearchQuery.value.trim().isNotEmpty) {
      queryParams['search'] = partySearchQuery.value.trim();
    }

    try {
      final response = await _api.call(
        endPoint: partiesUrl,
        method: Method.get,
        queryParams: queryParams,
        isShowToast: false,
      );

      if (response.success && response.data != null) {
        _parsePartiesResponse(response.data, isLoadMore: false);
      } else {
        if (!isRefresh) parties.clear();
        hasMoreParties.value = false;
        nextPartyCursor.value = null;
      }
    } catch (e) {
      log('Error fetching parties: $e');
    } finally {
      isLoadingParties.value = false;
    }
  }

  // ── Load Next Parties Page (Pagination) ────────────────────────────────────
  Future<void> loadNextPartiesPage() async {
    if (isLoadingMoreParties.value ||
        !hasMoreParties.value ||
        nextPartyCursor.value == null) {
      return;
    }

    isLoadingMoreParties.value = true;

    final queryParams = <String, String>{
      'limit': '10',
      'sort': 'displayName',
      'cursor': nextPartyCursor.value!,
    };

    if (partySearchQuery.value.trim().isNotEmpty) {
      queryParams['search'] = partySearchQuery.value.trim();
    }

    try {
      final response = await _api.call(
        endPoint: partiesUrl,
        method: Method.get,
        queryParams: queryParams,
        isShowToast: false,
      );

      if (response.success && response.data != null) {
        _parsePartiesResponse(response.data, isLoadMore: true);
      }
    } catch (e) {
      log('Error loading next parties page: $e');
    } finally {
      isLoadingMoreParties.value = false;
    }
  }

  void _parsePartiesResponse(dynamic responseData, {required bool isLoadMore}) {
    List itemsList = [];
    if (responseData is List) {
      itemsList = responseData;
      hasMoreParties.value = false;
      nextPartyCursor.value = null;
    } else if (responseData is Map) {
      if (responseData['items'] is List) {
        itemsList = responseData['items'];
      } else if (responseData['data'] is List) {
        itemsList = responseData['data'];
      }

      if (responseData['pageInfo'] is Map) {
        final pageInfo = responseData['pageInfo'];
        nextPartyCursor.value = pageInfo['nextCursor']?.toString();
        hasMoreParties.value = pageInfo['hasMore'] == true;
      } else {
        hasMoreParties.value = false;
        nextPartyCursor.value = null;
      }
    }

    final fetched =
        itemsList.map((item) => CustomerPartyModel.fromJson(item)).toList();

    if (isLoadMore) {
      parties.addAll(fetched);
    } else {
      parties.assignAll(fetched);
    }
  }

  // ── API Fetch Sites ────────────────────────────────────────────────────────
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

    if (dateFrom.value != null) {
      queryParams['dateFrom'] = _formatDate(dateFrom.value!);
    }

    if (dateTo.value != null) {
      queryParams['dateTo'] = _formatDate(dateTo.value!);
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

    if (dateFrom.value != null) {
      queryParams['dateFrom'] = _formatDate(dateFrom.value!);
    }

    if (dateTo.value != null) {
      queryParams['dateTo'] = _formatDate(dateTo.value!);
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

  // ── Select Party ───────────────────────────────────────────────────────────
  void selectParty(CustomerPartyModel party) {
    selectedParty.value = party;
    if (party.mobile != null && party.mobile!.trim().isNotEmpty) {
      createMobileCtrl.text = party.mobile!.trim();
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

    final formattedDate = _formatDate(selectedDate.value!);

    Map<String, dynamic> customerObj;
    if (isExistingCustomer.value) {
      if (selectedParty.value == null) {
        showToast('Please select a customer', isError: true);
        return;
      }
      customerObj = {"partyId": selectedParty.value!.id};
    } else {
      if (newCustomerNameCtrl.text.trim().isEmpty) {
        showToast('Please enter customer name', isError: true);
        return;
      }
      customerObj = {
        "name": newCustomerNameCtrl.text.trim(),
        "company": newCustomerCompanyCtrl.text.trim(),
        "mobile": newCustomerMobileCtrl.text.trim(),
      };
    }

    isSubmitting.value = true;

    final String mobileValue = createMobileCtrl.text.trim().isNotEmpty
        ? createMobileCtrl.text.trim()
        : (isExistingCustomer.value
            ? (selectedParty.value?.mobile ?? '')
            : newCustomerMobileCtrl.text.trim());

    final body = <String, dynamic>{
      "customer": customerObj,
      "siteName": createSiteNameCtrl.text.trim(),
      "date": formattedDate,
      "mobile": mobileValue,
    };

    if (createNotesCtrl.text.trim().isNotEmpty) {
      body["notes"] = createNotesCtrl.text.trim();
    }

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
    newCustomerNameCtrl.clear();
    newCustomerCompanyCtrl.clear();
    newCustomerMobileCtrl.clear();
    selectedParty.value = null;
    selectedDate.value = null;
    isExistingCustomer.value = true;
    partySearchQuery.value = '';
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

    final body = <String, dynamic>{
      "siteName": editSiteNameCtrl.text.trim(),
      "date": dateStr,
      "eventDays": eventDaysStrs,
      "mobile": editMobileCtrl.text.trim(),
    };

    if (editNotesCtrl.text.trim().isNotEmpty) {
      body["notes"] = editNotesCtrl.text.trim();
    }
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

  // ── Contact Picker ─────────────────────────────────────────────────────────
  Future<void> pickContactPhone(TextEditingController targetCtrl) async {
    try {
      final contact = await _contactPicker.selectContact();
      if (contact != null &&
          contact.phoneNumbers != null &&
          contact.phoneNumbers!.isNotEmpty) {
        String rawPhone = contact.phoneNumbers!.first;
        // Clean formatting spaces, dashes, parentheses
        String cleanPhone = rawPhone.replaceAll(RegExp(r'[^\d+]'), '');
        targetCtrl.text = cleanPhone;
        showToast('Selected contact: ${contact.fullName ?? cleanPhone}');
      }
    } catch (e) {
      log('Error picking contact: $e');
    }
  }

  // ── Date Filtering Handlers ────────────────────────────────────────────────
  void setDateFilterAll() {
    dateFilterMode.value = 'all';
    dateFrom.value = null;
    dateTo.value = null;
    fetchSites(isRefresh: true);
  }

  void setDateFilterToday() {
    final now = DateTime.now();
    dateFilterMode.value = 'today';
    dateFrom.value = DateTime(now.year, now.month, now.day);
    dateTo.value = DateTime(now.year, now.month, now.day);
    fetchSites(isRefresh: true);
  }

  Future<void> pickCustomDateRange(BuildContext context) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
      initialDateRange: dateFrom.value != null && dateTo.value != null
          ? DateTimeRange(start: dateFrom.value!, end: dateTo.value!)
          : null,
    );
    if (picked != null) {
      dateFilterMode.value = 'custom';
      dateFrom.value = picked.start;
      dateTo.value = picked.end;
      fetchSites(isRefresh: true);
    }
  }
}
