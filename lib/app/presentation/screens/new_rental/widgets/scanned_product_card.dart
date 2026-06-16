import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../../../core/extensions/localization_extension.dart';
import '../../../../../core/extensions/margin_ext.dart';
import '../../../../../core/theme/colors.dart';
import '../../../../../core/dialog/app_snackbar.dart';
import '../../../../../shared/widgets/app_text.dart';
import '../../../controller/new_rental_controller.dart';

class ScannedProductCard extends StatelessWidget {
  final ScannedItem item;
  final int index;
  final NewRentalController ctrl;

  const ScannedProductCard({
    super.key,
    required this.item,
    required this.index,
    required this.ctrl,
  });

  @override
  Widget build(BuildContext context) {
    // Generate a unique controller for the textfield to sync with RxInt
    final txtCtrl = TextEditingController(text: item.quantity.value.toString());

    return Dismissible(
      key: ValueKey(item.product.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => ctrl.removeItem(index),
      background: Container(
        margin: EdgeInsets.only(bottom: 12.h),
        padding: EdgeInsets.only(right: 20.w),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: Colors.red.shade100),
        ),
        child: Icon(Icons.delete_outline_rounded, color: Colors.red.shade400),
      ),
      child: Container(
        margin: EdgeInsets.only(bottom: 12.h),
        padding: EdgeInsets.all(12.r),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            // Emoji Container
            Container(
              width: 48.w,
              height: 48.w,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Center(
                child: Text(
                  item.product.emoji,
                  style: TextStyle(fontSize: 24.sp),
                ),
              ),
            ),
            12.wBox,
            // Product Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    item.product.name,
                    size: 14,
                    weight: FontWeight.w700,
                    family: context.fontBold,
                    color: AppColors.textH1,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  4.hBox,
                  AppText(
                    item.product.productCode,
                    size: 11,
                    color: AppColors.textCaption,
                    family: context.fontRegular,
                  ),
                ],
              ),
            ),
            12.wBox,
            // Controls
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Row(
                children: [
                  _buildActionBtn(
                    icon: Icons.remove,
                    color: AppColors.primary,
                    onTap: () => ctrl.decrementQty(index),
                  ),
                  8.wBox,
                  SizedBox(
                    width: 36.w,
                    child: Obx(() {
                      // Only update text controller if the value fundamentally changed from outside
                      final currentQty = item.quantity.value;
                      if (int.tryParse(txtCtrl.text) != currentQty && txtCtrl.text.isNotEmpty) {
                        txtCtrl.text = currentQty.toString();
                      }
                      
                      return TextField(
                        controller: txtCtrl,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontFamily: context.fontBold,
                          color: AppColors.textH1,
                          fontWeight: FontWeight.w700,
                        ),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                        onChanged: (val) {
                          final parsed = int.tryParse(val);
                          if (parsed != null) {
                            if (parsed > item.product.availableStockQuantity) {
                              txtCtrl.text = item.product.availableStockQuantity.toString();
                              txtCtrl.selection = TextSelection.fromPosition(TextPosition(offset: txtCtrl.text.length));
                              item.quantity.value = item.product.availableStockQuantity;
                              if (!Get.isSnackbarOpen) {
                                showToast('Max Stock: Only ${item.product.availableStockQuantity} available.', isError: true);
                              }
                            } else if (parsed >= 1) {
                              item.quantity.value = parsed;
                            }
                          }
                        },
                        onSubmitted: (val) {
                          if (val.isEmpty || int.parse(val) < 1) {
                            txtCtrl.text = '1';
                            item.quantity.value = 1;
                          }
                        },
                        onTapOutside: (_) {
                          FocusManager.instance.primaryFocus?.unfocus();
                          if (txtCtrl.text.isEmpty || int.parse(txtCtrl.text) < 1) {
                            txtCtrl.text = '1';
                            item.quantity.value = 1;
                          }
                        },
                      );
                    }),
                  ),
                  8.wBox,
                  _buildActionBtn(
                    icon: Icons.add,
                    color: AppColors.primary,
                    onTap: () => ctrl.incrementQty(index),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionBtn({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28.w,
        height: 28.w,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(6.r),
        ),
        child: Icon(icon, size: 16.w, color: color),
      ),
    );
  }
}
