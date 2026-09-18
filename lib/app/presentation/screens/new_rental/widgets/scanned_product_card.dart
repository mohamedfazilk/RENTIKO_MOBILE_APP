import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../../core/extensions/localization_extension.dart';
import '../../../../../core/extensions/margin_ext.dart';
import '../../../../../core/theme/colors.dart';
import '../../../../../core/dialog/app_snackbar.dart';
import '../../../../../shared/widgets/app_text.dart';
import '../../../controller/new_rental_controller.dart';

class ScannedProductCard extends StatefulWidget {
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
  State<ScannedProductCard> createState() => _ScannedProductCardState();
}

class _ScannedProductCardState extends State<ScannedProductCard> {
  late final TextEditingController _txtCtrl;

  @override
  void initState() {
    super.initState();
    _txtCtrl =
        TextEditingController(text: widget.item.quantity.value.toString());
  }

  @override
  void didUpdateWidget(covariant ScannedProductCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.uniqueId != widget.item.uniqueId ||
        oldWidget.item.quantity.value != widget.item.quantity.value) {
      _txtCtrl.text = widget.item.quantity.value.toString();
    }
  }

  @override
  void dispose() {
    _txtCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final ctrl = widget.ctrl;

    final unitCodeStr = (item.kind == 'unit' && item.units.isNotEmpty)
        ? item.units.first.unitCode
        : '';
    final displayCode = unitCodeStr.isNotEmpty
        ? (item.product.productCode.isNotEmpty &&
                  item.product.productCode != unitCodeStr
              ? '$unitCodeStr  ${item.product.productCode}'
              : unitCodeStr)
        : item.product.productCode;

    final cardKey = item.uniqueId;

    final isUnit = item.kind == 'unit' || item.kind == 'unit_product';
    final fallbackIcon = isUnit
        ? Icons.sell_outlined
        : Icons.inventory_2_outlined;

    final childCard = Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          // Image / Icon Container
          Container(
            width: 48.w,
            height: 48.w,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12.r),
              child:
                  (item.product.imageUrl != null &&
                      item.product.imageUrl!.trim().isNotEmpty)
                  ? CachedNetworkImage(
                      imageUrl: item.product.imageUrl!.trim(),
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Center(
                        child: SizedBox(
                          width: 16.w,
                          height: 16.w,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      errorWidget: (context, url, error) => Center(
                        child: Icon(
                          fallbackIcon,
                          size: 22.w,
                          color: AppColors.textCaption,
                        ),
                      ),
                    )
                  : Center(
                      child: Icon(
                        fallbackIcon,
                        size: 22.w,
                        color: AppColors.textCaption,
                      ),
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
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: AppText(
                        displayCode,
                        size: 11,
                        color: AppColors.textCaption,
                        family: context.fontRegular,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    4.wBox,
                    Builder(
                      builder: (_) {
                        final isBox = item.kind == 'box';
                        final isUnit = item.kind == 'unit';
                        final badgeBg = isBox
                            ? const Color(0xFFF3E8FF)
                            : (isUnit
                                  ? const Color(0xFFEFF6FF)
                                  : const Color(0xFFF1F5F9));
                        final badgeFg = isBox
                            ? const Color(0xFF7C3AED)
                            : (isUnit
                                  ? const Color(0xFF2563EB)
                                  : const Color(0xFF475569));

                        return Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6.w,
                            vertical: 2.h,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(6.r),
                          ),
                          child: Text(
                            item.kind.toUpperCase(),
                            style: TextStyle(
                              fontSize: 9.sp,
                              fontWeight: FontWeight.w700,
                              color: badgeFg,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          10.wBox,

          // Controls (Quantity +/- or single unit/box indicator with Delete button)
          Obx(() {
            if (ctrl.isReadOnly.value) {
              return Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 10.w,
                  vertical: 6.h,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Text(
                  item.kind == 'box'
                      ? '${item.quantity.value} Box'
                      : (item.kind == 'unit'
                            ? '${item.quantity.value} Unit'
                            : '${item.quantity.value}'),
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textH2,
                  ),
                ),
              );
            }

            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (item.kind == 'product')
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
                          onTap: () => ctrl.decrementQty(item),
                        ),
                        4.wBox,
                        SizedBox(
                          width: 32.w,
                          child: Obx(() {
                            final currentQty = item.quantity.value;
                            if (int.tryParse(_txtCtrl.text) != currentQty &&
                                _txtCtrl.text.isNotEmpty) {
                              _txtCtrl.text = currentQty.toString();
                            }

                            return TextField(
                              controller: _txtCtrl,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              onTapOutside: (_) =>
                                  FocusManager.instance.primaryFocus?.unfocus(),
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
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
                                  final maxAvailable =
                                      item.product.maxAvailableStock;
                                  if (parsed > maxAvailable) {
                                    _txtCtrl.text = maxAvailable.toString();
                                    _txtCtrl
                                        .selection = TextSelection.fromPosition(
                                      TextPosition(
                                        offset: _txtCtrl.text.length,
                                      ),
                                    );
                                    item.quantity.value = maxAvailable;
                                    if (!Get.isSnackbarOpen) {
                                      showToast(
                                        'Max Stock: Only $maxAvailable available.',
                                        isError: true,
                                      );
                                    }
                                  } else if (parsed >= 1) {
                                    item.quantity.value = parsed;
                                  }
                                }
                              },
                            );
                          }),
                        ),
                        4.wBox,
                        _buildActionBtn(
                          icon: Icons.add,
                          color: AppColors.primary,
                          onTap: () => ctrl.incrementQty(item),
                        ),
                      ],
                    ),
                  )
                else
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 6.h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8.r),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Text(
                      item.kind == 'box'
                          ? '${item.quantity.value} Box'
                          : '${item.quantity.value} Unit',
                      style: TextStyle(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textH2,
                      ),
                    ),
                  ),
              ],
            );
          }),
        ],
      ),
    );

    return Obx(() {
      if (ctrl.isReadOnly.value) {
        return childCard;
      }
      return Dismissible(
        key: ValueKey(cardKey),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => ctrl.removeItem(item),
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
        child: childCard,
      );
    });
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
