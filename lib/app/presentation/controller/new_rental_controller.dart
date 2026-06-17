import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/dialog/app_snackbar.dart';
import '../../data/models/product_model.dart';
import '../../data/models/scan_result_model.dart';
import '../../data/services/api.dart';
import '../../data/services/urls.dart';

class ScannedItem {
  final ProductModel product;
  final RxInt quantity;
  final RxList<ProductUnitModel> units;

  ScannedItem({
    required this.product, 
    required int initialQuantity,
    List<ProductUnitModel>? initialUnits,
  })
    : quantity = initialQuantity.obs,
      units = (initialUnits ?? []).obs;
}

class NewRentalController extends GetxController {
  final Api _api = Api();

  // ── Form Keys & Controllers ───────────────────────────────────────────────
  final formKey = GlobalKey<FormState>();

  final customerNameController = TextEditingController();
  final companyController = TextEditingController();
  final mobileController = TextEditingController();
  final eventNameController = TextEditingController();
  final venueController = TextEditingController();

  final Rx<DateTime?> startDate = Rx<DateTime?>(null);
  final Rx<DateTime?> endDate = Rx<DateTime?>(null);

  // ── Scanned Products ──────────────────────────────────────────────────────
  final RxList<ScannedItem> scannedItems = <ScannedItem>[].obs;
  final RxBool isScanning = false.obs;

  @override
  void onClose() {
    customerNameController.dispose();
    companyController.dispose();
    mobileController.dispose();
    eventNameController.dispose();
    venueController.dispose();
    super.onClose();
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
        final result = ScanResultModel.fromJson(response.data);
        if (result.isValid && result.product != null) {
          _addProduct(result.product!, unit: result.unit);
        } else {
          showToast('This code is not a valid product or unit.', isError: true);
        }
      } catch (e, st) {
        print('Error processing scan: $e\n$st');
        showToast('Parse Error: $e', isError: true);
      }
    }
  }

  void _addProduct(ProductModel newProduct, {ProductUnitModel? unit}) {
    // Check if already in list
    final existingIndex = scannedItems.indexWhere(
      (item) => item.product.id == newProduct.id,
    );

    if (existingIndex >= 0) {
      final item = scannedItems[existingIndex];
      
      // Prevent adding the same specific unit twice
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
          showToast('Only ${newProduct.availableStockQuantity} available in stock.', isError: true);
        }
      }
    } else {
      if (newProduct.availableStockQuantity > 0) {
        scannedItems.add(ScannedItem(
          product: newProduct, 
          initialQuantity: 1,
          initialUnits: unit != null ? [unit] : null,
        ));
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
        showToast('Max Stock: Only ${item.product.availableStockQuantity} available.', isError: true);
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
      showToast('Quantity reduced to max available (${item.product.availableStockQuantity}).', isError: true);
    } else {
      item.quantity.value = parsed;
    }
  }

  void removeItem(int index) {
    scannedItems.removeAt(index);
  }

  // ── Validation & Submission ───────────────────────────────────────────────
  void validateAndContinue() {
    if (scannedItems.isEmpty) {
      showToast('Please scan at least one product.', isError: true);
      return;
    }

    if (!formKey.currentState!.validate()) {
      return;
    }

    if (startDate.value == null || endDate.value == null) {
      showToast('Please select both start and end dates.', isError: true);
      return;
    }

    // Proceed to next step (mock for now)
    showToast('Proceeding to step 2...', isError: false);
  }
}
