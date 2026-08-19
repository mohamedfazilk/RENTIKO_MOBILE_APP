import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../data/models/expense_model.dart';
import '../../data/models/customer_party_model.dart';
import '../../data/models/site_model.dart';
import '../../data/models/user_model.dart';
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
  final TextEditingController searchController = TextEditingController();

  // ── Expenses & Pagination ────────────────────────────────
  final RxList<ExpenseModel> allExpenses = <ExpenseModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isLoadingMore = false.obs;
  final RxBool hasMore = false.obs;
  final RxnString nextCursor = RxnString();
  final RxBool isCreating = false.obs;
  final RxBool isUploadingBill = false.obs;

  // ── Lookups ──────────────────────────────────────────────
  final RxList<ExpenseCategoryModel> categories = <ExpenseCategoryModel>[].obs;
  final RxList<ExpenseSubjectModel> subjects = <ExpenseSubjectModel>[].obs;
  final RxList<CustomerPartyModel> parties = <CustomerPartyModel>[].obs;
  final RxList<SiteModel> sites = <SiteModel>[].obs;
  final RxList<UserModel> staffUsers = <UserModel>[].obs;
  final RxBool isLoadingLookups = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadLookups();
    fetchExpenses();
  }

  @override
  void onClose() {
    searchController.dispose();
    super.onClose();
  }

  // ── Date range for selected month ────────────────────────
  String get fromDateString {
    final firstDay = DateTime(selectedMonth.value.year, selectedMonth.value.month, 1);
    return DateFormat('yyyy-MM-dd').format(firstDay);
  }

  String get toDateString {
    final lastDay = DateTime(selectedMonth.value.year, selectedMonth.value.month + 1, 0);
    return DateFormat('yyyy-MM-dd').format(lastDay);
  }

  String get formattedCurrentMonth {
    return DateFormat('MMMM yyyy').format(selectedMonth.value);
  }

  void previousMonth() {
    selectedMonth.value = DateTime(
      selectedMonth.value.year,
      selectedMonth.value.month - 1,
      1,
    );
    fetchExpenses();
  }

  void nextMonth() {
    selectedMonth.value = DateTime(
      selectedMonth.value.year,
      selectedMonth.value.month + 1,
      1,
    );
    fetchExpenses();
  }

  void setMonth(DateTime month) {
    selectedMonth.value = DateTime(month.year, month.month, 1);
    fetchExpenses();
  }

  // ── Lookups Fetching ─────────────────────────────────────
  Future<void> loadLookups() async {
    isLoadingLookups.value = true;
    await Future.wait([
      _fetchCategories(),
      _fetchSubjects(),
      _fetchParties(),
      _fetchSites(),
      _fetchStaffUsers(),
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

  Future<void> _fetchStaffUsers() async {
    try {
      final res = await _api.call(
        endPoint: getUsersUrl,
        isShowToast: false,
      );
      if (res.success && res.data != null) {
        final List list = res.data is List ? res.data : (res.data['items'] ?? []);
        staffUsers.value = list.map((e) => UserModel.fromJson(e)).toList();
      }
    } catch (e) {
      log('Error fetching staff users: $e');
    }
  }

  // ── Expenses Fetching ────────────────────────────────────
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

  Future<void> refreshExpenses() async {
    await Future.wait([
      fetchExpenses(),
      loadLookups(),
    ]);
  }

  // ── Filtered Expenses ────────────────────────────────────
  List<ExpenseModel> get filteredExpenses {
    return allExpenses.where((exp) {
      // Kind filter
      if (selectedKind.value != 'all' && exp.kind.toLowerCase() != selectedKind.value.toLowerCase()) {
        return false;
      }

      // Category filter
      if (selectedCategoryId.value != 'all' && exp.categoryId != selectedCategoryId.value) {
        return false;
      }

      // Unpaid only filter
      if (unpaidOnly.value && !exp.isUnpaid) {
        return false;
      }

      // Search query
      final q = searchQuery.value.trim().toLowerCase();
      if (q.isNotEmpty) {
        final labelMatch = exp.label.toLowerCase().contains(q);
        final categoryMatch = getCategoryName(exp.categoryId).toLowerCase().contains(q);
        final siteMatch = getSiteName(exp.siteId).toLowerCase().contains(q);
        final subjectMatch = getSubjectName(exp.subjectId).toLowerCase().contains(q);
        final kindMatch = exp.kind.toLowerCase().contains(q);
        final counterpartyMatch = getCounterpartyName(exp.counterparty).toLowerCase().contains(q);
        if (!labelMatch && !categoryMatch && !siteMatch && !subjectMatch && !kindMatch && !counterpartyMatch) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  // ── Financial Metrics for current list ───────────────────
  double get totalSpentRupees {
    return filteredExpenses.fold(0.0, (sum, item) => sum + item.amountRupees);
  }

  double get totalUnpaidRupees {
    return filteredExpenses.fold(0.0, (sum, item) => sum + item.unpaidRupees);
  }

  String get formattedTotalSpent {
    final formatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: totalSpentRupees % 1 == 0 ? 0 : 2,
    );
    return formatter.format(totalSpentRupees);
  }

  String get formattedTotalUnpaid {
    final formatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: totalUnpaidRupees % 1 == 0 ? 0 : 2,
    );
    return formatter.format(totalUnpaidRupees);
  }

  // ── Record Expense ───────────────────────────────────────
  Future<bool> recordExpense({
    required double amountRupees,
    required DateTime incurredOn,
    required String categoryId,
    required String label,
    String? subjectId,
    String? siteId,
    required String counterpartyKind, // 'none', 'party', 'staff'
    String? partyId,
    String? staffUserId,
    String? notes,
    String? billFilePath,
  }) async {
    isCreating.value = true;

    try {
      final amountPaise = (amountRupees * 100).round();
      final incurredOnStr = DateFormat('yyyy-MM-dd').format(incurredOn);

      final counterpartyMap = <String, dynamic>{'kind': counterpartyKind};
      if (counterpartyKind == 'party' && partyId != null && partyId.isNotEmpty) {
        counterpartyMap['partyId'] = partyId;
      } else if (counterpartyKind == 'staff' && staffUserId != null && staffUserId.isNotEmpty) {
        counterpartyMap['staffUserId'] = staffUserId;
      }

      final body = <String, dynamic>{
        'amountPaise': amountPaise,
        'incurredOn': incurredOnStr,
        'categoryId': categoryId,
        'label': label.trim(),
        'subjectId': subjectId != null && subjectId.isNotEmpty ? subjectId : null,
        'siteId': siteId != null && siteId.isNotEmpty ? siteId : null,
        'counterparty': counterpartyMap,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      };

      final idempotencyKey = const Uuid().v4();

      final res = await _api.call(
        endPoint: expensesUrl,
        method: Method.post,
        body: body,
        customHeaders: {
          'Idempotency-Key': idempotencyKey,
        },
        isShowToast: true,
      );

      if (res.success && res.data != null) {
        final createdExpenseId = res.data['id']?.toString() ?? '';

        // If bill image is selected, upload it
        if (billFilePath != null && billFilePath.isNotEmpty && createdExpenseId.isNotEmpty) {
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

        showToast('Expense recorded successfully!', isError: false);
        await fetchExpenses();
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

  String getStaffName(String? staffUserId) {
    if (staffUserId == null || staffUserId.isEmpty) return '';
    final u = staffUsers.firstWhereOrNull((item) => item.id == staffUserId);
    return u?.name ?? '';
  }

  String getCounterpartyName(ExpenseCounterpartyModel? cp) {
    if (cp == null) return '';
    if (cp.kind == 'party' && cp.partyId != null) {
      return getPartyName(cp.partyId);
    }
    if (cp.kind == 'staff' && cp.staffUserId != null) {
      return getStaffName(cp.staffUserId);
    }
    return '';
  }
}
