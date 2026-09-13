import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:rentiko/app/presentation/controller/verification_controller.dart';
import 'package:rentiko/core/dialog/app_snackbar.dart';
import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'package:rentiko/core/theme/colors.dart';

// ── Search & Scan Bar for Verification Pages ──────────────────────────────────
class VerificationScanSearchBar extends StatelessWidget {
  const VerificationScanSearchBar({super.key, required this.ctrl});

  final VerificationController ctrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Search Input & Action Buttons ──────────────────────────────────
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 42.h,
                  child: TextField(
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    controller: ctrl.searchCtrl,
                    onChanged: (v) {
                      ctrl.searchQuery.value = v;
                      ctrl.highlightedItemId.value = '';
                    },
                    onSubmitted: (v) {
                      if (v.trim().isNotEmpty) {
                        _handleScannedResult(context, ctrl, v.trim());
                      }
                    },
                    style: TextStyle(
                      fontSize: 13.sp,
                      color: AppColors.textH1,
                      fontFamily: context.fontMedium,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search or scan product / code...',
                      hintStyle: TextStyle(
                        fontSize: 12.sp,
                        color: AppColors.textCaption,
                        fontFamily: context.fontRegular,
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: 20.w,
                        color: AppColors.textMuted,
                      ),
                      suffixIcon: Obx(() {
                        if (ctrl.searchQuery.value.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return IconButton(
                          icon: Icon(
                            Icons.close_rounded,
                            size: 18.w,
                            color: AppColors.textMuted,
                          ),
                          onPressed: () => ctrl.clearSearch(),
                        );
                      }),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 0,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10.r),
                        borderSide: const BorderSide(color: AppColors.divider),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10.r),
                        borderSide: const BorderSide(color: AppColors.divider),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10.r),
                        borderSide: const BorderSide(
                          color: AppColors.primary,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              8.wBox,

              // ── Scan Barcode / QR Button ────────────────────────────────────
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => showVerificationScannerSheet(context, ctrl),
                  borderRadius: BorderRadius.circular(10.r),
                  child: Container(
                    width: 42.w,
                    height: 42.h,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(10.r),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.28),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Obx(() {
                      if (ctrl.isScanning.value) {
                        return Center(
                          child: SizedBox(
                            width: 18.w,
                            height: 18.w,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          ),
                        );
                      }
                      return Icon(
                        Icons.qr_code_scanner_rounded,
                        color: Colors.white,
                        size: 20.w,
                      );
                    }),
                  ),
                ),
              ),
            ],
          ),

          // ── Status Filter Chips Row ───────────────────────────────────────
          10.hBox,
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Obx(() {
              final active = ctrl.statusFilter.value;
              final total = ctrl.verdicts.length + ctrl.issueVerdicts.length;
              final okCount = ctrl.okCount;
              final dmgCount = ctrl.damagedCount;
              final missCount = ctrl.missingCount;
              final pendingCount = (total - (okCount + dmgCount + missCount))
                  .clamp(0, total);

              return Row(
                children: [
                  _StatusFilterChip(
                    label: 'All ($total)',
                    isSelected: active == 'all',
                    onTap: () => ctrl.statusFilter.value = 'all',
                  ),
                  6.wBox,
                  _StatusFilterChip(
                    label: 'Pending ($pendingCount)',
                    isSelected: active == 'pending',
                    activeColor: const Color(0xFF64748B),
                    onTap: () => ctrl.statusFilter.value = 'pending',
                  ),
                  6.wBox,
                  _StatusFilterChip(
                    label: 'OK ($okCount)',
                    isSelected: active == 'ok',
                    activeColor: const Color(0xFF10B981),
                    onTap: () => ctrl.statusFilter.value = 'ok',
                  ),
                  6.wBox,
                  _StatusFilterChip(
                    label: 'Damaged ($dmgCount)',
                    isSelected: active == 'damaged',
                    activeColor: const Color(0xFFF59E0B),
                    onTap: () => ctrl.statusFilter.value = 'damaged',
                  ),
                  6.wBox,
                  _StatusFilterChip(
                    label: 'Missing ($missCount)',
                    isSelected: active == 'missing',
                    activeColor: const Color(0xFFEF4444),
                    onTap: () => ctrl.statusFilter.value = 'missing',
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}

// ── Filter Chip ───────────────────────────────────────────────────────────────
class _StatusFilterChip extends StatelessWidget {
  const _StatusFilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.activeColor,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Color? activeColor;

  @override
  Widget build(BuildContext context) {
    final col = activeColor ?? AppColors.primary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.5.h),
        decoration: BoxDecoration(
          color: isSelected ? col : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: isSelected ? col : AppColors.divider,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.sp,
            fontFamily: isSelected ? context.fontBold : context.fontRegular,
            color: isSelected ? Colors.white : AppColors.textH2,
          ),
        ),
      ),
    );
  }
}

// ── Barcode & QR Scanner Bottom Sheet ─────────────────────────────────────────
void showVerificationScannerSheet(
  BuildContext context,
  VerificationController ctrl,
) {
  bool isHandled = false;
  Get.bottomSheet(
    Container(
      height: MediaQuery.of(context).size.height * 0.65,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            color: Colors.black.withValues(alpha: 0.85),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.qr_code_scanner_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    8.wBox,
                    Text(
                      'Scan Barcode / QR Code',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15.sp,
                        fontFamily: context.fontBold,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  onPressed: () {
                    if (Get.isBottomSheetOpen == true) Get.back();
                  },
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                ),
              ],
            ),
          ),
          // Scanner Camera View
          Expanded(
            child: Stack(
              children: [
                MobileScanner(
                  onDetect: (capture) {
                    if (isHandled) return;
                    final barcodes = capture.barcodes;
                    if (barcodes.isNotEmpty &&
                        barcodes.first.rawValue != null) {
                      final rawCode = barcodes.first.rawValue!.trim();
                      if (rawCode.isNotEmpty) {
                        isHandled = true;
                        if (Get.isBottomSheetOpen == true) {
                          Get.back();
                        }
                        _handleScannedResult(context, ctrl, rawCode);
                      }
                    }
                  },
                ),
                // Reticle frame
                Center(
                  child: Container(
                    width: 230.w,
                    height: 230.w,
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.primary, width: 2.5),
                      borderRadius: BorderRadius.circular(16.r),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 20.h,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Text(
                        'Align barcode / QR within frame',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.sp,
                          fontFamily: context.fontMedium,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    isScrollControlled: true,
  );
}

// ── Match Handler ─────────────────────────────────────────────────────────────
Future<void> _handleScannedResult(
  BuildContext context,
  VerificationController ctrl,
  String rawCode,
) async {
  final match = await ctrl.handleScan(rawCode);
  if (match != null && context.mounted) {
    showQuickVerdictSheet(context, ctrl, match);
  }
}

// ── Quick Verdict Action Bottom Sheet ─────────────────────────────────────────
void showQuickVerdictSheet(
  BuildContext context,
  VerificationController ctrl,
  ItemVerdict verdict,
) {
  final isIssue = verdict.isIssue;
  final itemIndex = isIssue
      ? ctrl.issueVerdicts.indexOf(verdict)
      : ctrl.verdicts.indexOf(verdict);

  if (itemIndex == -1) return;

  Get.bottomSheet(
    Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
            ),
            16.hBox,

            // Item Information Card
            Row(
              children: [
                Container(
                  width: 44.w,
                  height: 44.w,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.inventory_2_outlined,
                      color: AppColors.primary,
                      size: 22.w,
                    ),
                  ),
                ),
                12.wBox,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        verdict.item.name,
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontFamily: context.fontBold,
                          color: AppColors.textH1,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      4.hBox,
                      Wrap(
                        spacing: 6.w,
                        children: [
                          if (verdict.item.effectiveUnitCode != null &&
                              verdict.item.effectiveUnitCode!.isNotEmpty)
                            Text(
                              verdict.item.effectiveUnitCode!,
                              style: TextStyle(
                                fontSize: 11.sp,
                                color: AppColors.primary,
                                fontFamily: context.fontBold,
                              ),
                            ),
                          Text(
                            verdict.item.code,
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: AppColors.textMuted,
                              fontFamily: context.fontMedium,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 4.h,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3E8FF),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Text(
                    'Qty: ${verdict.totalQty}',
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontFamily: context.fontBold,
                      color: const Color(0xFF6B21A8),
                    ),
                  ),
                ),
              ],
            ),
            18.hBox,

            // Verdict selection heading
            Text(
              'SET VERDICT',
              style: TextStyle(
                fontSize: 11.sp,
                fontFamily: context.fontBold,
                color: AppColors.textCaption,
                letterSpacing: 0.8,
              ),
            ),
            12.hBox,

            // 3 Quick Action Buttons: OK, Damaged, Missing
            Row(
              children: [
                // OK
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      ctrl.setVerdict(
                        itemIndex,
                        VerdictResult.ok,
                        isIssue: isIssue,
                      );
                      if (Get.isBottomSheetOpen == true) Get.back();
                      showToast('Marked OK: ${verdict.item.name}');
                    },
                    icon: const Icon(
                      Icons.check_circle_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    label: Text(
                      'OK',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13.sp,
                        fontFamily: context.fontBold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                  ),
                ),
                8.wBox,

                // Damaged
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      ctrl.setVerdict(
                        itemIndex,
                        VerdictResult.damaged,
                        isIssue: isIssue,
                      );
                      if (Get.isBottomSheetOpen == true) Get.back();
                      showToast('Marked Damaged: ${verdict.item.name}');
                    },
                    icon: const Icon(
                      Icons.warning_amber_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    label: Text(
                      'Dmg',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13.sp,
                        fontFamily: context.fontBold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF59E0B),
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                  ),
                ),
                8.wBox,

                // Missing
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      ctrl.setVerdict(
                        itemIndex,
                        VerdictResult.missing,
                        isIssue: isIssue,
                      );
                      if (Get.isBottomSheetOpen == true) Get.back();
                      showToast('Marked Missing: ${verdict.item.name}');
                    },
                    icon: const Icon(
                      Icons.cancel_outlined,
                      color: Colors.white,
                      size: 18,
                    ),
                    label: Text(
                      'Miss',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13.sp,
                        fontFamily: context.fontBold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFEF4444),
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            14.hBox,

            // Scan Next Item
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  if (Get.isBottomSheetOpen == true) Get.back();
                  showVerificationScannerSheet(context, ctrl);
                },
                icon: Icon(
                  Icons.qr_code_scanner_rounded,
                  size: 18.w,
                  color: AppColors.primary,
                ),
                label: Text(
                  'Scan Next Item',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 13.sp,
                    fontFamily: context.fontSemiBold,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.primary),
                  padding: EdgeInsets.symmetric(vertical: 11.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    isScrollControlled: true,
  );
}
