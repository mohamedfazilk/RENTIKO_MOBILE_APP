import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../../../core/dialog/app_snackbar.dart';
import '../../../../../core/extensions/localization_extension.dart';
import '../../../../../core/extensions/margin_ext.dart';
import '../../../../../core/theme/colors.dart';
import '../../../../../shared/widgets/app_text.dart';
import '../../../../../shared/widgets/app_text_field.dart';
import 'package:rentiko/app/data/models/product_model.dart';
import 'package:rentiko/app/data/models/rental_workspace_model.dart';
import 'package:rentiko/app/presentation/controller/new_rental_controller.dart';

enum LoadOutActionType {
  add,
  updateQuantity,
  remove,
}

/// Shows a warning / confirmation dialog before sending load-out changes to the server API immediately.
Future<bool?> showLoadOutItemConfirmDialog({
  required BuildContext context,
  required NewRentalController ctrl,
  required LoadOutActionType action,
  ProductModel? product,
  ProductUnitModel? unit,
  String? scanKind,
  bool isBoxScan = false,
  List<RentalBoxContent>? contents,
  ScannedItem? item,
  int? newQuantity,
  int quantity = 1,
}) {
  HapticFeedback.lightImpact();

  // Reset any previous action error so it never bleeds into this dialog
  ctrl.lastActionError.value = null;

  final siteName = ctrl.selectedSite.value?.name ?? 'Site';
  final effectiveProduct = product ?? item?.product;
  final productName = effectiveProduct?.name ?? 'Product';
  final productCode = effectiveProduct?.productCode ?? '';
  final unitCode = unit?.unitCode ?? (item != null && item.units.isNotEmpty ? item.units.first.unitCode : '');
  final isBox = isBoxScan ||
      scanKind == 'box' ||
      scanKind == 'box_unit' ||
      scanKind == 'boxUnit' ||
      item?.kind == 'box' ||
      (effectiveProduct?.isBox ?? false);
  final kind = isBox
      ? 'box'
      : (scanKind ?? item?.kind ?? (unit != null ? 'unit' : 'product'));
  final isBulkProduct = (kind == 'product' || kind == 'bulk') && unit == null && !isBox;
  final maxStock = effectiveProduct?.maxAvailableStock ?? 999999;

  final initialQty = action == LoadOutActionType.updateQuantity
      ? (newQuantity ?? item?.quantity.value ?? 1)
      : quantity;
  final selectedQuantity = initialQty.clamp(1, maxStock > 0 ? maxStock : 1).obs;
  final qtyTextCtrl = TextEditingController(text: '${selectedQuantity.value}');

  final Color themeColor;
  final IconData iconData;
  final String titleText;
  final String confirmBtnText;

  switch (action) {
    case LoadOutActionType.add:
      themeColor = const Color(0xFF2563EB); // Blue
      iconData = Icons.add_shopping_cart_rounded;
      titleText = 'Confirm Load-Out Item';
      confirmBtnText = 'Confirm & Load Out';
      break;

    case LoadOutActionType.updateQuantity:
      themeColor = const Color(0xFF0284C7); // Cyan / Ocean Blue
      iconData = Icons.edit_note_rounded;
      titleText = 'Update Item Quantity';
      confirmBtnText = 'Confirm & Update';
      break;

    case LoadOutActionType.remove:
      themeColor = const Color(0xFFDC2626); // Red
      iconData = Icons.delete_outline_rounded;
      titleText = 'Remove From Load-Out';
      confirmBtnText = 'Confirm & Remove';
      break;
  }

  final isSubmitting = false.obs;
  // Fresh dialog error state: always start empty so previous errors never appear
  final dialogErrorMessage = Rx<String?>(null);
  final errorHeaderTitle = action == LoadOutActionType.remove
      ? 'Unable to remove item'
      : (action == LoadOutActionType.add
          ? 'Unable to load out item'
          : 'Unable to update item');

  return showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) {
      return Obx(() {
        final loading = isSubmitting.value;
        return PopScope(
          canPop: !loading,
          child: Dialog(
            backgroundColor: Colors.white,
            elevation: 10,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20.r),
            ),
            insetPadding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 24.h),
            child: Padding(
              padding: EdgeInsets.fromLTRB(20.w, 22.h, 20.w, 18.h),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header Icon Avatar
                  Container(
                    width: 56.w,
                    height: 56.w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: themeColor.withValues(alpha: 0.12),
                      border: Border.all(
                        color: themeColor.withValues(alpha: 0.3),
                        width: 1.5,
                      ),
                    ),
                    child: Center(
                      child: Icon(iconData, size: 28.w, color: themeColor),
                    ),
                  ),
                  14.hBox,

                  // Title
                  AppText(
                    titleText,
                    size: 17,
                    weight: FontWeight.w700,
                    family: context.fontBold,
                    color: AppColors.textH1,
                    align: TextAlign.center,
                  ),
                  6.hBox,

                  // Warning / Notice (Reactively updates with chosen quantity)
                  Obx(() {
                    final qty = selectedQuantity.value;
                    final String notice;
                    if (action == LoadOutActionType.add) {
                      notice = isBulkProduct
                          ? 'Load out $qty item${qty > 1 ? "s" : ""} to $siteName? It will be saved immediately to the server.'
                          : 'Are you sure you want to load out this item to $siteName? It will be saved immediately to the server.';
                    } else if (action == LoadOutActionType.updateQuantity) {
                      notice = 'Update quantity to $qty for $siteName? It will be updated immediately on the server.';
                    } else {
                      notice = 'Are you sure you want to remove this item from $siteName? It will be removed immediately from the server.';
                    }
                    return AppText(
                      notice,
                      size: 13,
                      color: AppColors.textCaption,
                      family: context.fontRegular,
                      align: TextAlign.center,
                    );
                  }),
                  16.hBox,

                  // Product Info Box
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(12.w),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          productName,
                          size: 14,
                          weight: FontWeight.w700,
                          family: context.fontBold,
                          color: AppColors.textH1,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        6.hBox,
                        Wrap(
                          spacing: 6.w,
                          runSpacing: 4.h,
                          children: [
                            if (unitCode.isNotEmpty)
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 6.w,
                                  vertical: 2.h,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(4.r),
                                  border: Border.all(color: const Color(0xFFCBD5E1)),
                                ),
                                child: Text(
                                  unitCode,
                                  style: TextStyle(
                                    fontSize: 10.sp,
                                    fontFamily: context.fontBold,
                                    color: AppColors.textH1,
                                  ),
                                ),
                              ),
                            if (productCode.isNotEmpty && productCode != unitCode)
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 6.w,
                                  vertical: 2.h,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(4.r),
                                  border: Border.all(color: const Color(0xFFE2E8F0)),
                                ),
                                child: Text(
                                  productCode,
                                  style: TextStyle(
                                    fontSize: 10.sp,
                                    color: AppColors.textCaption,
                                  ),
                                ),
                              ),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 6.w,
                                vertical: 2.h,
                              ),
                              decoration: BoxDecoration(
                                color: themeColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(4.r),
                              ),
                              child: Text(
                                kind.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 9.sp,
                                  fontWeight: FontWeight.w700,
                                  color: themeColor,
                                ),
                              ),
                            ),
                          ],
                        ),

                        // Quantity selection / stepper for updateQuantity
                        if (action == LoadOutActionType.updateQuantity && item != null) ...[
                          12.hBox,
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Quantity Update',
                                    style: TextStyle(
                                      fontSize: 12.sp,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textH2,
                                    ),
                                  ),
                                  2.hBox,
                                  Text(
                                    maxStock >= 999
                                        ? 'Current: ${item.quantity.value}'
                                        : 'Current: ${item.quantity.value}  ·  Max: $maxStock',
                                    style: TextStyle(
                                      fontSize: 11.sp,
                                      color: AppColors.textCaption,
                                    ),
                                  ),
                                ],
                              ),
                              if (isBulkProduct)
                                _buildQuantityStepper(
                                  selectedQuantity: selectedQuantity,
                                  qtyTextCtrl: qtyTextCtrl,
                                  maxStock: maxStock,
                                  themeColor: themeColor,
                                  onQuantityChanged: () {
                                    dialogErrorMessage.value = null;
                                  },
                                )
                              else
                                Text(
                                  '1 Unit',
                                  style: TextStyle(
                                    fontSize: 13.sp,
                                    fontWeight: FontWeight.w700,
                                    color: themeColor,
                                  ),
                                ),
                            ],
                          ),
                        ] else if (action == LoadOutActionType.add) ...[
                          12.hBox,
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isBulkProduct ? 'Quantity to Load' : 'Quantity: 1',
                                    style: TextStyle(
                                      fontSize: 12.sp,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textH2,
                                    ),
                                  ),
                                  if (effectiveProduct != null && maxStock < 999) ...[
                                    2.hBox,
                                    Text(
                                      'In Stock: $maxStock',
                                      style: TextStyle(
                                        fontSize: 11.sp,
                                        color: AppColors.textCaption,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (isBulkProduct)
                                _buildQuantityStepper(
                                  selectedQuantity: selectedQuantity,
                                  qtyTextCtrl: qtyTextCtrl,
                                  maxStock: maxStock,
                                  themeColor: themeColor,
                                  onQuantityChanged: () {
                                    dialogErrorMessage.value = null;
                                  },
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  14.hBox,

                  // Server Error Box (when operation is rejected or fails)
                  Obx(() {
                    final err = dialogErrorMessage.value;
                    if (err == null || err.trim().isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return Container(
                      width: double.infinity,
                      margin: EdgeInsets.only(bottom: 14.h),
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 10.h,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(
                          color: const Color(0xFFFECACA),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: EdgeInsets.only(top: 2.h),
                            child: Icon(
                              Icons.error_outline_rounded,
                              size: 18.w,
                              color: const Color(0xFFDC2626),
                            ),
                          ),
                          8.wBox,
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  errorHeaderTitle,
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFFB91C1C),
                                    fontFamily: context.fontBold,
                                  ),
                                ),
                                3.hBox,
                                Text(
                                  err,
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    color: const Color(0xFF991B1B),
                                    fontFamily: context.fontRegular,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }),

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 44.h,
                          child: OutlinedButton(
                            onPressed: loading
                                ? null
                                : () {
                                    ctrl.lastActionError.value = null;
                                    Navigator.of(ctx).pop(false);
                                  },
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Color(0xFFCBD5E1)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10.r),
                              ),
                              padding: EdgeInsets.zero,
                            ),
                            child: Text(
                              'Cancel',
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMuted,
                                fontFamily: context.fontSemiBold,
                              ),
                            ),
                          ),
                        ),
                      ),
                      12.wBox,
                      Expanded(
                        flex: 1,
                        child: SizedBox(
                          height: 44.h,
                          child: ElevatedButton(
                            onPressed: loading
                                ? null
                                : () async {
                                    dialogErrorMessage.value = null;
                                    isSubmitting.value = true;
                                    bool success = false;
                                    try {
                                      if (action == LoadOutActionType.add) {
                                        if (effectiveProduct != null) {
                                          success = await ctrl.loadOutSingleItem(
                                            product: effectiveProduct,
                                            unit: unit,
                                            scanKind: scanKind,
                                            isBoxScan: isBoxScan,
                                            contents: contents,
                                            quantity: selectedQuantity.value,
                                          );
                                        }
                                      } else if (action == LoadOutActionType.updateQuantity) {
                                        if (item != null) {
                                          success = await ctrl.updateItemQuantity(
                                            item,
                                            selectedQuantity.value,
                                          );
                                        }
                                      } else if (action == LoadOutActionType.remove) {
                                        if (item != null) {
                                          success = await ctrl.removeSingleItem(item);
                                        }
                                      }
                                      if (!success) {
                                        dialogErrorMessage.value = ctrl.lastActionError.value ??
                                            'Operation could not be completed. Please check and try again.';
                                      }
                                    } catch (e) {
                                      dialogErrorMessage.value = 'Error: $e';
                                    } finally {
                                      isSubmitting.value = false;
                                    }

                                    if (success && ctx.mounted) {
                                      Navigator.of(ctx).pop(true);
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: themeColor,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10.r),
                              ),
                              padding: EdgeInsets.zero,
                            ),
                            child: loading
                                ? SizedBox(
                                    width: 18.w,
                                    height: 18.w,
                                    child: const CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Obx(() {
                                    final qty = selectedQuantity.value;
                                    final label = action == LoadOutActionType.add
                                        ? (isBulkProduct ? 'Confirm & Load ($qty)' : 'Confirm & Load Out')
                                        : (action == LoadOutActionType.updateQuantity
                                            ? (isBulkProduct ? 'Confirm & Update ($qty)' : 'Confirm & Update')
                                            : confirmBtnText);
                                    return Text(
                                      label,
                                      style: TextStyle(
                                        fontSize: 13.sp,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                        fontFamily: context.fontBold,
                                      ),
                                    );
                                  }),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      });
    },
  );
}

Widget _buildQuantityStepper({
  required RxInt selectedQuantity,
  required TextEditingController qtyTextCtrl,
  required int maxStock,
  required Color themeColor,
  required VoidCallback onQuantityChanged,
}) {
  return Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8.r),
      border: Border.all(color: const Color(0xFFCBD5E1)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: () {
            if (selectedQuantity.value > 1) {
              onQuantityChanged();
              selectedQuantity.value--;
              qtyTextCtrl.text = '${selectedQuantity.value}';
            }
          },
          borderRadius: BorderRadius.horizontal(left: Radius.circular(8.r)),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
            child: Icon(Icons.remove, size: 16.w, color: themeColor),
          ),
        ),
        SizedBox(
          width: 38.w,
          child: AppTextField(
            controller: qtyTextCtrl,
            showBorder: false,
            isDense: true,
            margin: EdgeInsets.zero,
            contentPadding: EdgeInsets.zero,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
            ],
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w800,
              color: themeColor,
            ),
            onChanged: (val) {
              final parsed = int.tryParse(val);
              if (parsed != null && parsed >= 1) {
                final clamped = parsed.clamp(1, maxStock);
                selectedQuantity.value = clamped;
                onQuantityChanged();
              }
            },
            onFieldSubmitted: (val) {
              final parsed = int.tryParse(val);
              final valid = (parsed == null || parsed < 1) ? 1 : parsed.clamp(1, maxStock);
              selectedQuantity.value = valid;
              qtyTextCtrl.text = '$valid';
              onQuantityChanged();
            },
          ),
        ),
        InkWell(
          onTap: () {
            if (selectedQuantity.value < maxStock) {
              onQuantityChanged();
              selectedQuantity.value++;
              qtyTextCtrl.text = '${selectedQuantity.value}';
            } else {
              showToast('Max Stock: Only $maxStock available.', isError: true);
            }
          },
          borderRadius: BorderRadius.horizontal(right: Radius.circular(8.r)),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
            child: Icon(Icons.add, size: 16.w, color: themeColor),
          ),
        ),
      ],
    ),
  );
}
