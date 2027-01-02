import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../data/models/expense_model.dart';
import '../../data/models/staff_cash_model.dart';
import '../../data/models/customer_party_model.dart';
import '../../data/models/site_model.dart';
import '../../data/services/api.dart';
import '../../data/services/urls.dart';
import '../../../core/dialog/app_snackbar.dart';

class ExpensesController extends GetxController {
  final Api _api = Api();

  // ── Month state ──────────────────────────────────────────
  final Rx<DateTime> selectedMonth = Rx<DateTime>(DateTime.now());

  // ── Filter states ────────────────────────────────────────
  final RxString selectedKind = 'all'.obs;
  final RxString selectedCategoryId = 'all'.obs;
  final RxBool unpaidOnly = false.obs;
  final RxString searchQuery = ''.obs;
  final Rxn<DateTime> selectedDate = Rxn<DateTime>();
  final TextEditingController searchController = TextEditingController();

  // ── Expenses & Pagination ────────────────────────────────
  final RxList<ExpenseModel> allExpenses = <ExpenseModel>[].obs;
  final RxInt totalExpensesPaise = 0.obs;
  final RxBool isLoading = false.obs;
  final RxBool isLoadingMore = false.obs;
  final RxBool hasMore = false.obs;
  final RxnString nextCursor = RxnString();
  final RxBool isCreating = false.obs;
  final RxBool isUploadingBill = false.obs;

  // ── Staff Cash Summary & Ledger ──────────────────────────
  final Rx<StaffCashSummaryModel?> staffCashSummary =
      Rx<StaffCashSummaryModel?>(null);
  final RxBool isLoadingStaffCash = false.obs;
  final RxList<StaffCashLedgerEntryModel> cashLedgerEntries =
      <StaffCashLedgerEntryModel>[].obs;
  final RxBool isLoadingCashLedger = false.obs;
  final RxBool isLoadingMoreCashLedger = false.obs;
  final RxBool hasMoreCashLedger = false.obs;
  final RxnString nextCashLedgerCursor = RxnString();

  // ── Lookups ──────────────────────────────────────────────
  final RxList<ExpenseCategoryModel> categories = <ExpenseCategoryModel>[].obs;
  final RxList<ExpenseSubjectModel> subjects = <ExpenseSubjectModel>[].obs;
  final RxList<CustomerPartyModel> parties = <CustomerPartyModel>[].obs;
  final RxList<SiteModel> sites = <SiteModel>[].obs;
  final RxBool isLoadingLookups = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadLookups();
    fetchExpenses();
    fetchStaffCashSummary();

    // Debounce search query so API is called automatically when user types
    debounce(
      searchQuery,
      (_) => fetchExpenses(),
      time: const Duration(milliseconds: 400),
    );
  }

  @override
  void onClose() {
    searchController.dispose();
    super.onClose();
  }

  // ── Date range for selected month (or specific day) ─────
  String get fromDateString {
    if (selectedDate.value != null) {
      return DateFormat('yyyy-MM-dd').format(selectedDate.value!);
    }
    final firstDay = DateTime(selectedMonth.value.year, selectedMonth.value.month, 1);
    return DateFormat('yyyy-MM-dd').format(firstDay);
  }

  String get toDateString {
    if (selectedDate.value != null) {
      return DateFormat('yyyy-MM-dd').format(selectedDate.value!);
    }
    final lastDay = DateTime(selectedMonth.value.year, selectedMonth.value.month + 1, 0);
    return DateFormat('yyyy-MM-dd').format(lastDay);
  }

  String get formattedCurrentMonth {
    return DateFormat('MMMM yyyy').format(selectedMonth.value);
  }

  void previousMonth() {
    selectedDate.value = null;
    selectedMonth.value = DateTime(
      selectedMonth.value.year,
      selectedMonth.value.month - 1,
      1,
    );
    fetchExpenses();
  }

  void nextMonth() {
    selectedDate.value = null;
    selectedMonth.value = DateTime(
      selectedMonth.value.year,
      selectedMonth.value.month + 1,
      1,
    );
    fetchExpenses();
  }

  void setMonth(DateTime month) {
    selectedDate.value = null;
    selectedMonth.value = DateTime(month.year, month.month, 1);
    fetchExpenses();
  }

  void setDate(DateTime? date) {
    if (selectedDate.value != date) {
      selectedDate.value = date;
      fetchExpenses();
    }
  }

  String get formattedSelectedDate {
    if (selectedDate.value == null) return '';
    return DateFormat('d MMM yyyy').format(selectedDate.value!);
  }

  void setKind(String kind) {
    if (selectedKind.value != kind) {
      selectedKind.value = kind;
      fetchExpenses();
    }
  }

  void setCategoryId(String catId) {
    if (selectedCategoryId.value != catId) {
      selectedCategoryId.value = catId;
      fetchExpenses();
    }
  }

  void setUnpaidOnly(bool val) {
    if (unpaidOnly.value != val) {
      unpaidOnly.value = val;
      fetchExpenses();
    }
  }

  /// Batch-apply all filters and fetch only once
  void applyFilters({
    required String kind,
    required String categoryId,
    required bool unpaid,
    DateTime? date,
  }) {
    final changed = selectedKind.value != kind ||
        selectedCategoryId.value != categoryId ||
        unpaidOnly.value != unpaid ||
        selectedDate.value != date;
    selectedKind.value = kind;
    selectedCategoryId.value = categoryId;
    unpaidOnly.value = unpaid;
    selectedDate.value = date;
    if (changed) fetchExpenses();
  }

  // ── Lookups Fetching ─────────────────────────────────────
  Future<void> loadLookups() async {
    isLoadingLookups.value = true;
    await Future.wait([
      _fetchCategories(),
      _fetchSubjects(),
      _fetchParties(),
      _fetchSites(),
    ]);
    isLoadingLookups.value = false;
  }

  Future<void> _fetchCategories() async {
    try {
      final res = await _api.call(
        endPoint: expenseCategoriesUrl,
        isShowToast: false,
      );
      if (res.success && res.data != null) {
        final List list = res.data is List ? res.data : (res.data['items'] ?? []);
        categories.value = list.map((e) => ExpenseCategoryModel.fromJson(e)).toList();
        categories.sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
      }
    } catch (e) {
      log('Error fetching categories: $e');
    }
  }

  Future<void> _fetchSubjects() async {
    try {
      final res = await _api.call(
        endPoint: expenseSubjectsUrl,
        isShowToast: false,
      );
      if (res.success && res.data != null) {
        final List list = res.data is List ? res.data : (res.data['items'] ?? []);
        subjects.value = list.map((e) => ExpenseSubjectModel.fromJson(e)).toList();
      }
    } catch (e) {
      log('Error fetching subjects: $e');
    }
  }

  Future<void> _fetchParties() async {
    try {
      final res = await _api.call(
        endPoint: partiesUrl,
        queryParams: {'limit': '100', 'sort': 'displayName'},
        isShowToast: false,
      );
      if (res.success && res.data != null) {
        final List list = res.data['items'] ?? (res.data is List ? res.data : []);
        parties.value = list.map((e) => CustomerPartyModel.fromJson(e)).toList();
      }
    } catch (e) {
      log('Error fetching parties: $e');
    }
  }

  Future<void> _fetchSites() async {
    try {
      final res = await _api.call(
        endPoint: sitesUrl,
        queryParams: {'limit': '100'},
        isShowToast: false,
      );
      if (res.success && res.data != null) {
        final List list = res.data['items'] ?? (res.data is List ? res.data : []);
        sites.value = list.map((e) => SiteModel.fromJson(e)).toList();
      }
    } catch (e) {
      log('Error fetching sites: $e');
    }
  }

  // ── Expenses Fetching (API based filtering & pagination) ──
  Future<void> fetchExpenses({bool loadMore = false}) async {
    if (loadMore) {
      if (isLoadingMore.value || !hasMore.value || nextCursor.value == null) return;
      isLoadingMore.value = true;
    } else {
      isLoading.value = true;
      nextCursor.value = null;
    }

    try {
      final queryParams = <String, String>{
        'from': fromDateString,
        'to': toDateString,
        'limit': '50',
      };

      if (selectedKind.value != 'all') {
        queryParams['kind'] = selectedKind.value;
      }
      if (selectedCategoryId.value != 'all') {
        queryParams['categoryId'] = selectedCategoryId.value;
      }
      if (unpaidOnly.value) {
        queryParams['unpaidOnly'] = 'true';
      }
      final trimmedSearch = searchQuery.value.trim();
      if (trimmedSearch.isNotEmpty) {
        queryParams['search'] = trimmedSearch;
      }
      if (loadMore && nextCursor.value != null && nextCursor.value!.isNotEmpty) {
        queryParams['cursor'] = nextCursor.value!;
      }

      final res = await _api.call(
        endPoint: expensesUrl,
        queryParams: queryParams,
        isShowToast: true,
      );

      if (res.success && res.data != null) {
        final List items = res.data['items'] ?? (res.data is List ? res.data : []);
        final parsed = items.map((e) => ExpenseModel.fromJson(e)).toList();

        if (loadMore) {
          allExpenses.addAll(parsed);
        } else {
          allExpenses.value = parsed;
        }

        if (res.data is Map && res.data['totalPaise'] != null) {
          final rawTotal = res.data['totalPaise'];
          totalExpensesPaise.value = rawTotal is int
              ? rawTotal
              : (rawTotal is num
                    ? rawTotal.toInt()
                    : int.tryParse(rawTotal.toString()) ?? 0);
        } else if (!loadMore) {
          totalExpensesPaise.value = 0;
        }

        final pageInfo = res.data['pageInfo'];
        if (pageInfo != null) {
          hasMore.value = pageInfo['hasMore'] == true;
          nextCursor.value = pageInfo['nextCursor']?.toString();
        } else {
          hasMore.value = false;
          nextCursor.value = null;
        }
      }
    } catch (e) {
      log('Error fetching expenses: $e');
    } finally {
      isLoading.value = false;
      isLoadingMore.value = false;
    }
  }

  // ── Staff Cash Summary Fetching ──────────────────────────
  Future<void> fetchStaffCashSummary({
    String? siteId,
    String? from,
    String? to,
  }) async {
    isLoadingStaffCash.value = true;
    try {
      final queryParams = <String, String>{};
      if (siteId != null && siteId.isNotEmpty) queryParams['siteId'] = siteId;
      if (from != null && from.isNotEmpty) queryParams['from'] = from;
      if (to != null && to.isNotEmpty) queryParams['to'] = to;

      final res = await _api.call(
        endPoint: myStaffCashUrl,
        queryParams: queryParams.isNotEmpty ? queryParams : null,
        isShowToast: false,
      );

      if (res.success && res.data != null) {
        staffCashSummary.value = StaffCashSummaryModel.fromJson(res.data);
      }
    } catch (e) {
      log('Error fetching staff cash summary: $e');
    } finally {
      isLoadingStaffCash.value = false;
    }
  }

  // ── Staff Cash Ledger Fetching ───────────────────────────
  Future<void> fetchCashLedger({
    bool loadMore = false,
    String? siteId,
    String? search,
  }) async {
    if (loadMore) {
      if (isLoadingMoreCashLedger.value ||
          !hasMoreCashLedger.value ||
          nextCashLedgerCursor.value == null) {
        return;
      }
      isLoadingMoreCashLedger.value = true;
    } else {
      isLoadingCashLedger.value = true;
      nextCashLedgerCursor.value = null;
    }

    try {
      final queryParams = <String, String>{'limit': '50'};
      if (siteId != null && siteId.isNotEmpty) queryParams['siteId'] = siteId;
      if (search != null && search.trim().isNotEmpty) {
        queryParams['search'] = search.trim();
      }
      if (loadMore &&
          nextCashLedgerCursor.value != null &&
          nextCashLedgerCursor.value!.isNotEmpty) {
        queryParams['cursor'] = nextCashLedgerCursor.value!;
      }

      final res = await _api.call(
        endPoint: myStaffCashLedgerUrl,
        queryParams: queryParams,
        isShowToast: false,
      );

      if (res.success && res.data != null) {
        final List items = res.data is Map
            ? (res.data['items'] ?? [])
            : (res.data is List ? res.data : []);
        final parsed = items
            .map((e) => StaffCashLedgerEntryModel.fromJson(e))
            .toList();

        if (loadMore) {
          cashLedgerEntries.addAll(parsed);
        } else {
          cashLedgerEntries.value = parsed;
        }

        final pageInfo = res.data is Map ? res.data['pageInfo'] : null;
        if (pageInfo is Map) {
          hasMoreCashLedger.value = pageInfo['hasMore'] == true;
          nextCashLedgerCursor.value = pageInfo['nextCursor']?.toString();
        } else {
          hasMoreCashLedger.value = false;
          nextCashLedgerCursor.value = null;
        }
      }
    } catch (e) {
      log('Error fetching staff cash ledger: $e');
    } finally {
      isLoadingCashLedger.value = false;
      isLoadingMoreCashLedger.value = false;
    }
  }

  String get formattedTotalExpenses =>
      StaffCashSummaryModel.formatPaise(totalExpensesPaise.value);

  Future<void> refreshExpenses() async {
    await Future.wait([
      fetchExpenses(),
      fetchStaffCashSummary(),
      loadLookups(),
    ]);
  }

  // ── Record Expense ───────────────────────────────────────
  Future<bool> recordExpense({
    required double amountRupees,
    required DateTime incurredOn,
    String? categoryId,
    required String label,
    required String siteId,
    String? subjectId,
    String counterpartyKind = 'none', // 'none', 'party'
    String? partyId,
    String? notes,
    String? billFilePath,
    bool payFromStaffCash = true,
    String paymentMethod = 'cash', // 'cash' or 'upi'
  }) async {
    isCreating.value = true;

    try {
      final amountPaise = (amountRupees * 100).round();
      final incurredOnStr = DateFormat('yyyy-MM-dd').format(incurredOn);
      final idempotencyKey = const Uuid().v4();

      late final dynamic res;

      if (payFromStaffCash) {
        final body = <String, dynamic>{
          'amountPaise': amountPaise,
          'incurredOn': incurredOnStr,
          'label': label.trim(),
          'siteId': siteId.trim(),
          'method': paymentMethod == 'upi' ? 'upi' : 'cash',
          if (categoryId != null && categoryId.isNotEmpty)
            'categoryId': categoryId,
          if (subjectId != null && subjectId.isNotEmpty) 'subjectId': subjectId,
          if (counterpartyKind == 'party' &&
              partyId != null &&
              partyId.isNotEmpty)
            'vendorPartyId': partyId,
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        };

        res = await _api.call(
          endPoint: myCashSpendsUrl,
          method: Method.post,
          body: body,
          customHeaders: {'Idempotency-Key': idempotencyKey},
          isShowToast: true,
        );
      } else {
        final counterpartyMap = <String, dynamic>{'kind': counterpartyKind};
        if (counterpartyKind == 'party' &&
            partyId != null &&
            partyId.isNotEmpty) {
          counterpartyMap['partyId'] = partyId;
        }

        final body = <String, dynamic>{
          'amountPaise': amountPaise,
          'incurredOn': incurredOnStr,
          if (categoryId != null && categoryId.isNotEmpty)
            'categoryId': categoryId,
          'label': label.trim(),
          'siteId': siteId.trim(),
          'subjectId': subjectId != null && subjectId.isNotEmpty
              ? subjectId
              : null,
          'counterparty': counterpartyMap,
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        };

        res = await _api.call(
          endPoint: expensesUrl,
          method: Method.post,
          body: body,
          customHeaders: {'Idempotency-Key': idempotencyKey},
          isShowToast: true,
        );
      }

      if (res.success && res.data != null) {
        final dataMap = res.data is Map ? res.data as Map : const {};
        final createdExpenseId =
            (dataMap['expense'] is Map
                    ? dataMap['expense']['id']?.toString()
                    : null) ??
                dataMap['expenseId']?.toString() ??
                dataMap['id']?.toString() ??
                '';

        // If bill image is selected, upload it
        if (billFilePath != null &&
            billFilePath.isNotEmpty &&
            createdExpenseId.isNotEmpty) {
          isUploadingBill.value = true;
          try {
            await _api.uploadMultipart(
              endPoint: expenseBillUrl(createdExpenseId),
              filePath: billFilePath,
            );
          } catch (e) {
            log('Bill upload error: $e');
            showToast('Expense created, but bill image upload failed');
          } finally {
            isUploadingBill.value = false;
          }
        }

        showToast(
          payFromStaffCash
              ? 'Expense recorded from Staff Cash!'
              : 'Expense recorded successfully!',
          isError: false,
        );
        await Future.wait([
          fetchExpenses(),
          fetchStaffCashSummary(),
        ]);
        return true;
      }
      return false;
    } catch (e) {
      log('Error creating expense: $e');
      showToast('Failed to record expense: $e', isError: true);
      return false;
    } finally {
      isCreating.value = false;
    }
  }

  // ── Upload Bill for existing expense ─────────────────────
  Future<bool> uploadBill(String expenseId, String filePath) async {
    isUploadingBill.value = true;
    try {
      final res = await _api.uploadMultipart(
        endPoint: expenseBillUrl(expenseId),
        filePath: filePath,
      );
      if (res.success) {
        showToast('Bill uploaded successfully!', isError: false);
        await fetchExpenses();
        return true;
      } else {
        showToast(res.message.isNotEmpty ? res.message : 'Failed to upload bill', isError: true);
        return false;
      }
    } catch (e) {
      showToast('Failed to upload bill: $e', isError: true);
      return false;
    } finally {
      isUploadingBill.value = false;
    }
  }

  // ── Delete Bill image ────────────────────────────────────
  Future<bool> deleteBill(String expenseId) async {
    try {
      final res = await _api.call(
        endPoint: expenseBillUrl(expenseId),
        method: Method.delete,
        isShowToast: true,
      );
      if (res.success) {
        showToast('Bill removed', isError: false);
        final index = allExpenses.indexWhere((e) => e.id == expenseId);
        if (index != -1) {
          allExpenses[index] = allExpenses[index].copyWith(billImageUrl: null);
          allExpenses.refresh();
        }
        return true;
      }
      return false;
    } catch (e) {
      showToast('Failed to remove bill', isError: true);
      return false;
    }
  }

  // ── Helper Lookup Name Resolvers ─────────────────────────
  String getCategoryName(String? categoryId) {
    if (categoryId == null || categoryId.isEmpty) return 'Uncategorised';
    final cat = categories.firstWhereOrNull((c) => c.id == categoryId);
    return cat?.name ?? 'Category';
  }

  String getSiteName(String? siteId) {
    if (siteId == null || siteId.isEmpty) return '';
    final site = sites.firstWhereOrNull((s) => s.id == siteId);
    return site?.name ?? '';
  }

  String getSubjectName(String? subjectId) {
    if (subjectId == null || subjectId.isEmpty) return '';
    final sub = subjects.firstWhereOrNull((s) => s.id == subjectId);
    return sub?.label ?? '';
  }

  String getPartyName(String? partyId) {
    if (partyId == null || partyId.isEmpty) return '';
    final p = parties.firstWhereOrNull((item) => item.id == partyId);
    return p?.displayName ?? p?.contactName ?? '';
  }

  String getCounterpartyName(ExpenseCounterpartyModel? cp) {
    if (cp == null) return '';
    if (cp.kind == 'party' && cp.partyId != null) {
      return getPartyName(cp.partyId);
    }
    return '';
  }

  // ── Filter Helpers ──────────────────────────────────────────
  int get activeFilterCount {
    int count = 0;
    if (selectedKind.value != 'all') count++;
    if (selectedCategoryId.value != 'all') count++;
    if (unpaidOnly.value) count++;
    if (selectedDate.value != null) count++;
    return count;
  }

  void clearAllFilters() {
    selectedKind.value = 'all';
    selectedCategoryId.value = 'all';
    unpaidOnly.value = false;
    selectedDate.value = null;
    fetchExpenses();
  }

  String getKindLabel(String kind) {
    switch (kind) {
      case 'operating':
        return 'Operating';
      case 'labour':
        return 'Labour';
      case 'asset_purchase':
        return 'Asset Purchase';
      case 'loan_repayment':
        return 'Loan Repayment';
      case 'owner_drawing':
        return 'Owner Drawing';
      case 'tax':
        return 'Tax';
      default:
        return kind;
    }
  }
}

