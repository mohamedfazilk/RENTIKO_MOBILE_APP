import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/dialog/app_snackbar.dart';
import '../../../../shared/utils/fan.dart';
import '../../data/models/product_model.dart';
import '../../data/models/rental_workspace_model.dart';
import '../../data/models/scan_result_model.dart';
import '../../data/models/site_model.dart';
import '../../data/services/api.dart';
import '../../data/services/api_response.dart';
import '../../data/services/urls.dart';
import 'home_controller.dart';
import 'rentals_controller.dart';
import 'sites_controller.dart';
import '../screens/new_rental/widgets/load_out_confirm_dialog.dart';

class ScannedItem {
  final String uniqueId;
  ProductModel product;
  final RxInt quantity;
  final RxList<ProductUnitModel> units;
  final String kind; // 'product', 'unit', 'box'
  bool isFromExistingWorkspace;
  int originalQuantity;
  String? clientLineId;
  final Rx<String?> errorMessage = Rx<String?>(null);
  final Rx<String?> errorCode = Rx<String?>(null);
  final Rx<String?> errorSiteName = Rx<String?>(null);
  final List<RentalBoxContent> contents;
  final RxBool showContents = false.obs;

  ScannedItem({
    String? uniqueId,
    required this.product,
    required int initialQuantity,
    List<ProductUnitModel>? initialUnits,
    this.kind = 'product',
    this.isFromExistingWorkspace = false,
    int? originalQuantity,
    List<RentalBoxContent>? contents,
  }) : uniqueId = uniqueId ?? const Uuid().v4(),
       quantity = initialQuantity.obs,
       units = (initialUnits ?? []).obs,
       contents = contents ?? const [],
       originalQuantity =
           originalQuantity ?? (isFromExistingWorkspace ? initialQuantity : 0);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ScannedItem &&
          runtimeType == other.runtimeType &&
          uniqueId == other.uniqueId;

  @override
  int get hashCode => uniqueId.hashCode;
}

class NewRentalController extends GetxController {
  final Api _api = Api();

  // ── Selected Site ─────────────────────────────────────────────────────────
  final Rx<SiteModel?> selectedSite = Rx<SiteModel?>(null);

  // ── Form Key & State ──────────────────────────────────────────────────────
  final formKey = GlobalKey<FormState>();
  final RxBool isSubmitting = false.obs;

  // ── Scanned Products ──────────────────────────────────────────────────────
  final RxList<ScannedItem> scannedItems = <ScannedItem>[].obs;
  final RxList<ScannedItem> removedWorkspaceItems = <ScannedItem>[].obs;
  final RxBool isScanning = false.obs;
  final RxBool isEditMode = false.obs;
  final RxBool isLoadingWorkspace = false.obs;
  final Rx<String?> lastActionError = Rx<String?>(null);

  final RxBool isReadOnly = false.obs;
  final ScrollController scrollController = ScrollController();

  void scrollToTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          0.0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void onClose() {
    scrollController.dispose();
    super.onClose();
  }

  bool get hasNewItems =>
      scannedItems.any((item) => !item.isFromExistingWorkspace);

  bool get hasQuantityChanges => scannedItems.any(
    (item) =>
        item.isFromExistingWorkspace &&
        item.quantity.value != item.originalQuantity,
  );

  bool get hasRemovedWorkspaceItems => removedWorkspaceItems.isNotEmpty;

  /// Returns true if there are uncommitted/unsaved changes.
  /// In immediate mode, all item additions, quantity changes, and removals
  /// are sent to the server API immediately.
  bool get hasUnsavedChanges => false;

  /// Returns count of newly added items in edit mode, or total in new mode
  int get uncommittedNewItemsCount {
    if (!isEditMode.value) {
      return scannedItems.length;
    }
    return scannedItems.where((item) => !item.isFromExistingWorkspace).length;
  }

  /// Calculates total physical pieces (mirroring Site Verification and Rentals list)
  int get totalPiecesCount {
    int total = 0;
    for (final item in scannedItems) {
      if (item.kind == 'box') {
        int contentsCount = 0;
        for (final c in item.contents) {
          contentsCount += c.quantity > 0 ? c.quantity : 1;
        }
        total +=
            (item.quantity.value > 0 ? item.quantity.value : 1) + contentsCount;
      } else if (item.kind == 'unit' || item.kind == 'unit_product') {
        total += item.units.isNotEmpty
            ? item.units.length
            : item.quantity.value;
      } else {
        total += item.quantity.value;
      }
    }
    return total;
  }

  // ── Error State (Mirroring Web Workflow Console) ───────────────────────────
  final Rx<String?> submissionErrorMessage = Rx<String?>(null);
  final RxList<Map<String, String>> bannerErrors = <Map<String, String>>[].obs;
  final RxMap<String, String> lineErrors = <String, String>{}.obs;

  void clearErrors() {
    submissionErrorMessage.value = null;
    bannerErrors.clear();
    lineErrors.clear();
    for (var item in scannedItems) {
      item.errorMessage.value = null;
      item.errorCode.value = null;
      item.errorSiteName.value = null;
    }
  }

  @override
  void onInit() {
    super.onInit();
    if (Get.arguments is SiteModel) {
      selectedSite.value = Get.arguments as SiteModel;
      loadExistingWorkspace(selectedSite.value!.id);
    }
  }

  // ── Load Existing Workspace Items (atSite) ──────────────────────────────
  Future<void> loadExistingWorkspace(String siteId) async {
    if (siteId.isEmpty) return;

    isLoadingWorkspace.value = true;

    try {
      final response = await _api.call(
        endPoint: siteRentalWorkspaceUrl(siteId),
        method: Method.get,
        isShowToast: false,
      );

      if (response.success && response.data != null) {
        final data = response.data is Map<String, dynamic> ? response.data : {};

        final siteMap = data['site'] is Map
            ? Map<String, dynamic>.from(data['site'])
            : <String, dynamic>{};
        final customerMap = data['customer'] is Map
            ? Map<String, dynamic>.from(data['customer'])
            : null;
        final stageStr = data['stage']?.toString() ?? 'upcoming';

        final normalizedStage = stageStr.toLowerCase();
        if (normalizedStage == 'return_verified' ||
            normalizedStage == 'warehouse_verified' ||
            normalizedStage == 'closed' ||
            normalizedStage == 'inventory_settled') {
          isReadOnly.value = true;
        } else {
          isReadOnly.value = false;
        }

        if (data.containsKey('site') ||
            data.containsKey('customer') ||
            data.containsKey('stage')) {
          final cur = selectedSite.value;
          final siteIdFromApi =
              siteMap['siteId']?.toString() ?? cur?.id ?? siteId;
          final siteNameFromApi =
              siteMap['siteName']?.toString() ?? cur?.name ?? 'Unnamed Site';
          final eventDateFromApi =
              siteMap['eventDate']?.toString() ?? cur?.date;
          final eventEndDateFromApi =
              siteMap['eventEndDate']?.toString() ?? cur?.eventEndDate;

          final customerObj = customerMap != null
              ? SiteCustomerModel.fromJson({
                  'contactName': customerMap['contactName'],
                  'companyName': customerMap['companyName'],
                  'mobile': customerMap['mobile'],
                  'id': customerMap['partyId'],
                })
              : cur?.customer;

          final mobileFromApi =
              customerMap?['mobile']?.toString() ?? cur?.mobile;

          selectedSite.value = SiteModel(
            id: siteIdFromApi,
            name: siteNameFromApi,
            customer: customerObj,
            mobile: mobileFromApi,
            date: eventDateFromApi,
            eventEndDate: eventEndDateFromApi,
            eventDays: cur?.eventDays ?? const [],
            status: stageStr,
            stage: stageStr,
            notes: cur?.notes,
            programStartTime: cur?.programStartTime,
            programEndTime: cur?.programEndTime,
          );
        }

        final rawItems =
            (data['rentalItems'] is List &&
                (data['rentalItems'] as List).isNotEmpty)
            ? data['rentalItems']
            : data['atSite'];

        if (rawItems is List && rawItems.isNotEmpty) {
          isEditMode.value = true;
          scannedItems.clear();
          removedWorkspaceItems.clear();

          for (var raw in rawItems) {
            if (raw is Map) {
              final map = Map<String, dynamic>.from(raw);

              final subject = map['subject'] is Map
                  ? Map<String, dynamic>.from(map['subject'])
                  : <String, dynamic>{};
              final display = map['display'] is Map
                  ? Map<String, dynamic>.from(map['display'])
                  : <String, dynamic>{};

              final kind =
                  subject['kind']?.toString() ??
                  map['kind']?.toString() ??
                  'product';
              final pId =
                  subject['productId']?.toString() ??
                  map['productId']?.toString() ??
                  map['id']?.toString() ??
                  '';

              final name =
                  display['productName']?.toString() ??
                  map['productName']?.toString() ??
                  map['name']?.toString() ??
                  'Item';

              final code =
                  display['productCode']?.toString() ??
                  map['productCode']?.toString() ??
                  map['code']?.toString() ??
                  '';

              final qty = (map['quantity'] as num?)?.toInt() ?? 1;

              final unitsList = <ProductUnitModel>[];
              if (map['units'] is List) {
                for (var u in map['units']) {
                  if (u is Map) {
                    unitsList.add(
                      ProductUnitModel(
                        id: u['id']?.toString() ?? '',
                        productId: pId,
                        unitCode:
                            u['code']?.toString() ??
                            u['unitCode']?.toString() ??
                            '',
                        unitStatus: u['status']?.toString() ?? 'in_service',
                        custodyStatus: 'at_site',
                        purchasePrice: 0,
                        qrPayload: u['code']?.toString(),
                      ),
                    );
                  }
                }
              }

              if (unitsList.isEmpty && map['unit'] is Map) {
                final u = map['unit'] as Map;
                unitsList.add(
                  ProductUnitModel(
                    id: u['id']?.toString() ?? map['unitId']?.toString() ?? '',
                    productId: pId,
                    unitCode:
                        u['code']?.toString() ??
                        u['unitCode']?.toString() ??
                        '',
                    unitStatus: u['status']?.toString() ?? 'in_service',
                    custodyStatus: 'at_site',
                    purchasePrice: 0,
                    qrPayload: u['code']?.toString(),
                  ),
                );
              } else if (unitsList.isEmpty) {
                final uId =
                    subject['boxUnitId']?.toString() ??
                    map['boxUnitId']?.toString() ??
                    subject['unitId']?.toString() ??
                    map['unitId']?.toString() ??
                    '';
                final uCode =
                    display['unitCode']?.toString() ??
                    map['unitCode']?.toString() ??
                    code;
                if (uId.isNotEmpty) {
                  unitsList.add(
                    ProductUnitModel(
                      id: uId,
                      productId: pId,
                      unitCode: uCode,
                      unitStatus: 'in_service',
                      custodyStatus: 'at_site',
                      purchasePrice: 0,
                      qrPayload: uCode,
                    ),
                  );
                }
              }

              final product = ProductModel(
                id: pId,
                tenantId: '',
                categoryId: '',
                name: name,
                purchasePrice: 0,
                dailyRentalPrice: 0,
                trackingMode: kind == 'unit_product' || kind == 'unit'
                    ? 'individual'
                    : 'quantity',
                stockQuantity: 0,
                productCode: code,
                isActive: true,
                isBox: kind == 'box',
                availableStockQuantity: 0,
                qrPayload: code,
                imageUrl:
                    display['imageUrl']?.toString() ??
                    map['imageUrl']?.toString() ??
                    subject['imageUrl']?.toString(),
              );

              final normalizedKind = kind == 'unit_product' || kind == 'unit'
                  ? 'unit'
                  : kind;
              final effectiveQty = unitsList.isNotEmpty
                  ? unitsList.length
                  : qty;

              final contentsList = <RentalBoxContent>[];
              if (map['contents'] is List) {
                for (var c in map['contents']) {
                  if (c is Map) {
                    contentsList.add(
                      RentalBoxContent.fromJson(Map<String, dynamic>.from(c)),
                    );
                  }
                }
              }
              if (contentsList.isEmpty &&
                  map['boxes'] is List &&
                  (map['boxes'] as List).isNotEmpty) {
                final firstBox = (map['boxes'] as List).first;
                if (firstBox is Map && firstBox['contents'] is List) {
                  for (var c in firstBox['contents']) {
                    if (c is Map) {
                      contentsList.add(
                        RentalBoxContent.fromJson(Map<String, dynamic>.from(c)),
                      );
                    }
                  }
                }
              }
              if (contentsList.isEmpty &&
                  map['box'] is Map &&
                  (map['box'] as Map)['contents'] is List) {
                for (var c in (map['box'] as Map)['contents']) {
                  if (c is Map) {
                    contentsList.add(
                      RentalBoxContent.fromJson(Map<String, dynamic>.from(c)),
                    );
                  }
                }
              }

              if (normalizedKind == 'unit' && unitsList.isNotEmpty) {
                for (var u in unitsList) {
                  scannedItems.add(
                    ScannedItem(
                      product: product,
                      initialQuantity: 1,
                      initialUnits: [u],
                      kind: 'unit',
                      isFromExistingWorkspace: true,
                      originalQuantity: 1,
                    ),
                  );
                }
              } else {
                scannedItems.add(
                  ScannedItem(
                    product: product,
                    initialQuantity: effectiveQty,
                    initialUnits: unitsList,
                    kind: normalizedKind,
                    isFromExistingWorkspace: true,
                    originalQuantity: effectiveQty,
                    contents: contentsList,
                  ),
                );
              }
            }
          }
        }
      }
    } catch (e) {
      log('Error loading workspace items: $e');
    } finally {
      isLoadingWorkspace.value = false;
    }
  }

  String generateClientLineId(String codeOrId) {
    final cleaned = codeOrId.isNotEmpty
        ? codeOrId.toLowerCase().replaceAll(RegExp(r'[^a-z0-9-]'), '-')
        : 'item';
    var candidate = 'card-$cleaned';
    if (candidate.length > 100) {
      candidate = candidate.substring(0, 100);
    }
    return candidate;
  }

  void _refreshBackgroundControllers() {
    if (Get.isRegistered<RentalsController>()) {
      Get.find<RentalsController>().fetchRentals(isRefresh: true);
    }
    if (Get.isRegistered<SitesController>()) {
      Get.find<SitesController>().fetchSites(isRefresh: true);
    }
  }

  // ── Rejection Error Parser ────────────────────────────────────────────────
  ({String message, String? tag, String? reason, String? siteName})
      _extractRejectionDetails(
    List<dynamic> rejectedResults,
    ApiResponse response, {
    String fallbackMessage = 'Operation failed. Please try again.',
  }) {
    if (rejectedResults.isNotEmpty) {
      for (final r in rejectedResults) {
        if (r is Map) {
          final errMap = r['error'] is Map
              ? Map<String, dynamic>.from(r['error'])
              : {};
          final msg = (errMap['message'] != null
                  ? errMap['message'].toString()
                  : (r['message'] != null
                      ? r['message'].toString()
                      : r['code']?.toString()))
              ?.trim();
          final tag = (errMap['_tag'] != null
                  ? errMap['_tag'].toString()
                  : (errMap['code'] != null
                      ? errMap['code'].toString()
                      : r['code']?.toString()))
              ?.trim();
          final reason = errMap['reason']?.toString().trim();

          String? siteName;
          try {
            if (errMap['site'] is Map) {
              final siteMap = Map<String, dynamic>.from(errMap['site']);
              final name =
                  siteMap['name'] ?? siteMap['siteName'] ?? siteMap['title'];
              if (name != null && name.toString().trim().isNotEmpty) {
                siteName = name.toString().trim();
              }
            } else if (errMap['site'] is String &&
                errMap['site'].toString().trim().isNotEmpty) {
              siteName = errMap['site'].toString().trim();
            } else if (errMap['siteName'] != null &&
                errMap['siteName'].toString().trim().isNotEmpty) {
              siteName = errMap['siteName'].toString().trim();
            }
          } catch (_) {}

          if (msg != null && msg.isNotEmpty) {
            return (
              message: msg,
              tag: tag,
              reason: reason,
              siteName: siteName,
            );
          }
        }
      }
    }

    if (response.data is Map) {
      final map = response.data as Map;
      if (map['message'] != null &&
          map['message'].toString().trim().isNotEmpty) {
        return (
          message: map['message'].toString().trim(),
          tag: map['code']?.toString().trim(),
          reason: null,
          siteName: null,
        );
      }
    }

    if (response.message.trim().isNotEmpty) {
      return (
        message: response.message.trim(),
        tag: null,
        reason: null,
        siteName: null,
      );
    }

    return (
      message: fallbackMessage,
      tag: null,
      reason: null,
      siteName: null,
    );
  }

  // ── Immediate Single Item Load-Out to API ─────────────────────────────────
  Future<bool> loadOutSingleItem({
    required ProductModel product,
    ProductUnitModel? unit,
    String? scanKind,
    bool isBoxScan = false,
    List<RentalBoxContent>? contents,
    int quantity = 1,
  }) async {
    lastActionError.value = null;
    final site = selectedSite.value;
    if (site == null) {
      const err = 'No site selected for rental load-out.';
      lastActionError.value = err;
      showToast(err, isError: true);
      return false;
    }

    try {
      final codeOrId = product.productCode.isNotEmpty ? product.productCode : product.id;
      final isBox = isBoxScan ||
          scanKind == 'box' ||
          scanKind == 'box_unit' ||
          scanKind == 'boxUnit' ||
          product.isBox;

      final Map<String, dynamic> line;
      final String lineId;
      if (isBox) {
        final boxUnitId = (unit != null && unit.id.isNotEmpty)
            ? unit.id
            : product.id;
        final boxCodeOrId = (unit != null && unit.unitCode.isNotEmpty)
            ? unit.unitCode
            : codeOrId;
        lineId = generateClientLineId(boxCodeOrId);
        line = {
          "kind": "box",
          "clientLineId": lineId,
          "boxUnitId": boxUnitId,
          "quantity": quantity,
        };
      } else if (unit != null) {
        final unitCodeOrId = unit.unitCode.isNotEmpty ? unit.unitCode : unit.id;
        lineId = generateClientLineId(unitCodeOrId);
        line = {
          "kind": "unit",
          "clientLineId": lineId,
          "unitId": unit.id,
          "quantity": 1,
        };
      } else {
        lineId = generateClientLineId(codeOrId);
        line = {
          "kind": "product",
          "clientLineId": lineId,
          "productId": product.id,
          "quantity": quantity,
        };
      }

      final body = {
        "idempotencyKey": const Uuid().v4(),
        "lines": [line],
      };

      log('📤 Calling single item load-out API: $body');
      final response = await _api.call(
        endPoint: siteLoadOutUrl(site.id),
        method: Method.post,
        body: body,
        isShowToast: false,
      );

      final dataMap = response.data is Map
          ? Map<String, dynamic>.from(response.data)
          : <String, dynamic>{};
      final results = dataMap['results'] is List
          ? (dataMap['results'] as List)
          : [];

      final rejectedResults = results
          .where((r) => r is Map && r['kind'] == 'rejected')
          .toList();

      if (response.success && rejectedResults.isEmpty) {
        _applyLoadedItemLocally(
          product: product,
          unit: unit,
          scanKind: scanKind,
          isBoxScan: isBoxScan,
          contents: contents,
          quantity: quantity,
          clientLineId: lineId,
        );
        lastActionError.value = null;
        showToast('${product.name} loaded out successfully!', isError: false);
        vibrateFnSound();
        scrollToTop();

        _refreshBackgroundControllers();
        return true;
      } else {
        final details = _extractRejectionDetails(
          rejectedResults,
          response,
          fallbackMessage: 'Failed to load out item.',
        );
        lastActionError.value = details.message;
        showToast(details.message, isError: true);
        return false;
      }
    } catch (e, st) {
      log('Error loading out single item: $e\n$st');
      lastActionError.value = 'Error: $e';
      showToast('Error: $e', isError: true);
      return false;
    }
  }

  // ── Immediate Quantity Update to API ──────────────────────────────────────
  Future<bool> updateItemQuantity(ScannedItem item, int newQuantity) async {
    lastActionError.value = null;
    if (newQuantity <= 0) {
      return removeSingleItem(item);
    }

    final site = selectedSite.value;
    if (site == null) {
      const err = 'No site selected.';
      lastActionError.value = err;
      showToast(err, isError: true);
      return false;
    }

    try {
      final codeOrId = item.product.productCode.isNotEmpty
          ? item.product.productCode
          : item.product.id;

      final Map<String, dynamic> line;
      if (item.kind == 'box') {
        final boxUnitId = (item.units.isNotEmpty && item.units.first.id.isNotEmpty)
            ? item.units.first.id
            : item.product.id;
        final boxCodeOrId = (item.units.isNotEmpty && item.units.first.unitCode.isNotEmpty)
            ? item.units.first.unitCode
            : codeOrId;
        final lineId = item.clientLineId ?? generateClientLineId(boxCodeOrId);
        line = {
          "kind": "box",
          "clientLineId": lineId,
          "boxUnitId": boxUnitId,
          "quantity": newQuantity,
        };
      } else if (item.kind == 'unit') {
        final unitCodeOrId = (item.units.isNotEmpty && item.units.first.unitCode.isNotEmpty)
            ? item.units.first.unitCode
            : codeOrId;
        final lineId = item.clientLineId ?? generateClientLineId(unitCodeOrId);
        line = {
          "kind": "unit",
          "clientLineId": lineId,
          "unitId": item.units.isNotEmpty ? item.units.first.id : item.product.id,
          "quantity": newQuantity,
        };
      } else {
        final lineId = item.clientLineId ?? generateClientLineId(codeOrId);
        line = {
          "kind": "product",
          "clientLineId": lineId,
          "productId": item.product.id,
          "quantity": newQuantity,
        };
      }

      final body = {
        "idempotencyKey": const Uuid().v4(),
        "lines": [line],
      };

      log('📤 Calling update item quantity API: $body');
      final response = await _api.call(
        endPoint: siteLoadOutUrl(site.id),
        method: Method.post,
        body: body,
        isShowToast: false,
      );

      final dataMap = response.data is Map
          ? Map<String, dynamic>.from(response.data)
          : <String, dynamic>{};
      final results = dataMap['results'] is List
          ? (dataMap['results'] as List)
          : [];

      final rejectedResults = results
          .where((r) => r is Map && r['kind'] == 'rejected')
          .toList();

      if (response.success && rejectedResults.isEmpty) {
        item.quantity.value = newQuantity;
        item.originalQuantity = newQuantity;
        item.isFromExistingWorkspace = true;
        _clearItemError(item);
        lastActionError.value = null;
        showToast('Quantity updated to $newQuantity', isError: false);
        _refreshBackgroundControllers();
        return true;
      } else {
        final details = _extractRejectionDetails(
          rejectedResults,
          response,
          fallbackMessage: 'Failed to update quantity.',
        );
        lastActionError.value = details.message;
        item.errorMessage.value = details.message;
        item.errorCode.value = details.tag;
        item.errorSiteName.value = details.siteName;
        showToast(details.message, isError: true);
        return false;
      }
    } catch (e, st) {
      log('Error updating quantity: $e\n$st');
      lastActionError.value = 'Error: $e';
      item.errorMessage.value = 'Error: $e';
      showToast('Error: $e', isError: true);
      return false;
    }
  }

  // ── Immediate Single Item Removal from API ────────────────────────────────
  Future<bool> removeSingleItem(ScannedItem item) async {
    lastActionError.value = null;
    final site = selectedSite.value;
    if (site == null) {
      const err = 'No site selected.';
      lastActionError.value = err;
      showToast(err, isError: true);
      return false;
    }

    try {
      final codeOrId = item.product.productCode.isNotEmpty
          ? item.product.productCode
          : item.product.id;

      final Map<String, dynamic> line;
      if (item.kind == 'box') {
        final boxUnitId = (item.units.isNotEmpty && item.units.first.id.isNotEmpty)
            ? item.units.first.id
            : item.product.id;
        final boxCodeOrId = (item.units.isNotEmpty && item.units.first.unitCode.isNotEmpty)
            ? item.units.first.unitCode
            : codeOrId;
        final lineId = item.clientLineId ?? generateClientLineId(boxCodeOrId);
        line = {
          "kind": "box",
          "clientLineId": lineId,
          "boxUnitId": boxUnitId,
          "quantity": 0,
        };
      } else if (item.kind == 'unit' && item.units.isNotEmpty) {
        final unitCodeOrId = item.units.first.unitCode.isNotEmpty
            ? item.units.first.unitCode
            : item.units.first.id;
        final lineId = item.clientLineId ?? generateClientLineId(unitCodeOrId);
        line = {
          "kind": "unit",
          "clientLineId": lineId,
          "unitId": item.units.first.id,
          "quantity": 0,
        };
      } else {
        final lineId = item.clientLineId ?? generateClientLineId(codeOrId);
        line = {
          "kind": "product",
          "clientLineId": lineId,
          "productId": item.product.id,
          "quantity": 0,
        };
      }

      final body = {
        "idempotencyKey": const Uuid().v4(),
        "lines": [line],
      };

      log('📤 Calling remove single item API: $body');
      final response = await _api.call(
        endPoint: siteLoadOutUrl(site.id),
        method: Method.post,
        body: body,
        isShowToast: false,
      );

      final dataMap = response.data is Map
          ? Map<String, dynamic>.from(response.data)
          : <String, dynamic>{};
      final results = dataMap['results'] is List
          ? (dataMap['results'] as List)
          : [];

      final rejectedResults = results
          .where((r) => r is Map && r['kind'] == 'rejected')
          .toList();

      if (response.success && rejectedResults.isEmpty) {
        _clearItemError(item);
        scannedItems.remove(item);
        lastActionError.value = null;
        showToast('${item.product.name} removed from rental.', isError: false);
        _refreshBackgroundControllers();
        return true;
      } else {
        final details = _extractRejectionDetails(
          rejectedResults,
          response,
          fallbackMessage: 'Failed to remove item.',
        );
        lastActionError.value = details.message;
        item.errorMessage.value = details.message;
        item.errorCode.value = details.tag;
        item.errorSiteName.value = details.siteName;
        showToast(details.message, isError: true);
        return false;
      }
    } catch (e, st) {
      log('Error removing item: $e\n$st');
      lastActionError.value = 'Error: $e';
      showToast('Error: $e', isError: true);
      return false;
    }
  }

  void _applyLoadedItemLocally({
    required ProductModel product,
    ProductUnitModel? unit,
    String? scanKind,
    bool isBoxScan = false,
    List<RentalBoxContent>? contents,
    int quantity = 1,
    String? clientLineId,
  }) {
    final isBox = isBoxScan ||
        scanKind == 'box' ||
        scanKind == 'box_unit' ||
        scanKind == 'boxUnit' ||
        product.isBox;

    if (isBox) {
      removedWorkspaceItems.removeWhere((item) {
        if (item.kind != 'box') return false;
        if (unit != null && item.units.isNotEmpty) {
          return item.units.any((u) =>
              (u.id.isNotEmpty && u.id == unit.id) ||
              (u.unitCode.isNotEmpty && u.unitCode == unit.unitCode));
        }
        return item.product.id == product.id;
      });
      final newItem = ScannedItem(
        product: product,
        initialQuantity: quantity,
        initialUnits: unit != null ? [unit] : [],
        kind: 'box',
        isFromExistingWorkspace: true,
        originalQuantity: quantity,
        contents: contents ?? const [],
      );
      if (clientLineId != null) newItem.clientLineId = clientLineId;
      scannedItems.insert(0, newItem);
      return;
    }

    if (unit != null) {
      removedWorkspaceItems.removeWhere(
        (item) => item.units.any(
          (u) =>
              (u.id.isNotEmpty && u.id == unit.id) ||
              (u.unitCode.isNotEmpty && u.unitCode == unit.unitCode),
        ),
      );
      final newItem = ScannedItem(
        product: product,
        initialQuantity: 1,
        initialUnits: [unit],
        kind: 'unit',
        isFromExistingWorkspace: true,
        originalQuantity: 1,
      );
      if (clientLineId != null) newItem.clientLineId = clientLineId;
      scannedItems.insert(0, newItem);
      return;
    }

    removedWorkspaceItems.removeWhere(
      (item) => item.product.id == product.id && item.kind == 'product',
    );

    final existingIndex = scannedItems.indexWhere(
      (item) => item.product.id == product.id && item.kind == 'product',
    );

    if (existingIndex >= 0) {
      final item = scannedItems[existingIndex];
      item.product = product;
      item.quantity.value += quantity;
      item.originalQuantity = item.quantity.value;
      item.isFromExistingWorkspace = true;
      if (clientLineId != null) item.clientLineId = clientLineId;
      if (existingIndex > 0) {
        scannedItems.removeAt(existingIndex);
        scannedItems.insert(0, item);
      }
    } else {
      final newItem = ScannedItem(
        product: product,
        initialQuantity: quantity,
        kind: 'product',
        isFromExistingWorkspace: true,
        originalQuantity: quantity,
      );
      if (clientLineId != null) newItem.clientLineId = clientLineId;
      scannedItems.insert(0, newItem);
    }
  }

  // ── Scanning Logic ────────────────────────────────────────────────────────
  Future<void> handleScan(String payload, {BuildContext? context}) async {
    if (payload.isEmpty || isScanning.value) return;

    isScanning.value = true;

    final response = await _api.call(
      endPoint: scanResolveUrl,
      method: Method.post,
      body: {'payload': payload},
      isShowToast: true,
    );

    isScanning.value = false;

    if (response.success && response.data != null) {
      try {
        log('📦 Full Scan Response Data: ${response.data}');
        final result = ScanResultModel.fromJson(response.data);
        if (result.isValid && result.product != null) {
          final isBox = result.isBox ||
              result.kind == 'box' ||
              result.kind == 'box_unit' ||
              result.kind == 'boxUnit' ||
              result.product!.isBox;

          // Check if box already scanned
          if (isBox) {
            final alreadyScanned = scannedItems.any((item) {
              if (item.kind != 'box') return false;
              if (result.unit != null && item.units.isNotEmpty) {
                return item.units.any((u) =>
                    (u.id.isNotEmpty && u.id == result.unit!.id) ||
                    (u.unitCode.isNotEmpty && u.unitCode == result.unit!.unitCode));
              }
              return item.product.id == result.product!.id;
            });
            if (alreadyScanned) {
              if (!Get.isSnackbarOpen) {
                showToast('Box is already added.', isError: true);
              }
              return;
            }
          }

          // Check if unit already scanned (only for non-box unit scans)
          if (!isBox && result.unit != null) {
            final alreadyScanned = scannedItems.any(
              (item) => item.units.any(
                (u) =>
                    (u.id.isNotEmpty && u.id == result.unit!.id) ||
                    (u.unitCode.isNotEmpty && u.unitCode == result.unit!.unitCode),
              ),
            );
            if (alreadyScanned) {
              if (!Get.isSnackbarOpen) {
                showToast('Unit ${result.unit!.unitCode} is already added.', isError: true);
              }
              return;
            }
          }

          // Check if bulk product already exists
          final existingItem = (!isBox && result.unit == null)
              ? scannedItems.firstWhereOrNull(
                  (item) => item.product.id == result.product!.id && item.kind == 'product',
                )
              : null;

          final ctx = (context != null && context.mounted) ? context : Get.context;
          if (ctx != null && ctx.mounted) {
            if (existingItem != null) {
              existingItem.product = result.product!;
              final maxAvailable = result.product!.maxAvailableStock;
              if (existingItem.quantity.value >= maxAvailable) {
                showToast('Max Stock: Only $maxAvailable available.', isError: true);
                return;
              }
              showLoadOutItemConfirmDialog(
                context: ctx,
                ctrl: this,
                action: LoadOutActionType.updateQuantity,
                product: result.product,
                item: existingItem,
                newQuantity: existingItem.quantity.value + 1,
              );
            } else {
              showLoadOutItemConfirmDialog(
                context: ctx,
                ctrl: this,
                action: LoadOutActionType.add,
                product: result.product,
                unit: result.unit,
                scanKind: result.kind,
                isBoxScan: result.isBox,
                contents: result.contents,
                quantity: 1,
              );
            }
          } else {
            // Fallback if context is somehow unavailable
            loadOutSingleItem(
              product: result.product!,
              unit: result.unit,
              scanKind: result.kind,
              isBoxScan: result.isBox,
              contents: result.contents,
              quantity: 1,
            );
          }
        } else {
          showToast('This code is not a valid product or unit.', isError: true);
        }
      } catch (e, st) {
        log('Error processing scan: $e\n$st');
        showToast('Parse Error: $e', isError: true);
      }
    }
  }

  // ignore: unused_element
  void _addProduct(
    ProductModel newProduct, {
    ProductUnitModel? unit,
    String? scanKind,
    bool isBoxScan = false,
    List<RentalBoxContent>? contents,
  }) {
    final isBox =
        isBoxScan ||
        scanKind == 'box' ||
        scanKind == 'box_unit' ||
        scanKind == 'boxUnit' ||
        newProduct.isBox;

    // If Box is scanned
    if (isBox) {
      final alreadyScanned = scannedItems.any((item) {
        if (item.kind != 'box') return false;
        if (unit != null && item.units.isNotEmpty) {
          return item.units.any((u) =>
              (u.id.isNotEmpty && u.id == unit.id) ||
              (u.unitCode.isNotEmpty && u.unitCode == unit.unitCode));
        }
        return item.product.id == newProduct.id;
      });

      if (alreadyScanned) {
        if (!Get.isSnackbarOpen) {
          showToast('Box is already added.', isError: true);
        }
        return;
      }

      removedWorkspaceItems.removeWhere((item) {
        if (item.kind != 'box') return false;
        if (unit != null && item.units.isNotEmpty) {
          return item.units.any((u) =>
              (u.id.isNotEmpty && u.id == unit.id) ||
              (u.unitCode.isNotEmpty && u.unitCode == unit.unitCode));
        }
        return item.product.id == newProduct.id;
      });

      scannedItems.insert(
        0,
        ScannedItem(
          product: newProduct,
          initialQuantity: 1,
          initialUnits: unit != null ? [unit] : [],
          kind: 'box',
          contents: contents ?? const [],
        ),
      );
      vibrateFnSound();
      scrollToTop();
      return;
    }

    // If unit is scanned, keep each unit separate in scannedItems
    if (unit != null) {
      final alreadyScanned = scannedItems.any(
        (item) => item.units.any(
          (u) =>
              (u.id.isNotEmpty && u.id == unit.id) ||
              (u.unitCode.isNotEmpty && u.unitCode == unit.unitCode),
        ),
      );

      if (alreadyScanned) {
        if (!Get.isSnackbarOpen) {
          showToast('Unit ${unit.unitCode} is already added.', isError: true);
        }
        return;
      }

      removedWorkspaceItems.removeWhere(
        (item) => item.units.any(
          (u) =>
              (u.id.isNotEmpty && u.id == unit.id) ||
              (u.unitCode.isNotEmpty && u.unitCode == unit.unitCode),
        ),
      );

      scannedItems.insert(
        0,
        ScannedItem(
          product: newProduct,
          initialQuantity: 1,
          initialUnits: [unit],
          kind: 'unit',
        ),
      );
      vibrateFnSound();
      scrollToTop();
      return;
    }

    // For bulk products
    removedWorkspaceItems.removeWhere(
      (item) => item.product.id == newProduct.id && item.kind == 'product',
    );

    final existingIndex = scannedItems.indexWhere(
      (item) => item.product.id == newProduct.id && item.kind == 'product',
    );

    final maxAvailable = newProduct.maxAvailableStock;

    if (existingIndex >= 0) {
      final item = scannedItems[existingIndex];

      if (item.quantity.value < maxAvailable) {
        item.quantity.value++;
        if (existingIndex > 0) {
          scannedItems.removeAt(existingIndex);
          scannedItems.insert(0, item);
        }
        vibrateFnSound();
        scrollToTop();
      } else {
        if (!Get.isSnackbarOpen) {
          showToast('Only $maxAvailable available in stock.', isError: true);
        }
      }
    } else {
      scannedItems.insert(
        0,
        ScannedItem(product: newProduct, initialQuantity: 1, kind: 'product'),
      );
      vibrateFnSound();
      scrollToTop();
    }
  }

  void _clearItemError(ScannedItem item) {
    if (item.errorMessage.value != null ||
        item.errorCode.value != null ||
        item.errorSiteName.value != null) {
      item.errorMessage.value = null;
      item.errorCode.value = null;
      item.errorSiteName.value = null;
    }
    if (item.clientLineId != null) {
      lineErrors.remove(item.clientLineId);
      bannerErrors.removeWhere((err) => err['lineId'] == item.clientLineId);
    }
    if (bannerErrors.isEmpty) {
      submissionErrorMessage.value = null;
    }
  }

  // ── Quantity Controls ─────────────────────────────────────────────────────
  void incrementQty(dynamic target) {
    final ScannedItem? item;
    if (target is ScannedItem) {
      item = target;
    } else if (target is int && target >= 0 && target < scannedItems.length) {
      item = scannedItems[target];
    } else {
      item = null;
    }
    if (item == null) return;

    _clearItemError(item);

    final maxAvailable = item.product.maxAvailableStock;
    if (item.quantity.value < maxAvailable) {
      item.quantity.value++;
    } else {
      if (!Get.isSnackbarOpen) {
        showToast('Max Stock: Only $maxAvailable available.', isError: true);
      }
    }
  }

  void decrementQty(dynamic target) {
    final ScannedItem? item;
    if (target is ScannedItem) {
      item = target;
    } else if (target is int && target >= 0 && target < scannedItems.length) {
      item = scannedItems[target];
    } else {
      item = null;
    }
    if (item == null) return;

    _clearItemError(item);

    if (item.quantity.value > 1) {
      item.quantity.value--;
    } else {
      removeItem(item);
    }
  }

  void updateQty(dynamic target, String value) {
    final parsed = int.tryParse(value);
    if (parsed == null) return;

    final ScannedItem? item;
    if (target is ScannedItem) {
      item = target;
    } else if (target is int && target >= 0 && target < scannedItems.length) {
      item = scannedItems[target];
    } else {
      item = null;
    }
    if (item == null) return;

    _clearItemError(item);

    final maxAvailable = item.product.maxAvailableStock;
    if (parsed < 1) {
      item.quantity.value = 1;
    } else if (parsed > maxAvailable) {
      item.quantity.value = maxAvailable;
      showToast(
        'Quantity reduced to max available ($maxAvailable).',
        isError: true,
      );
    } else {
      item.quantity.value = parsed;
    }
  }

  // ── Remove Item ──────────────────────────────────────────────────────────
  void removeItem(dynamic target) {
    final ScannedItem? item;
    if (target is ScannedItem) {
      item = target;
    } else if (target is int && target >= 0 && target < scannedItems.length) {
      item = scannedItems[target];
    } else {
      item = null;
    }
    if (item == null) return;

    _clearItemError(item);

    if (item.isFromExistingWorkspace) {
      if (!removedWorkspaceItems.contains(item)) {
        removedWorkspaceItems.add(item);
      }
    }
    scannedItems.remove(item);
  }

  // ── Submit Load-Out / Updates ──────────────────────────────────────────────
  Future<void> submitLoadOut() async {
    final site = selectedSite.value;
    if (site == null) {
      showToast('No site selected for rental load-out.', isError: true);
      return;
    }

    if (scannedItems.isEmpty && removedWorkspaceItems.isEmpty) {
      showToast(
        'Please scan at least one product before submitting.',
        isError: true,
      );
      return;
    }

    // ── Pre-check: Detect if user made any edits ─────────────────────────────
    final hasNoEdits =
        removedWorkspaceItems.isEmpty &&
        scannedItems.every(
          (item) =>
              item.isFromExistingWorkspace &&
              item.quantity.value == item.originalQuantity,
        );

    if (hasNoEdits && isEditMode.value) {
      showToast('No changes detected in rental load-out.', isError: false);
      Get.back(result: false);
      return;
    }

    isSubmitting.value = true;

    try {
      final lines = <Map<String, dynamic>>[];
      final usedLineIds = <String>{};

      String generateClientLineId(String codeOrId) {
        final cleaned = codeOrId.isNotEmpty
            ? codeOrId.toLowerCase().replaceAll(RegExp(r'[^a-z0-9-]'), '-')
            : 'item';
        var candidate = 'card-$cleaned';
        if (candidate.length > 100) {
          candidate = candidate.substring(0, 100);
        }

        if (!usedLineIds.contains(candidate)) {
          usedLineIds.add(candidate);
          return candidate;
        }

        int suffix = 1;
        while (usedLineIds.contains('$candidate-$suffix')) {
          suffix++;
        }
        final finalId = '$candidate-$suffix';
        usedLineIds.add(finalId);
        return finalId;
      }

      clearErrors();
      final Map<String, ScannedItem> lineToItemMap = {};

      // 1. Scanned / updated items
      for (var item in scannedItems) {
        // In edit mode, skip unchanged items from the existing workspace.
        // As documented in the API specification:
        // "Send only the cards that the crew changed. Gear that is on the job and not in this array keeps its current quantity."
        if (isEditMode.value &&
            item.isFromExistingWorkspace &&
            item.quantity.value == item.originalQuantity) {
          continue;
        }

        final codeOrId = item.product.productCode.isNotEmpty
            ? item.product.productCode
            : item.product.id;

        if (item.kind == 'unit' && item.units.isNotEmpty) {
          for (var u in item.units) {
            final unitCodeOrId = u.unitCode.isNotEmpty ? u.unitCode : u.id;
            final lineId = generateClientLineId(unitCodeOrId);
            item.clientLineId = lineId;
            lineToItemMap[lineId] = item;
            lines.add({
              "kind": "unit",
              "clientLineId": lineId,
              "unitId": u.id,
              "quantity": 1,
            });
          }
        } else if (item.kind == 'box') {
          final boxUnitId =
              (item.units.isNotEmpty && item.units.first.id.isNotEmpty)
              ? item.units.first.id
              : item.product.id;
          final boxCodeOrId =
              (item.units.isNotEmpty && item.units.first.unitCode.isNotEmpty)
              ? item.units.first.unitCode
              : codeOrId;
          final lineId = generateClientLineId(boxCodeOrId);
          item.clientLineId = lineId;
          lineToItemMap[lineId] = item;
          lines.add({
            "kind": "box",
            "clientLineId": lineId,
            "boxUnitId": boxUnitId,
            "quantity": item.quantity.value,
          });
        } else {
          // product
          final lineId = generateClientLineId(codeOrId);
          item.clientLineId = lineId;
          lineToItemMap[lineId] = item;
          lines.add({
            "kind": "product",
            "clientLineId": lineId,
            "productId": item.product.id,
            "quantity": item.quantity.value,
          });
        }
      }

      // 2. Removed items (sending quantity 0 closes the line)
      for (var item in removedWorkspaceItems) {
        final codeOrId = item.product.productCode.isNotEmpty
            ? item.product.productCode
            : item.product.id;

        if (item.kind == 'unit' && item.units.isNotEmpty) {
          for (var u in item.units) {
            final unitCodeOrId = u.unitCode.isNotEmpty ? u.unitCode : u.id;
            final lineId = generateClientLineId(unitCodeOrId);
            lines.add({
              "kind": "unit",
              "clientLineId": lineId,
              "unitId": u.id,
              "quantity": 0,
            });
          }
        } else if (item.kind == 'box') {
          final boxUnitId =
              (item.units.isNotEmpty && item.units.first.id.isNotEmpty)
              ? item.units.first.id
              : item.product.id;
          final boxCodeOrId =
              (item.units.isNotEmpty && item.units.first.unitCode.isNotEmpty)
              ? item.units.first.unitCode
              : codeOrId;
          final lineId = generateClientLineId(boxCodeOrId);
          lines.add({
            "kind": "box",
            "clientLineId": lineId,
            "boxUnitId": boxUnitId,
            "quantity": 0,
          });
        } else {
          final lineId = generateClientLineId(codeOrId);
          lines.add({
            "kind": "product",
            "clientLineId": lineId,
            "productId": item.product.id,
            "quantity": 0,
          });
        }
      }

      if (lines.isEmpty) {
        showToast('No changes detected in rental load-out.', isError: false);
        isSubmitting.value = false;
        Get.back(result: false);
        return;
      }

      final body = {"idempotencyKey": const Uuid().v4(), "lines": lines};

      log('📤 Calling load-out API: $body');
      final response = await _api.call(
        endPoint: siteLoadOutUrl(site.id),
        method: Method.post,
        body: body,
        isShowToast: false,
      );

      final dataMap = response.data is Map
          ? Map<String, dynamic>.from(response.data)
          : <String, dynamic>{};
      final results = dataMap['results'] is List
          ? (dataMap['results'] as List)
          : [];

      final rejectedResults = results
          .where((r) => r is Map && r['kind'] == 'rejected')
          .toList();

      if (response.success && rejectedResults.isEmpty) {
        clearErrors();
        showToast(
          isEditMode.value
              ? 'Rental items updated successfully!'
              : 'Rental load-out committed successfully!',
          isError: false,
        );
        scannedItems.clear();
        removedWorkspaceItems.clear();

        if (Get.isRegistered<RentalsController>()) {
          Get.find<RentalsController>().fetchRentals(isRefresh: true);
        }
        if (Get.isRegistered<SitesController>()) {
          Get.find<SitesController>().fetchSites(isRefresh: true);
        }
        if (Get.isRegistered<HomeController>()) {
          Get.find<HomeController>().currentTabIndex.value = 1;
        }

        Get.back(result: true);
      } else {
        final topMsg =
            dataMap['message']?.toString() ??
            (response.message.isNotEmpty
                ? response.message
                : 'Nothing on this list could be saved. Review the errors below and try again.');

        submissionErrorMessage.value = topMsg;
        String? firstSpecificError;

        for (var r in results) {
          if (r is Map && r['kind'] == 'rejected') {
            final cId = r['clientLineId']?.toString();
            final errMap = r['error'] is Map
                ? Map<String, dynamic>.from(r['error'])
                : {};
            final msg = errMap['message']?.toString() ?? 'Item rejected';
            final tag =
                errMap['_tag']?.toString() ?? errMap['code']?.toString() ?? '';
            final reason = errMap['reason']?.toString() ?? '';

            // Extract site name:
            // 1. Primary: from error.site in response payload
            String? siteName;
            try {
              if (errMap['site'] is Map) {
                final siteMap = Map<String, dynamic>.from(errMap['site']);
                final name =
                    siteMap['name'] ?? siteMap['siteName'] ?? siteMap['title'];
                if (name != null && name.toString().trim().isNotEmpty) {
                  siteName = name.toString().trim();
                }
              } else if (errMap['site'] is String &&
                  errMap['site'].toString().trim().isNotEmpty) {
                siteName = errMap['site'].toString().trim();
              } else if (errMap['siteName'] != null &&
                  errMap['siteName'].toString().trim().isNotEmpty) {
                siteName = errMap['siteName'].toString().trim();
              }
            } catch (_) {}

            // 2. Fallback edge case: parse from error message ("assigned to <Site Name>")
            if (siteName == null || siteName.isEmpty) {
              try {
                final match = RegExp(
                  r'assigned to\s+([^.]+?)(?:\.|\s+Open\s+that|\s*$)',
                  caseSensitive: false,
                ).firstMatch(msg);
                if (match != null) {
                  var extracted = match.group(1)?.trim();
                  if (extracted != null && extracted.isNotEmpty) {
                    if ((extracted.startsWith("'") &&
                            extracted.endsWith("'")) ||
                        (extracted.startsWith('"') &&
                            extracted.endsWith('"'))) {
                      extracted = extracted
                          .substring(1, extracted.length - 1)
                          .trim();
                    }
                    if (extracted.isNotEmpty) {
                      siteName = extracted;
                    }
                  }
                }
              } catch (_) {}
            }

            if (cId != null) {
              lineErrors[cId] = msg;
            }

            final matchedItem = lineToItemMap[cId];
            if (matchedItem != null) {
              matchedItem.errorMessage.value = msg;
              matchedItem.errorCode.value = tag;
              matchedItem.errorSiteName.value = siteName;
            }

            bannerErrors.add({
              'lineId': cId ?? '',
              'message': msg,
              'tag': tag,
              'reason': reason,
              'siteName': siteName ?? '',
            });

            // Prioritize specific unavailability/stock messages over generic quantity errors
            if (tag == 'RentalItemsUnitUnavailable' ||
                tag == 'RentalItemsStockInsufficient' ||
                firstSpecificError == null) {
              firstSpecificError = msg;
            }
          } else if (r is Map && r['kind'] == 'accepted') {
            final cId = r['clientLineId']?.toString();
            final matchedItem = lineToItemMap[cId];
            if (matchedItem != null) {
              matchedItem.isFromExistingWorkspace = true;
              matchedItem.originalQuantity = matchedItem.quantity.value;
              matchedItem.errorMessage.value = null;
              matchedItem.errorCode.value = null;
              matchedItem.errorSiteName.value = null;
            }
          }
        }

        if (bannerErrors.isEmpty) {
          bannerErrors.add({
            'lineId': '',
            'message': topMsg,
            'tag': dataMap['code']?.toString() ?? 'LoadOutRejected',
            'reason': '',
          });
        }

        vibrateFnSound();
        showToast(firstSpecificError ?? topMsg, isError: true);
      }
    } catch (e) {
      log('Error submitting rental items: $e');
      showToast('Failed to update rental items: $e', isError: true);
    } finally {
      isSubmitting.value = false;
    }
  }
}
