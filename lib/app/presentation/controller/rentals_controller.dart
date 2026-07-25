import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../../core/dialog/app_snackbar.dart';
import '../../data/models/rental_model.dart';
import '../../data/models/site_model.dart';
import '../../data/services/api.dart';
import '../../data/services/urls.dart';
import '../../routes/app_routes.dart';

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

  // Filter options: 'all', 'ready', 'rented', 'return_verified', 'closed'
  final RxString selectedStageFilter = 'all'.obs;

  // Sort options: '-date', 'date', '-closedAt', 'closedAt'
  final RxString selectedSort = ''.obs;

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

    // Watch filter changes
    ever(selectedStageFilter, (_) => fetchRentals(isRefresh: true));
    ever(selectedSort, (_) => fetchRentals(isRefresh: true));
    ever(dateFrom, (_) => fetchRentals(isRefresh: true));
    ever(dateTo, (_) => fetchRentals(isRefresh: true));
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

  // ── API Fetch Rentals ─────────────────────────────────────────────────────
  Future<void> fetchRentals({bool isRefresh = false}) async {
    if (isRefresh) {
      isLoading.value = true;
      nextCursor.value = null;
      hasMore.value = false;
    }

    final queryParams = <String, String>{
      'limit': '10',
      if (selectedSort.value.isNotEmpty) 'sort': selectedSort.value,
    };

    if (selectedStageFilter.value != 'all') {
      queryParams['stage'] = selectedStageFilter.value;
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

    try {
      final response = await _api.call(
        endPoint: rentalsUrl,
        method: Method.get,
        queryParams: queryParams,
        isShowToast: false,
      );

      if (response.success && response.data != null) {
        _parseRentalsResponse(response.data, isLoadMore: false);
      } else {
        rentals.clear();
        hasMore.value = false;
        nextCursor.value = null;
      }
    } catch (e) {
      log('Error fetching rentals: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // ── Pagination: Load Next Page ─────────────────────────────────────────────
  Future<void> loadNextPage() async {
    if (isLoadingMore.value || !hasMore.value || nextCursor.value == null) {
      return;
    }

    isLoadingMore.value = true;

    final queryParams = <String, String>{
      'limit': '10',
      'cursor': nextCursor.value!,
      if (selectedSort.value.isNotEmpty) 'sort': selectedSort.value,
    };

    if (selectedStageFilter.value != 'all') {
      queryParams['stage'] = selectedStageFilter.value;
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
    selectedStageFilter.value = 'all';
    selectedSort.value = '';
    dateFrom.value = null;
    dateTo.value = null;
    fetchRentals(isRefresh: true);
  }

  // ── Primary Action Handler with 409 Conflict Exception Handling ───────────
  Future<void> handleRentalAction(
    RentalModel rental,
    BuildContext context,
  ) async {
    final stage = rental.stage.toLowerCase();

    if (stage == 'closed') {
      showToast('This rental is completed and closed.');
      return;
    }

    final SiteModel site = rental.toSiteModel();

    // Show action bottom sheet
    Get.bottomSheet(
      Container(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 32),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rental.customerName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        rental.siteName,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Get.back(),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // ── Edit Items ──────────────────────────────────────────────
            if (stage == 'ready' || stage == 'rented')
              _actionTile(
                icon: Icons.edit_note_rounded,
                title: stage == 'ready' ? 'Start Load-Out' : 'Edit Rental Items',
                subtitle: stage == 'ready'
                    ? 'Begin scanning items for this rental'
                    : 'View and modify items currently at site',
                color: const Color(0xFF2563EB),
                onTap: () {
                  Get.back();
                  Get.toNamed(AppRoutes.newRental, arguments: site);
                },
              ),

            // ── Site Verification ──────────────────────────────────────
            if (stage == 'rented' ||
                rental.nextAction?.contains('return_verification') == true)
              _actionTile(
                icon: Icons.verified_user_outlined,
                title: 'Site Verification',
                subtitle: 'Verify items returned from the venue',
                color: const Color(0xFFFF6B00),
                onTap: () {
                  Get.back();
                  Get.toNamed(
                    AppRoutes.siteVerification,
                    arguments: {
                      'siteId': rental.siteId,
                      'verificationType': 'site',
                    },
                  );
                },
              ),

            // ── Warehouse Verification ─────────────────────────────────
            if (stage == 'return_verified' ||
                stage == 'rented' ||
                rental.nextAction?.contains('warehouse') == true)
              _actionTile(
                icon: Icons.warehouse_outlined,
                title: 'Warehouse Verification',
                subtitle: 'Confirm items arrived at the godown',
                color: const Color(0xFF6B21A8),
                onTap: () {
                  Get.back();
                  Get.toNamed(
                    AppRoutes.warehouseVerification,
                    arguments: {
                      'siteId': rental.siteId,
                      'verificationType': 'warehouse',
                    },
                  );
                },
              ),
          ],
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
      padding: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            fontSize: 12,
            color: Color(0xFF64748B),
          ),
        ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: Color(0xFF94A3B8),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
