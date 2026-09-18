import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:rentiko/core/extensions/string_ext.dart';
import 'package:shimmer/shimmer.dart';
import 'package:rentiko/app/data/models/site_model.dart';
import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'package:rentiko/core/theme/colors.dart';
import 'package:rentiko/shared/widgets/app_text.dart';
import '../../controller/new_rental_controller.dart';
import 'widgets/scanned_product_card.dart';

class NewRentalPage extends StatelessWidget {
  const NewRentalPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.put(NewRentalController());

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20.w),
          color: AppColors.textH1,
          onPressed: () => Get.back(),
        ),
        title: AppText(
          'Rental Load-Out',
          size: 18,
          color: AppColors.textH1,
          weight: FontWeight.w700,
          family: context.fontBold,
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.divider),
        ),
      ),
      body: SafeArea(
        child: Obx(() {
          final isSubmitting = ctrl.isSubmitting.value;
          return Stack(
            children: [
              Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: 20.w,
                        vertical: 20.h,
                      ),
                      child: Form(
                        key: ctrl.formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Selected Site & Customer Info Card (Display Only)
                            Obx(
                              () => _buildSiteInfoCard(
                                context,
                                ctrl.selectedSite.value,
                              ),
                            ),
                            20.hBox,

                            // Scanned Products Header
                            Row(
                              children: [
                                AppText(
                                  'SCANNED PRODUCTS',
                                  size: 11,
                                  color: AppColors.textCaption,
                                  weight: FontWeight.w700,
                                  family: context.fontBold,
                                  letterSpacing: 1.2,
                                ),
                                8.wBox,
                                Obx(
                                  () => Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 8.w,
                                      vertical: 2.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      borderRadius: BorderRadius.circular(10.r),
                                    ),
                                    child: AppText(
                                      '${ctrl.scannedItems.length}',
                                      size: 10,
                                      color: Colors.white,
                                      weight: FontWeight.w700,
                                      family: context.fontBold,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.swipe_left_rounded,
                                      size: 14.w,
                                      color: AppColors.textCaption,
                                    ),
                                    4.wBox,
                                    AppText(
                                      'Swipe left to remove',
                                      size: 11,
                                      color: AppColors.textCaption,
                                      family: context.fontRegular,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            12.hBox,

                            // Scanned Products List
                            Obx(() {
                              if (ctrl.isLoadingWorkspace.value) {
                                return Column(
                                  children: [
                                    _buildScanningShimmer(),
                                    12.hBox,
                                    _buildScanningShimmer(),
                                  ],
                                );
                              }
                              if (ctrl.isScanning.value &&
                                  ctrl.scannedItems.isEmpty) {
                                return _buildScanningShimmer();
                              }
                              if (ctrl.scannedItems.isEmpty) {
                                return _buildEmptyScanState(context, ctrl);
                              }
                              return Column(
                                children: [
                                  ListView.builder(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount: ctrl.scannedItems.length,
                                    itemBuilder: (ctx, index) {
                                      final item = ctrl.scannedItems[index];
                                      return ScannedProductCard(
                                        key: ValueKey(item.uniqueId),
                                        item: item,
                                        index: index,
                                        ctrl: ctrl,
                                      );
                                    },
                                  ),
                                  if (ctrl.isScanning.value)
                                    Padding(
                                      padding: EdgeInsets.only(top: 12.h),
                                      child: _buildScanningShimmer(),
                                    ),
                                ],
                              );
                            }),

                            // Scan More Button
                            Obx(
                              () =>
                                  ctrl.scannedItems.isNotEmpty &&
                                      !ctrl.isScanning.value &&
                                      !ctrl.isReadOnly.value
                                  ? _buildScanMoreBtn(context, ctrl)
                                  : const SizedBox(),
                            ),
                            24.hBox,
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Bottom Submit Bar
                  Obx(() {
                    if (ctrl.isReadOnly.value) {
                      return Container(
                        padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 16.h),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 10,
                              offset: const Offset(0, -5),
                            ),
                          ],
                        ),
                        child: Container(
                          width: double.infinity,
                          padding: EdgeInsets.symmetric(
                            vertical: 14.h,
                            horizontal: 16.w,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12.r),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.lock_outline_rounded,
                                size: 16.w,
                                color: AppColors.textCaption,
                              ),
                              8.wBox,
                              Text(
                                'Site Verification Completed (View Only)',
                                style: TextStyle(
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final canSubmit =
                        ctrl.scannedItems.isNotEmpty ||
                        ctrl.removedWorkspaceItems.isNotEmpty;

                    return Container(
                      padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 16.h),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 10,
                            offset: const Offset(0, -5),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: double.infinity,
                            height: 52.h,
                            child: ElevatedButton(
                              onPressed: isSubmitting
                                  ? null
                                  : () => ctrl.submitLoadOut(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: canSubmit
                                    ? AppColors.primary
                                    : AppColors.primary.withValues(alpha: 0.4),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12.r),
                                ),
                                elevation: 0,
                              ),
                              child: isSubmitting
                                  ? Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        SizedBox(
                                          width: 20.w,
                                          height: 20.w,
                                          child:
                                              const CircularProgressIndicator(
                                                color: Colors.white,
                                                strokeWidth: 2.5,
                                              ),
                                        ),
                                        10.wBox,
                                        Text(
                                          'Submitting...',
                                          style: TextStyle(
                                            fontSize: 15.sp,
                                            fontFamily: context.fontBold,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    )
                                  : Text(
                                      ctrl.hasNewItems || !ctrl.isEditMode.value
                                          ? 'Commit Load-Out'
                                          : 'Update Rental',
                                      style: TextStyle(
                                        fontSize: 16.sp,
                                        fontFamily: context.fontBold,
                                        color: Colors.white,
                                      ),
                                    ),
                            ),
                          ),
                          8.hBox,
                          AppText(
                            ctrl.hasNewItems || !ctrl.isEditMode.value
                                ? 'Submits scanned items for the selected site'
                                : 'Updates rental items for the selected site',
                            size: 11,
                            color: AppColors.textCaption,
                            family: context.fontRegular,
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
              if (isSubmitting)
                Positioned.fill(
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.55),
                    child: Center(
                      child: Container(
                        margin: EdgeInsets.symmetric(horizontal: 16.w),
                        padding: EdgeInsets.symmetric(
                          horizontal: 16.w,
                          vertical: 16.h,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20.r),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.15),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: EdgeInsets.all(16.w),
                              decoration: const BoxDecoration(
                                color: Color(0xFFEFF6FF),
                                shape: BoxShape.circle,
                              ),
                              child: SizedBox(
                                width: 16.w,
                                height: 16.w,
                                child: const CircularProgressIndicator(
                                  color: AppColors.primary,
                                  strokeWidth: 3.5,
                                ),
                              ),
                            ),
                            18.hBox,
                            Text(
                              ctrl.hasNewItems || !ctrl.isEditMode.value
                                  ? 'Committing Load-Out'
                                  : 'Updating Rental Items',
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textH1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        }),
      ),
    );
  }

  // ── Display Only Site & Customer Details Card ─────────────────────────────
  Widget _buildSiteInfoCard(BuildContext context, SiteModel? site) {
    if (site == null) {
      return Container(
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            Icon(
              Icons.info_outline_rounded,
              color: AppColors.textCaption,
              size: 20.w,
            ),
            10.wBox,
            AppText(
              'No site selected',
              size: 14,
              color: AppColors.textMuted,
              family: context.fontRegular,
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 12.h),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.06),
              borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8.w),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Icon(
                    Icons.domain_rounded,
                    color: AppColors.primary,
                    size: 20.w,
                  ),
                ),
                12.wBox,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        site.name.upperFirst,
                        size: 16,
                        weight: FontWeight.w700,
                        family: context.fontBold,
                        color: AppColors.textH1,
                      ),
                    ],
                  ),
                ),
                10.wBox,
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 4.h,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Text(
                    site.formattedStatus,
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontFamily: context.fontBold,
                      color: const Color(0xFF2563EB),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.divider),

          // Details Body
          Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              children: [
                _DetailRow(
                  icon: Icons.person_outline_rounded,
                  label: 'Customer',
                  value: site.customer?.displayName.upperFirst ?? 'N/A',
                  color: const Color(0xFF2563EB),
                ),
                8.hBox,
                if (site.mobile != null && site.mobile!.isNotEmpty) ...[
                  _DetailRow(
                    icon: Icons.phone_outlined,
                    label: 'Mobile',
                    value: site.mobile!,
                    color: const Color(0xFF10B981),
                  ),
                  8.hBox,
                ],
                _DetailRow(
                  icon: Icons.calendar_today_rounded,
                  label: 'Event Date',
                  value: site.displayDates,
                  color: const Color(0xFF8B5CF6),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyScanState(BuildContext context, NewRentalController ctrl) {
    return GestureDetector(
      onTap: () => _showScanOptionsSheet(context, ctrl),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 24.h),
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: AppColors.divider,
            style: BorderStyle.solid,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.qr_code_scanner_rounded,
              size: 32.w,
              color: AppColors.textCaption,
            ),
            12.hBox,
            AppText(
              'Tap to add products',
              size: 14,
              color: AppColors.textMuted,
              family: context.fontSemiBold,
            ),
            4.hBox,
            AppText(
              'Scan QR code or enter item code manually',
              size: 12,
              color: AppColors.textCaption,
              family: context.fontRegular,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScanMoreBtn(BuildContext context, NewRentalController ctrl) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => _showScanOptionsSheet(context, ctrl),
        icon: Icon(
          Icons.add_circle_outline_rounded,
          size: 18.w,
          color: AppColors.primary,
        ),
        label: Text(
          'Add Another Product',
          style: TextStyle(
            fontSize: 13.sp,
            fontFamily: context.fontSemiBold,
            color: AppColors.primary,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: AppColors.primaryMid),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.r),
          ),
          padding: EdgeInsets.symmetric(vertical: 12.h),
        ),
      ),
    );
  }

  Widget _buildScanningShimmer() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[200]!,
      highlightColor: Colors.grey[100]!,
      child: Container(
        height: 70.h,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12.r),
        ),
      ),
    );
  }

  // ── Scan Options Bottom Sheet ──────────────────────────────────────────────
  void _showScanOptionsSheet(BuildContext context, NewRentalController ctrl) {
    Get.bottomSheet(
      Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle
              Container(
                margin: EdgeInsets.only(top: 12.h),
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 8.h),
                child: Row(
                  children: [
                    AppText(
                      'Add Product',
                      size: 18,
                      weight: FontWeight.w700,
                      family: context.fontBold,
                      color: AppColors.textH1,
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Get.back(),
                      child: Container(
                        padding: EdgeInsets.all(6.w),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.close_rounded,
                          size: 18.w,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                child: AppText(
                  'Choose how to add an item to the load-out',
                  size: 13,
                  color: AppColors.textCaption,
                  family: context.fontRegular,
                ),
              ),
              20.hBox,

              // Option 1: QR/Barcode Scanner
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                child: InkWell(
                  onTap: () {
                    if (Get.isBottomSheetOpen == true) {
                      Get.back();
                    }
                    _openScanner(context, ctrl);
                  },
                  borderRadius: BorderRadius.circular(16.r),
                  child: Container(
                    padding: EdgeInsets.all(16.w),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(12.w),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Icon(
                            Icons.qr_code_scanner_rounded,
                            color: AppColors.primary,
                            size: 24.w,
                          ),
                        ),
                        14.wBox,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppText(
                                'Scan QR / Barcode',
                                size: 15,
                                weight: FontWeight.w700,
                                family: context.fontBold,
                                color: AppColors.textH1,
                              ),
                              3.hBox,
                              AppText(
                                'Use camera to scan product or unit code',
                                size: 12,
                                color: AppColors.textMuted,
                                family: context.fontRegular,
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 16.w,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              12.hBox,

              // Option 2: Manual Code Entry
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                child: InkWell(
                  onTap: () {
                    if (Get.isBottomSheetOpen == true) {
                      Get.back();
                    }
                    _showManualEntrySheet(context, ctrl);
                  },
                  borderRadius: BorderRadius.circular(16.r),
                  child: Container(
                    padding: EdgeInsets.all(16.w),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(
                        color: const Color(0xFF10B981).withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(12.w),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF10B981,
                            ).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Icon(
                            Icons.keyboard_alt_outlined,
                            color: const Color(0xFF10B981),
                            size: 24.w,
                          ),
                        ),
                        14.wBox,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppText(
                                'Enter Code Manually',
                                size: 15,
                                weight: FontWeight.w700,
                                family: context.fontBold,
                                color: AppColors.textH1,
                              ),
                              3.hBox,
                              AppText(
                                'Type item code e.g. RTK:P:LIGHT',
                                size: 12,
                                color: AppColors.textMuted,
                                family: context.fontRegular,
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 16.w,
                          color: const Color(0xFF10B981),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              24.hBox,
            ],
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  // ── QR/Barcode Scanner Bottom Sheet ────────────────────────────────────────
  void _openScanner(BuildContext context, NewRentalController ctrl) {
    bool isHandled = false;
    Get.bottomSheet(
      Container(
        height: 450.h,
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Scan Product / Unit Code',
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: context.fontBold,
                      fontSize: 16.sp,
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      if (Get.isBottomSheetOpen == true) {
                        Get.back();
                      }
                    },
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
            Expanded(
              child: MobileScanner(
                onDetect: (capture) {
                  if (isHandled) return;
                  final barcodes = capture.barcodes;
                  if (barcodes.isNotEmpty && barcodes.first.rawValue != null) {
                    final code = barcodes.first.rawValue!;
                    if (code.trim().isNotEmpty) {
                      isHandled = true;
                      if (Get.isBottomSheetOpen == true) {
                        Get.back();
                      }
                      ctrl.handleScan(code);
                    }
                  }
                },
              ),
            ),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }

  // ── Manual Code Entry Bottom Sheet ─────────────────────────────────────────
  void _showManualEntrySheet(BuildContext context, NewRentalController ctrl) {
    final textController = TextEditingController();
    Get.bottomSheet(
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          ),
          child: SafeArea(
            top: false,
            bottom: MediaQuery.of(context).viewInsets.bottom == 0,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20.w,
                0,
                20.w,
                16.h,
              ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle
                Center(
                  child: Container(
                    margin: EdgeInsets.only(top: 12.h),
                    width: 40.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2.r),
                    ),
                  ),
                ),
                16.hBox,
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(10.w),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Icon(
                        Icons.keyboard_alt_outlined,
                        color: const Color(0xFF10B981),
                        size: 20.w,
                      ),
                    ),
                    12.wBox,
                    AppText(
                      'Enter Item Code',
                      size: 18,
                      weight: FontWeight.w700,
                      family: context.fontBold,
                      color: AppColors.textH1,
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Get.back(),
                      child: Container(
                        padding: EdgeInsets.all(6.w),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.close_rounded,
                          size: 18.w,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                8.hBox,
                AppText(
                  'Enter the product or unit code to add it to the load-out',
                  size: 13,
                  color: AppColors.textCaption,
                  family: context.fontRegular,
                ),
                20.hBox,
                // Text field
                TextField(
                  controller: textController,
                  autofocus: true,
                  onTapOutside: (_) =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [
                    TextInputFormatter.withFunction(
                      (oldValue, newValue) =>
                          newValue.copyWith(text: newValue.text.toUpperCase()),
                    ),
                  ],
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontFamily: context.fontSemiBold,
                    color: AppColors.textH1,
                  ),
                  decoration: InputDecoration(
                    hintText: 'e.g. RTK:P:LIGHT or RTK:U:CAM-01',
                    hintStyle: TextStyle(
                      fontSize: 14.sp,
                      fontFamily: context.fontRegular,
                      color: AppColors.textCaption,
                    ),
                    filled: true,
                    fillColor: AppColors.surface,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 14.h,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide: BorderSide(color: AppColors.divider),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide: BorderSide(color: AppColors.divider),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide: BorderSide(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
                    ),
                    prefixIcon: Icon(
                      Icons.tag_rounded,
                      color: AppColors.textCaption,
                      size: 20.w,
                    ),
                  ),
                  onSubmitted: (val) {
                    final trimmed = val.trim();
                    if (trimmed.isNotEmpty) {
                      if (Get.isBottomSheetOpen == true) {
                        Get.back();
                      }
                      ctrl.handleScan(trimmed);
                    }
                  },
                ),
                16.hBox,
                SizedBox(
                  width: double.infinity,
                  height: 48.h,
                  child: ElevatedButton(
                    onPressed: () {
                      final val = textController.text.trim();
                      if (val.isNotEmpty) {
                        if (Get.isBottomSheetOpen == true) {
                          Get.back();
                        }
                        ctrl.handleScan(val);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'Add Item',
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontFamily: context.fontBold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(6.w),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8.r),
          ),
          child: Icon(icon, size: 14.w, color: color),
        ),
        10.wBox,
        Text(
          '$label: ',
          style: TextStyle(
            fontSize: 12.sp,
            fontFamily: context.fontRegular,
            color: AppColors.textMuted,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13.sp,
              fontFamily: context.fontSemiBold,
              color: AppColors.textH1,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
