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
import 'load_out_confirm_dialog.dart';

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
    _txtCtrl = TextEditingController(
      text: widget.item.quantity.value.toString(),
    );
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

    final childCard = Obx(() {
      final hasErr = item.errorMessage.value != null &&
          item.errorMessage.value!.trim().isNotEmpty;
      return Container(
        margin: EdgeInsets.only(bottom: 12.h),
        padding: EdgeInsets.all(12.r),
        decoration: BoxDecoration(
          color: hasErr ? const Color(0xFFFFF5F5) : Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: hasErr ? const Color(0xFFEF4444) : AppColors.divider,
            width: hasErr ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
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
                        color: AppColors.badgePopular,
                        family: context.fontBold,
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
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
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
                    child: Obx(() {
                      final isUpdating = item.isUpdating.value;
                      return Row(
                        children: [
                          _buildActionBtn(
                            icon: Icons.remove,
                            color: AppColors.primary,
                            isLoading: isUpdating,
                            onTap: () async {
                              if (isUpdating) return;
                              if (item.quantity.value > 1) {
                                await ctrl.updateItemQuantity(
                                  item,
                                  item.quantity.value - 1,
                                );
                              } else {
                                showLoadOutItemConfirmDialog(
                                  context: context,
                                  ctrl: ctrl,
                                  action: LoadOutActionType.remove,
                                  item: item,
                                );
                              }
                            },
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
                                enabled: !isUpdating,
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
                                onSubmitted: (val) async {
                                  final parsed = int.tryParse(val);
                                  if (parsed != null && parsed != item.quantity.value && parsed >= 1) {
                                    final maxAvailable = item.product.maxAvailableStock;
                                    final targetQty = parsed > maxAvailable ? maxAvailable : parsed;
                                    await ctrl.updateItemQuantity(
                                      item,
                                      targetQty,
                                    );
                                  } else {
                                    _txtCtrl.text = item.quantity.value.toString();
                                  }
                                },
                              );
                            }),
                          ),
                          4.wBox,
                          _buildActionBtn(
                            icon: Icons.add,
                            color: AppColors.primary,
                            isLoading: isUpdating,
                            onTap: () async {
                              if (isUpdating) return;
                              final maxAvailable = item.product.maxAvailableStock;
                              if (item.quantity.value < maxAvailable) {
                                await ctrl.updateItemQuantity(
                                  item,
                                  item.quantity.value + 1,
                                );
                              } else {
                                showToast('Max Stock: Only $maxAvailable available.', isError: true);
                              }
                            },
                          ),
                        ],
                      );
                    }),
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
      if (item.contents.isNotEmpty) ...[
        8.hBox,
        const Divider(height: 1, color: Color(0xFFF1F5F9)),
        InkWell(
          onTap: () => item.showContents.toggle(),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 8.h),
            child: Row(
              children: [
                Obx(
                  () => Icon(
                    item.showContents.value
                        ? Icons.keyboard_arrow_down_rounded
                        : Icons.keyboard_arrow_right_rounded,
                    size: 18.sp,
                    color: const Color(0xFF2563EB),
                  ),
                ),
                4.wBox,
                Text(
                  'Contents (${item.contents.length})',
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF2563EB),
                  ),
                ),
              ],
            ),
          ),
        ),
        Obx(() {
          if (!item.showContents.value) return const SizedBox.shrink();
          return Container(
            padding: EdgeInsets.only(bottom: 6.h),
            child: Column(
              children: item.contents.map((c) {
                return Padding(
                  padding: EdgeInsets.symmetric(vertical: 4.h),
                  child: Row(
                    children: [
                      Container(
                        width: 6.w,
                        height: 6.w,
                        decoration: const BoxDecoration(
                          color: Color(0xFF94A3B8),
                          shape: BoxShape.circle,
                        ),
                      ),
                      8.wBox,
                      Expanded(
                        child: Text(
                          c.name,
                          style: TextStyle(
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textH2,
                          ),
                        ),
                      ),
                      if (c.code.isNotEmpty) ...[
                        Text(
                          c.code,
                          style: TextStyle(
                            fontSize: 10.sp,
                            color: AppColors.textCaption,
                          ),
                        ),
                        8.wBox,
                      ],
                      Text(
                        'Qty: ${c.quantity}',
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          );
        }),
      ],
      if (hasErr) ...[
        8.hBox,
        Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
          decoration: BoxDecoration(
            color: const Color(0xFFFEE2E2),
            borderRadius: BorderRadius.circular(8.r),
            border: Border.all(color: const Color(0xFFFECACA)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(top: 1.h),
                child: Icon(
                  Icons.error_outline_rounded,
                  size: 14.w,
                  color: const Color(0xFFDC2626),
                ),
              ),
              6.wBox,
              Expanded(
                child: _buildErrorMessage(item),
              ),
            ],
          ),
        ),
      ],
    ],
  ),
);
});

    return Obx(() {
      if (ctrl.isReadOnly.value) {
        return childCard;
      }
      return Dismissible(
        key: ValueKey(cardKey),
        direction: DismissDirection.endToStart,
        confirmDismiss: (direction) async {
          await showLoadOutItemConfirmDialog(
            context: context,
            ctrl: ctrl,
            action: LoadOutActionType.remove,
            item: item,
          );
          return false;
        },
        background: Container(
          margin: EdgeInsets.only(bottom: 12.h),
          padding: EdgeInsets.symmetric(horizontal: 20.w),
          alignment: Alignment.centerRight,
          decoration: BoxDecoration(
            color: const Color(0xFFFEE2E2),
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: const Color(0xFFFECACA)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Icon(
                Icons.delete_outline_rounded,
                color: const Color(0xFFDC2626),
                size: 22.w,
              ),
              6.wBox,
              Text(
                'Remove',
                style: TextStyle(
                  color: const Color(0xFFDC2626),
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                  fontFamily: context.fontBold,
                ),
              ),
            ],
          ),
        ),
        child: childCard,
      );
    });
  }

  // ignore: unused_element
  Future<bool?> _showDeleteConfirmDialog(
    BuildContext context,
    ScannedItem item,
  ) {
    return showLoadOutItemConfirmDialog(
      context: context,
      ctrl: widget.ctrl,
      action: LoadOutActionType.remove,
      item: item,
    );
  }

  // ignore: unused_element
  Future<bool?> _showLegacyDeleteConfirmDialog(
    BuildContext context,
    ScannedItem item,
  ) {
    HapticFeedback.lightImpact();

    final unitCodeStr = (item.kind == 'unit' && item.units.isNotEmpty)
        ? item.units.first.unitCode
        : '';
    final displayCode = unitCodeStr.isNotEmpty
        ? (item.product.productCode.isNotEmpty &&
                  item.product.productCode != unitCodeStr
              ? '$unitCodeStr  ${item.product.productCode}'
              : unitCodeStr)
        : item.product.productCode;

    final isUnit = item.kind == 'unit' || item.kind == 'unit_product';
    final fallbackIcon = isUnit
        ? Icons.sell_outlined
        : Icons.inventory_2_outlined;

    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.white,
          elevation: 10,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20.r),
          ),
          insetPadding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 24.h),
          child: Padding(
            padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 20.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top Warning Icon Avatar
                Container(
                  width: 58.w,
                  height: 58.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFFEE2E2),
                    border: Border.all(
                      color: const Color(0xFFFECACA),
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.delete_outline_rounded,
                      size: 28.w,
                      color: const Color(0xFFDC2626),
                    ),
                  ),
                ),
                16.hBox,

                // Title
                Text(
                  'Remove Product?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textH1,
                    fontFamily: context.fontBold,
                  ),
                ),
                8.hBox,

                // Description
                Text(
                  'Are you sure you want to remove this item from the load-out list?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.sp,
                    color: AppColors.textMuted,
                    height: 1.4,
                    fontFamily: context.fontRegular,
                  ),
                ),
                16.hBox,

                // Product Preview Card
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42.w,
                        height: 42.w,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8.r),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8.r),
                          child:
                              (item.product.imageUrl != null &&
                                  item.product.imageUrl!.trim().isNotEmpty)
                              ? CachedNetworkImage(
                                  imageUrl: item.product.imageUrl!.trim(),
                                  fit: BoxFit.cover,
                                  placeholder: (_, __) => Center(
                                    child: SizedBox(
                                      width: 14.w,
                                      height: 14.w,
                                      child: const CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                  errorWidget: (_, __, ___) => Icon(
                                    fallbackIcon,
                                    size: 20.w,
                                    color: AppColors.textCaption,
                                  ),
                                )
                              : Icon(
                                  fallbackIcon,
                                  size: 20.w,
                                  color: AppColors.textCaption,
                                ),
                        ),
                      ),
                      10.wBox,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.product.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textH1,
                                fontFamily: context.fontBold,
                              ),
                            ),
                            4.hBox,
                            Row(
                              children: [
                                if (displayCode.isNotEmpty)
                                  Flexible(
                                    child: Text(
                                      displayCode,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.sp,
                                        color: AppColors.textCaption,
                                        fontFamily: context.fontRegular,
                                      ),
                                    ),
                                  ),
                                if (displayCode.isNotEmpty) 6.wBox,
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 6.w,
                                    vertical: 2.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(4.r),
                                    border: Border.all(
                                      color: const Color(0xFFCBD5E1),
                                    ),
                                  ),
                                  child: Text(
                                    item.kind == 'box'
                                        ? '${item.quantity.value} Box'
                                        : (item.kind == 'unit'
                                              ? '${item.quantity.value} Unit'
                                              : 'Qty: ${item.quantity.value}'),
                                    style: TextStyle(
                                      fontSize: 10.sp,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textH2,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                20.hBox,

                // Action Buttons (Responsive: Row with Expanded buttons)
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 44.h,
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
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
                      child: SizedBox(
                        height: 44.h,
                        child: ElevatedButton(
                          onPressed: () => Navigator.of(ctx).pop(true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFDC2626),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                            padding: EdgeInsets.zero,
                          ),
                          child: Text(
                            'Remove',
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              fontFamily: context.fontBold,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildActionBtn({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    bool isLoading = false,
  }) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        width: 28.w,
        height: 28.w,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(6.r),
        ),
        child: isLoading
            ? Center(
                child: SizedBox(
                  width: 12.w,
                  height: 12.w,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.5,
                    color: color,
                  ),
                ),
              )
            : Icon(icon, size: 16.w, color: color),
      ),
    );
  }

  Widget _buildErrorMessage(ScannedItem item) {
    final msg = item.errorMessage.value?.trim() ?? '';
    if (msg.isEmpty) return const SizedBox.shrink();

    // 1. Primary: from item.errorSiteName (API response site.name)
    String? siteName = item.errorSiteName.value?.trim();

    // 2. Fallback edgecase: extract from message if siteName is missing ("assigned to <Site Name>")
    if (siteName == null || siteName.isEmpty) {
      try {
        final match = RegExp(
          r'assigned to\s+([^.]+?)(?:\.|\s+Open\s+that|\s*$)',
          caseSensitive: false,
        ).firstMatch(msg);
        if (match != null) {
          var extracted = match.group(1)?.trim();
          if (extracted != null && extracted.isNotEmpty) {
            if ((extracted.startsWith("'") && extracted.endsWith("'")) ||
                (extracted.startsWith('"') && extracted.endsWith('"'))) {
              extracted =
                  extracted.substring(1, extracted.length - 1).trim();
            }
            if (extracted.isNotEmpty) {
              siteName = extracted;
            }
          }
        }
      } catch (_) {}
    }

    final defaultStyle = TextStyle(
      fontSize: 11.sp,
      fontWeight: FontWeight.w600,
      color: const Color(0xFFDC2626),
      height: 1.35,
    );

    if (siteName == null || siteName.isEmpty) {
      return Text(msg, style: defaultStyle);
    }

    try {
      final pattern = RegExp(RegExp.escape(siteName), caseSensitive: false);
      final matches = pattern.allMatches(msg);

      if (matches.isEmpty) {
        return Text(msg, style: defaultStyle);
      }

      final spans = <InlineSpan>[];
      int lastIndex = 0;
      for (final m in matches) {
        if (m.start > lastIndex) {
          spans.add(TextSpan(text: msg.substring(lastIndex, m.start)));
        }
        spans.add(
          TextSpan(
            text: msg.substring(m.start, m.end),
            style: TextStyle(
              fontSize: 11.sp,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryDark, // Deep Blue (0xFF1E40AF) highlight
            ),
          ),
        );
        lastIndex = m.end;
      }
      if (lastIndex < msg.length) {
        spans.add(TextSpan(text: msg.substring(lastIndex)));
      }

      return RichText(
        text: TextSpan(
          style: defaultStyle,
          children: spans,
        ),
      );
    } catch (_) {
      return Text(msg, style: defaultStyle);
    }
  }
}
