import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:rentiko/core/theme/colors.dart';
import '../../data/models/rental_model.dart';
import '../../data/models/site_model.dart';
import '../../data/services/api.dart';
import '../../data/services/urls.dart';
import '../../routes/app_routes.dart';
import 'new_rental_controller.dart';
import 'verification_controller.dart';

class RentalsController extends GetxController {
  final Api _api = Api();

  // ── Scroll Controller for Infinite Pagination ──────────────────────────────
  final ScrollController scrollController = ScrollController();

  // ── Data State ────────────────────────────────────────────────────────────
  final RxList<RentalModel> rentals = <RentalModel>[].obs;
  final RxBool isLoading = true.obs;
  final RxBool isLoadingMore = false.obs;
  final RxBool hasMore = false.obs;
  final Rx<String?> nextCursor = Rx<String?>(null);

  // ── Search & Filter State ─────────────────────────────────────────────────
  final RxString searchQuery = ''.obs;
  final searchInputCtrl = TextEditingController();

  // Filter options: 'all', 'upcoming', 'ongoing', 'return_verified', 'inventory_settled'
  final RxList<String> selectedStageFilters = <String>['all'].obs;
  final Rx<String?> activeOverrideStageFilter = Rx<String?>(null);

  String get selectedStageFilter => selectedStageFilters.join(',');

  // Sort options: 'event_date_desc', 'event_date_asc', 'recently_updated'
  final RxString selectedSort = 'recently_updated'.obs;

  final Rx<DateTime?> dateFrom = Rx<DateTime?>(null);
  final Rx<DateTime?> dateTo = Rx<DateTime?>(null);

  @override
  void onInit() {
    super.onInit();
    _setupScrollListener();
    fetchRentals(isRefresh: true);

    // Debounce search input (400ms)
    debounce(
      searchQuery,
      (_) => fetchRentals(isRefresh: true),
      time: const Duration(milliseconds: 400),
    );
  }

  void clearOverrideStageFilter() {
    if (activeOverrideStageFilter.value != null) {
      activeOverrideStageFilter.value = null;
      fetchRentals(isRefresh: true);
    }
  }

  @override
  void onClose() {
    scrollController.dispose();
    searchInputCtrl.dispose();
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

  Map<String, String> _buildQueryParams({String? cursor}) {
    final queryParams = <String, String>{
      'limit': '10',
      if (cursor != null) 'cursor': cursor,
      if (selectedSort.value.isNotEmpty &&
          [
            'event_date_asc',
            'event_date_desc',
            'recently_updated',
          ].contains(selectedSort.value))
        'sort': selectedSort.value,
    };

    if (activeOverrideStageFilter.value != null &&
        activeOverrideStageFilter.value!.isNotEmpty &&
        activeOverrideStageFilter.value != 'all') {
      queryParams['stage'] = activeOverrideStageFilter.value!;
    } else if (!selectedStageFilters.contains('all') &&
        selectedStageFilters.isNotEmpty) {
      queryParams['stage'] = selectedStageFilters.join(',');
    }

    if (searchQuery.value.trim().isNotEmpty) {
      queryParams['q'] = searchQuery.value.trim();
    }

    if (dateFrom.value != null) {
      queryParams['dateFrom'] = DateFormat(
        'yyyy-MM-dd',
      ).format(dateFrom.value!);
    }

    if (dateTo.value != null) {
      queryParams['dateTo'] = DateFormat('yyyy-MM-dd').format(dateTo.value!);
    }

    return queryParams;
  }

  // ── API Fetch Rentals ─────────────────────────────────────────────────────
  Future<void> fetchRentals({
    bool isRefresh = false,
    bool isSilent = false,
    String? overrideStageFilter,
  }) async {
    if (overrideStageFilter != null) {
      activeOverrideStageFilter.value = overrideStageFilter;
    }

    if (isRefresh && !isSilent) {
      isLoading.value = true;
      nextCursor.value = null;
      hasMore.value = false;
    }

    final queryParams = _buildQueryParams();

    try {
      final response = await _api.call(
        endPoint: rentalsUrl,
        method: Method.get,
        queryParams: queryParams,
        isShowToast: false,
      );

      if (response.success && response.data != null) {
        _parseRentalsResponse(response.data, isLoadMore: false);
      } else if (!isSilent) {
        rentals.clear();
        hasMore.value = false;
        nextCursor.value = null;
      }
    } catch (e) {
      log('Error fetching rentals: $e');
    } finally {
      if (!isSilent) {
        isLoading.value = false;
      }
    }
  }

  // ── Pagination: Load Next Page ─────────────────────────────────────────────
  Future<void> loadNextPage() async {
    if (isLoadingMore.value || !hasMore.value || nextCursor.value == null) {
      return;
    }

    isLoadingMore.value = true;

    final queryParams = _buildQueryParams(cursor: nextCursor.value);

    try {
      final response = await _api.call(
        endPoint: rentalsUrl,
        method: Method.get,
        queryParams: queryParams,
        isShowToast: false,
      );

      if (response.success && response.data != null) {
        _parseRentalsResponse(response.data, isLoadMore: true);
      }
    } catch (e) {
      log('Error loading next page of rentals: $e');
    } finally {
      isLoadingMore.value = false;
    }
  }

  void _parseRentalsResponse(dynamic responseData, {required bool isLoadMore}) {
    List itemsList = [];
    if (responseData is Map) {
      if (responseData['items'] is List) {
        itemsList = responseData['items'];
      }

      // Parse pagination pageInfo
      if (responseData['pageInfo'] is Map) {
        final pageInfo = RentalPageInfo.fromJson(responseData['pageInfo']);
        nextCursor.value = pageInfo.nextCursor;
        hasMore.value = pageInfo.hasMore;
      } else {
        hasMore.value = false;
        nextCursor.value = null;
      }
    } else if (responseData is List) {
      itemsList = responseData;
      hasMore.value = false;
      nextCursor.value = null;
    }

    final fetched = itemsList
        .map((item) => RentalModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();

    if (isLoadMore) {
      rentals.addAll(fetched);
    } else {
      rentals.assignAll(fetched);
    }
  }

  // ── Group Rentals By Month Key (e.g. JUL 2026) ────────────────────────────
  Map<String, List<RentalModel>> get groupedRentals {
    final Map<String, List<RentalModel>> groups = {};
    for (var r in rentals) {
      final key = r.monthGroupKey;
      if (!groups.containsKey(key)) {
        groups[key] = [];
      }
      groups[key]!.add(r);
    }
    return groups;
  }

  // ── Clear Search & Filters ────────────────────────────────────────────────
  void clearSearch() {
    searchInputCtrl.clear();
    searchQuery.value = '';
  }

  void resetFilters() {
    selectedStageFilters.assignAll(['all']);
    selectedSort.value = 'recently_updated';
    dateFrom.value = null;
    dateTo.value = null;
    clearOverrideStageFilter();
    fetchRentals(isRefresh: true);
  }

  void applyFilters() {
    clearOverrideStageFilter();
    fetchRentals(isRefresh: true);
    if (Get.isBottomSheetOpen == true) {
      Get.back();
    }
  }

  // ── Primary Action Handler with 409 Conflict Exception Handling ───────────
  Future<void> handleRentalAction(
    RentalModel rental,
    BuildContext context,
  ) async {
    final stage = rental.stage.toLowerCase();
    final isUpcoming = stage == 'ready' || stage == 'upcoming';
    final isClosed =
        rental.isClosed || stage == 'closed' || stage == 'inventory_settled';
    final hasNoIssues = rental.issues == null || rental.issues!.hasNoIssues;

    final actionsList = rental.availableActions;
    final hasActionsSpec = actionsList.isNotEmpty;

    final showLoadOut = hasActionsSpec
        ? (actionsList.contains('edit_rental_items') ||
              actionsList.contains('start_load_out') ||
              actionsList.contains('site_verification') ||
              actionsList.contains('warehouse_verification'))
        : true;

    // Both Site Verification and Warehouse Verification are available
    // so users can either verify at site or skip directly to warehouse verification
    final canVerify = (!isUpcoming && !(isClosed && hasNoIssues)) ||
        actionsList.contains('site_verification') ||
        actionsList.contains('warehouse_verification');

    final showSiteVerification = canVerify;
    final showWarehouseVerification = canVerify;


    final stageStr = rental.stage.toLowerCase();
    final isSiteVerified = stageStr == 'return_verified' ||
        stageStr == 'warehouse_verified' ||
        stageStr == 'closed' ||
        stageStr == 'inventory_settled';

    final SiteModel site = rental.toSiteModel();

    // Show action bottom sheet
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Header
              Row(
                children: [
                  // Customer avatar
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.primary.withValues(alpha: 0.12),
                          AppColors.primary.withValues(alpha: 0.04),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      rental.customerName.isNotEmpty
                          ? rental.customerName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          rental.customerName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          rental.siteName,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: Color(0xFF94A3B8),
                      ),
                      padding: EdgeInsets.zero,
                      onPressed: () => Get.back(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Gradient divider
              Container(
                height: 1,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFFE2E8F0).withValues(alpha: 0),
                      const Color(0xFFE2E8F0),
                      const Color(0xFFE2E8F0).withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // ── Edit Items ──────────────────────────────────────────────
              if (showLoadOut)
                _actionTile(
                  icon: isSiteVerified
                      ? Icons.visibility_outlined
                      : Icons.edit_note_rounded,
                  title: isUpcoming
                      ? 'Start Load-Out'
                      : (isSiteVerified
                            ? 'View Rental Items'
                            : 'Edit Rental Items'),
                  subtitle: isUpcoming
                      ? 'Begin scanning items for this rental'
                      : (isSiteVerified
                            ? 'View items currently at site (Read Only)'
                            : 'View and modify items currently at site'),
                  color: const Color(0xFF2563EB),
                  onTap: () async {
                    if (Get.isRegistered<NewRentalController>()) {
                      Get.delete<NewRentalController>(force: true);
                    }
                    await Get.toNamed(
                      AppRoutes.newRental,
                      arguments: site,
                      preventDuplicates: false,
                    );
                    fetchRentals(isSilent: true);
                  },
                ),

              // ── Site Verification ──────────────────────────────────────
              if (showSiteVerification)
                _actionTile(
                  icon: Icons.verified_user_outlined,
                  title: 'Site Verification',
                  subtitle: 'Verify items returned from the venue',
                  color: const Color(0xFFFF6B00),
                  onTap: () async {
                    if (Get.isRegistered<VerificationController>()) {
                      Get.delete<VerificationController>(force: true);
                    }
                    await Get.toNamed(
                      AppRoutes.siteVerification,
                      arguments: {
                        'siteId': rental.siteId,
                        'verificationType': 'site',
                      },
                      preventDuplicates: false,
                    );
                    fetchRentals(isSilent: true);
                  },
                ),

              // ── Warehouse Verification ─────────────────────────────────
              if (showWarehouseVerification)
                _actionTile(
                  icon: Icons.warehouse_outlined,
                  title: 'Warehouse Verification',
                  subtitle: 'Confirm items arrived at the godown',
                  color: const Color(0xFF7C3AED),
                  onTap: () async {
                    if (Get.isRegistered<VerificationController>()) {
                      Get.delete<VerificationController>(force: true);
                    }
                    await Get.toNamed(
                      AppRoutes.warehouseVerification,
                      arguments: {
                        'siteId': rental.siteId,
                        'verificationType': 'warehouse',
                      },
                      preventDuplicates: false,
                    );
                    fetchRentals(isSilent: true);
                  },
                ),

              // ── History ─────────────────────────────────────────────────
              _actionTile(
                icon: Icons.history_rounded,
                title: 'History',
                subtitle: 'Every accepted submission for this rental',
                color: const Color(0xFF64748B),
                onTap: () async {
                  await Get.toNamed(
                    AppRoutes.rentalHistory,
                    arguments: {
                      'siteId': rental.siteId,
                      'siteName': rental.siteName,
                      'customerName': rental.customerName,
                    },
                    preventDuplicates: false,
                  );
                },
              ),


            ],
          ),
        ),
      ),
    );
  }

  Widget _actionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          splashColor: color.withValues(alpha: 0.06),
          highlightColor: color.withValues(alpha: 0.03),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFF1F5F9), width: 1),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: color.withValues(alpha: 0.6),
                    size: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Show user-friendly alert dialog on stage conflict error (409)
  void showStageConflictDialog({
    required String title,
    required String message,
    required String code,
  }) {
    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: Color(0xFFFEE2E2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: Color(0xFFDC2626),
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: const TextStyle(fontSize: 14, color: Color(0xFF64748B)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () => Get.back(),
                  child: const Text(
                    'Got It',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
