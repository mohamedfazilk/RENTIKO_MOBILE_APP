import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/dialog/app_snackbar.dart';
import '../../data/models/product_model.dart';
import '../../data/models/scan_result_model.dart';
import '../../data/models/site_model.dart';
import '../../data/services/api.dart';
import '../../data/services/urls.dart';

class ScannedItem {
  final ProductModel product;
  final RxInt quantity;
  final RxList<ProductUnitModel> units;
  final String kind; // 'product', 'unit', 'box'
  final bool isFromExistingWorkspace;
  final int originalQuantity;

  ScannedItem({
    required this.product,
    required int initialQuantity,
    List<ProductUnitModel>? initialUnits,
    this.kind = 'product',
    this.isFromExistingWorkspace = false,
    int? originalQuantity,
  }) : quantity = initialQuantity.obs,
       units = (initialUnits ?? []).obs,
       originalQuantity =
           originalQuantity ?? (isFromExistingWorkspace ? initialQuantity : 0);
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

  bool get hasNewItems =>
      scannedItems.any((item) => !item.isFromExistingWorkspace);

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

    try {
      final response = await _api.call(
        endPoint: siteRentalWorkspaceUrl(siteId),
        method: Method.get,
        isShowToast: false,
      );

      if (response.success && response.data != null) {
        final data = response.data is Map<String, dynamic> ? response.data : {};
        final atSite = data['atSite'];

        if (atSite is List && atSite.isNotEmpty) {
          isEditMode.value = true;
          scannedItems.clear();
          removedWorkspaceItems.clear();
          for (var raw in atSite) {
            if (raw is Map) {
              final map = Map<String, dynamic>.from(raw);
              final kind = map['kind']?.toString() ?? 'product';
              final pId = map['productId']?.toString() ?? '';
              final name = map['name']?.toString() ?? 'Item';
              final code = map['code']?.toString() ?? '';
              final qty = (map['quantity'] as num?)?.toInt() ?? 1;

              final unitsList = <ProductUnitModel>[];
              if (map['units'] is List) {
                for (var u in map['units']) {
                  if (u is Map) {
                    unitsList.add(
                      ProductUnitModel(
                        id: u['id']?.toString() ?? '',
                        productId: pId,
                        unitCode: u['code']?.toString() ?? '',
                        unitStatus: u['status']?.toString() ?? 'in_service',
                        custodyStatus: 'at_site',
                        purchasePrice: 0,
                        qrPayload: u['code']?.toString(),
                      ),
                    );
                  }
                }
              }

              final product = ProductModel(
                id: pId,
                tenantId: '',
                categoryId: '',
                name: name,
                purchasePrice: 0,
                dailyRentalPrice: 0,
                trackingMode: kind == 'unit_product'
                    ? 'individual'
                    : 'quantity',
                stockQuantity: qty > 10 ? qty : 50,
                productCode: code,
                isActive: true,
                isBox: kind == 'box',
                availableStockQuantity: qty > 10 ? qty : 50,
                qrPayload: code,
              );

              final normalizedKind = kind == 'unit_product' ? 'unit' : kind;
              final effectiveQty = unitsList.isNotEmpty
                  ? unitsList.length
                  : qty;

              scannedItems.add(
                ScannedItem(
                  product: product,
                  initialQuantity: effectiveQty,
                  initialUnits: unitsList,
                  kind: normalizedKind,
                  isFromExistingWorkspace: true,
                  originalQuantity: effectiveQty,
                ),
              );
            }
          }
        }
      }
    } catch (e) {
      log('Error loading workspace items: $e');
    }
  }

  // ── Scanning Logic ────────────────────────────────────────────────────────
  Future<void> handleScan(String payload) async {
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
          _addProduct(result.product!, unit: result.unit);
        } else {
          showToast('This code is not a valid product or unit.', isError: true);
        }
      } catch (e, st) {
        log('Error processing scan: $e\n$st');
        showToast('Parse Error: $e', isError: true);
      }
    }
  }

  void _addProduct(ProductModel newProduct, {ProductUnitModel? unit}) {
    final existingIndex = scannedItems.indexWhere(
      (item) => item.product.id == newProduct.id,
    );

    final kindStr = unit != null
        ? 'unit'
        : (newProduct.isBox ? 'box' : 'product');

    if (existingIndex >= 0) {
      final item = scannedItems[existingIndex];

      if (unit != null && item.units.any((u) => u.id == unit.id)) {
        if (!Get.isSnackbarOpen) {
          showToast('Unit ${unit.unitCode} is already added.', isError: true);
        }
        return;
      }

      if (item.quantity.value < newProduct.availableStockQuantity) {
        item.quantity.value++;
        if (unit != null) {
          item.units.add(unit);
        }
      } else {
        if (!Get.isSnackbarOpen) {
          showToast(
            'Only ${newProduct.availableStockQuantity} available in stock.',
            isError: true,
          );
        }
      }
    } else {
      if (newProduct.availableStockQuantity > 0) {
        scannedItems.add(
          ScannedItem(
            product: newProduct,
            initialQuantity: 1,
            initialUnits: unit != null ? [unit] : null,
            kind: kindStr,
          ),
        );
      } else {
        if (!Get.isSnackbarOpen) {
          showToast('This product is currently not available.', isError: true);
        }
      }
    }
  }

  // ── Quantity Controls ─────────────────────────────────────────────────────
  void incrementQty(int index) {
    final item = scannedItems[index];
    if (item.quantity.value < item.product.availableStockQuantity) {
      item.quantity.value++;
    } else {
      if (!Get.isSnackbarOpen) {
        showToast(
          'Max Stock: Only ${item.product.availableStockQuantity} available.',
          isError: true,
        );
      }
    }
  }

  void decrementQty(int index) {
    final item = scannedItems[index];
    if (item.quantity.value > 1) {
      item.quantity.value--;
    } else {
      removeItem(index);
    }
  }

  void updateQty(int index, String value) {
    final parsed = int.tryParse(value);
    if (parsed == null) return;

    final item = scannedItems[index];
    if (parsed < 1) {
      item.quantity.value = 1;
    } else if (parsed > item.product.availableStockQuantity) {
      item.quantity.value = item.product.availableStockQuantity;
      showToast(
        'Quantity reduced to max available (${item.product.availableStockQuantity}).',
        isError: true,
      );
    } else {
      item.quantity.value = parsed;
    }
  }

  // ── Remove Item ──────────────────────────────────────────────────────────
  Future<void> removeItem(int index) async {
    final item = scannedItems[index];
    if (item.isFromExistingWorkspace) {
      removedWorkspaceItems.add(item);
    }
    scannedItems.removeAt(index);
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

    isSubmitting.value = true;

    try {
      // 1. Prepare Remove Items (for remove-items API)
      final removeItemsList = <Map<String, dynamic>>[];

      // Fully removed items from existing workspace
      for (var item in removedWorkspaceItems) {
        final payloadCode = item.product.qrPayload ?? item.product.productCode;
        if (item.kind == 'unit') {
          if (item.units.isNotEmpty) {
            for (var u in item.units) {
              removeItemsList.add({
                "kind": "unit",
                "payload": u.qrPayload ?? u.unitCode,
                "unitId": u.id,
              });
            }
          } else {
            removeItemsList.add({
              "kind": "unit",
              "payload": payloadCode,
              "productId": item.product.id,
            });
          }
        } else if (item.kind == 'box') {
          removeItemsList.add({
            "kind": "box",
            "payload": payloadCode,
            "boxId": item.product.id,
          });
        } else {
          removeItemsList.add({
            "kind": "product",
            "payload": payloadCode,
            "productId": item.product.id,
            "quantity": item.originalQuantity,
          });
        }
      }

      // Quantity reductions for items staying in scannedItems
      for (var item in scannedItems) {
        if (item.isFromExistingWorkspace) {
          final payloadCode =
              item.product.qrPayload ?? item.product.productCode;
          if (item.quantity.value < item.originalQuantity) {
            final deltaRemoved = item.originalQuantity - item.quantity.value;
            if (item.kind == 'product') {
              removeItemsList.add({
                "kind": "product",
                "payload": payloadCode,
                "productId": item.product.id,
                "quantity": deltaRemoved,
              });
            }
          }
        }
      }

      // 2. Prepare Add Lines (for load-out API)
      final addLines = <Map<String, dynamic>>[];

      // Newly scanned items (not from existing workspace)
      for (var item in scannedItems) {
        final payloadCode = item.product.qrPayload ?? item.product.productCode;
        if (!item.isFromExistingWorkspace) {
          if (item.kind == 'unit') {
            if (item.units.isNotEmpty) {
              for (var u in item.units) {
                addLines.add({
                  "kind": "unit",
                  "payload": u.qrPayload ?? u.unitCode,
                });
              }
            } else {
              addLines.add({"kind": "unit", "payload": payloadCode});
            }
          } else if (item.kind == 'box') {
            addLines.add({"kind": "box", "payload": payloadCode});
          } else {
            addLines.add({
              "kind": "product",
              "payload": payloadCode,
              "quantity": item.quantity.value,
            });
          }
        } else {
          // Quantity increases for items in existing workspace
          if (item.quantity.value > item.originalQuantity) {
            final deltaAdded = item.quantity.value - item.originalQuantity;
            if (item.kind == 'product') {
              addLines.add({
                "kind": "product",
                "payload": payloadCode,
                "quantity": deltaAdded,
              });
            }
          }
        }
      }

      bool removeSuccess = true;
      bool addSuccess = true;

      // Execute remove-items API if there are items/quantities to remove
      if (removeItemsList.isNotEmpty) {
        final removeBody = {
          "idempotencyKey": site.id,
          "items": removeItemsList,
        };
        log('📤 Calling remove-items API: $removeBody');
        final removeResponse = await _api.call(
          endPoint: siteRemoveItemsUrl(site.id),
          method: Method.post,
          body: removeBody,
          isShowToast: true,
        );
        removeSuccess = removeResponse.success;
      }

      // Execute load-out API if there are new items/quantities to add
      if (removeSuccess && addLines.isNotEmpty) {
        final addBody = {"idempotencyKey": site.id, "lines": addLines};
        log('📤 Calling load-out API: $addBody');
        final addResponse = await _api.call(
          endPoint: siteLoadOutUrl(site.id),
          method: Method.post,
          body: addBody,
          isShowToast: true,
        );
        addSuccess = addResponse.success;
      }

      if (removeSuccess && addSuccess) {
        if (removeItemsList.isEmpty && addLines.isEmpty) {
          showToast('No changes were made.');
        } else if (addLines.isNotEmpty) {
          showToast('Rental load-out committed successfully!');
        } else {
          showToast('Rental items updated successfully!');
        }
        scannedItems.clear();
        removedWorkspaceItems.clear();
        Get.back();
      }
    } catch (e) {
      log('Error submitting rental items: $e');
      showToast('Failed to update rental items: $e', isError: true);
    } finally {
      isSubmitting.value = false;
    }
  }
}
