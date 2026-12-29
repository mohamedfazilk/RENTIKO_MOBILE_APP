import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/dialog/app_snackbar.dart';
import '../../data/models/salary_model.dart';
import '../../data/services/api.dart';
import '../../data/services/urls.dart';

class SalaryController extends GetxController {
  final Api _api = Api();
  final ScrollController scrollController = ScrollController();

  // ── Observables ────────────────────────────────────────────────────────────
  final Rx<SalaryTotalsModel?> salaryTotals = Rx<SalaryTotalsModel?>(null);
  final RxList<SalaryLedgerEntryModel> ledgerEntries =
      <SalaryLedgerEntryModel>[].obs;
  final RxList<SalaryRequestModel> requests = <SalaryRequestModel>[].obs;

  final RxBool isLoadingTotals = true.obs;
  final RxBool isLoadingLedger = true.obs;
  final RxBool isLoadingRequests = true.obs;
  final RxBool isLoadingMore = false.obs;
  final RxBool hasMore = false.obs;
  final Rx<String?> nextCursor = Rx<String?>(null);
  final RxBool isSubmitting = false.obs;

  // ── Request Payout Form ───────────────────────────────────────────────────
  final requestFormKey = GlobalKey<FormState>();
  final amountCtrl = TextEditingController();
  final noteCtrl = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    _setupScrollListener();
    refreshAll();
  }

  @override
  void onClose() {
    scrollController.dispose();
    amountCtrl.dispose();
    noteCtrl.dispose();
    super.onClose();
  }

  void _setupScrollListener() {
    scrollController.addListener(() {
      if (scrollController.position.pixels >=
          scrollController.position.maxScrollExtent - 200) {
        if (hasMore.value && !isLoadingMore.value && !isLoadingRequests.value) {
          loadNextPage();
        }
      }
    });
  }


  // ── Refresh All ────────────────────────────────────────────────────────────
  Future<void> refreshAll() async {
    await Future.wait([
      fetchSalaryTotals(isRefresh: true),
      fetchSalaryLedger(isRefresh: true),
      fetchSalaryRequests(isRefresh: true),
    ]);
  }

  // ── API: Fetch Salary Ledger ───────────────────────────────────────────────
  Future<void> fetchSalaryLedger({bool isRefresh = false}) async {
    if (isRefresh) {
      isLoadingLedger.value = true;
    }

    try {
      final response = await _api.call(
        endPoint: mySalaryLedgerUrl,
        method: Method.get,
        queryParams: const {'limit': '50'},
        isShowToast: false,
      );

      if (response.success && response.data != null) {
        List itemsList = [];
        final data = response.data;
        if (data is List) {
          itemsList = data;
        } else if (data is Map) {
          if (data['transactions'] is Map &&
              data['transactions']['items'] is List) {
            itemsList = data['transactions']['items'];
          } else if (data['items'] is List) {
            itemsList = data['items'];
          } else if (data['entries'] is List) {
            itemsList = data['entries'];
          } else if (data['data'] is List) {
            itemsList = data['data'];
          }
        }
        ledgerEntries.assignAll(
          itemsList.map((e) => SalaryLedgerEntryModel.fromJson(e)).toList(),
        );
      } else if (!isRefresh) {
        ledgerEntries.clear();
      }
    } catch (e) {
      log('Error fetching salary ledger: $e');
    } finally {
      isLoadingLedger.value = false;
    }
  }

  // ── API: Fetch Salary Totals ───────────────────────────────────────────────
  Future<void> fetchSalaryTotals({bool isRefresh = false}) async {
    if (isRefresh) {
      isLoadingTotals.value = true;
    }

    try {
      final response = await _api.call(
        endPoint: mySalaryTotalsUrl,
        method: Method.get,
        isShowToast: false,
      );

      if (response.success && response.data != null) {
        salaryTotals.value = SalaryTotalsModel.fromJson(response.data);
      } else {
        salaryTotals.value = SalaryTotalsModel();
      }
    } catch (e) {
      log('Error fetching salary totals: $e');
    } finally {
      isLoadingTotals.value = false;
    }
  }

  // ── API: Fetch Salary Requests ─────────────────────────────────────────────
  Future<void> fetchSalaryRequests({bool isRefresh = false}) async {
    if (isRefresh) {
      isLoadingRequests.value = true;
      nextCursor.value = null;
      hasMore.value = false;
    }

    final queryParams = <String, String>{
      'limit': '50',
    };

    try {
      final response = await _api.call(
        endPoint: mySalaryRequestsUrl,
        method: Method.get,
        queryParams: queryParams,
        isShowToast: false,
      );

      if (response.success && response.data != null) {
        _parseRequestsResponse(response.data, isLoadMore: false);
      } else {
        if (!isRefresh) requests.clear();
        hasMore.value = false;
        nextCursor.value = null;
      }
    } catch (e) {
      log('Error fetching salary requests: $e');
    } finally {
      isLoadingRequests.value = false;
    }
  }

  // ── API: Load Next Page ────────────────────────────────────────────────────
  Future<void> loadNextPage() async {
    if (isLoadingMore.value || !hasMore.value || nextCursor.value == null) {
      return;
    }

    isLoadingMore.value = true;

    final queryParams = <String, String>{
      'limit': '50',
      'cursor': nextCursor.value!,
    };

    try {
      final response = await _api.call(
        endPoint: mySalaryRequestsUrl,
        method: Method.get,
        queryParams: queryParams,
        isShowToast: false,
      );

      if (response.success && response.data != null) {
        _parseRequestsResponse(response.data, isLoadMore: true);
      }
    } catch (e) {
      log('Error loading more salary requests: $e');
    } finally {
      isLoadingMore.value = false;
    }
  }

  void _parseRequestsResponse(dynamic responseData, {required bool isLoadMore}) {
    List itemsList = [];
    if (responseData is List) {
      itemsList = responseData;
      hasMore.value = false;
      nextCursor.value = null;
    } else if (responseData is Map) {
      if (responseData['items'] is List) {
        itemsList = responseData['items'];
      } else if (responseData['data'] is List) {
        itemsList = responseData['data'];
      }

      if (responseData['pageInfo'] is Map) {
        final pageInfo = SalaryRequestsPageInfo.fromJson(responseData['pageInfo']);
        nextCursor.value = pageInfo.nextCursor;
        hasMore.value = pageInfo.hasMore;
      } else {
        hasMore.value = false;
        nextCursor.value = null;
      }
    }

    final parsed = itemsList.map((item) => SalaryRequestModel.fromJson(item)).toList();

    if (isLoadMore) {
      requests.addAll(parsed);
    } else {
      requests.assignAll(parsed);
    }
  }

  // ── API: Submit Salary Request ─────────────────────────────────────────────
  Future<bool> submitSalaryRequest() async {
    final text = amountCtrl.text.trim().replaceAll(',', '');
    final amount = double.tryParse(text);

    if (amount == null || amount <= 0) {
      showToast('Please enter a valid amount', isError: true);
      return false;
    }

    final unpaid = salaryTotals.value?.unpaidRupees ?? 0;
    if (unpaid > 0 && amount > unpaid) {
      showToast(
        'Requested amount exceeds available unpaid salary (₹${unpaid.toStringAsFixed(0)})',
        isError: true,
      );
      return false;
    }

    isSubmitting.value = true;

    final idempotencyKey = const Uuid().v4();
    final amountPaise = (amount * 100).round();
    final note = noteCtrl.text.trim();

    final body = <String, dynamic>{
      'amountPaise': amountPaise,
      if (note.isNotEmpty) 'note': note,
    };

    try {
      final response = await _api.call(
        endPoint: mySalaryRequestsUrl,
        method: Method.post,
        customHeaders: {
          'Idempotency-Key': idempotencyKey,
        },
        body: body,
        isShowToast: true,
      );

      if (response.success) {
        showToast('Salary payout requested successfully!');
        resetRequestForm();
        if (Get.isBottomSheetOpen == true || Get.isDialogOpen == true) {
          Get.back();
        }
        await refreshAll();
        return true;
      }
      return false;
    } catch (e) {
      log('Error submitting salary request: $e');
      showToast('Failed to submit salary request: $e', isError: true);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  void resetRequestForm() {
    amountCtrl.clear();
    noteCtrl.clear();
  }

  void setQuickAmount(double amount) {
    amountCtrl.text = amount % 1 == 0 ? amount.toInt().toString() : amount.toStringAsFixed(2);
  }
}
