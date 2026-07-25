import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:rentiko/app/data/models/rental_workspace_model.dart';
import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'package:rentiko/core/theme/colors.dart';
import 'package:rentiko/shared/widgets/app_text.dart';
import '../../../../core/dialog/app_snackbar.dart';
import '../../controller/verification_controller.dart';

class WarehouseVerificationPage extends StatelessWidget {
  const WarehouseVerificationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.put(VerificationController());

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
          'Warehouse Verification',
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
      body: Obx(() {
        if (ctrl.isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFFFF6B00)),
          );
        }

        if (ctrl.workspace.value == null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline_rounded,
                    size: 48.w, color: AppColors.textCaption),
                12.hBox,
                AppText(
                  'Failed to load workspace',
                  size: 16,
                  color: AppColors.textMuted,
                  family: context.fontSemiBold,
                ),
                16.hBox,
                ElevatedButton(
                  onPressed: () => ctrl.fetchWorkspace(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF6B00),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                  ),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        final ws = ctrl.workspace.value!;

        return Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Site Info Header Card ──────────────────────────────
                    _buildSiteHeaderCard(context, ws, ctrl),
                    16.hBox,

                    // ── Summary Badges ────────────────────────────────────
                    _buildSummaryBadges(context, ctrl),
                    16.hBox,

                    // ── Info Banner ────────────────────────────────────────
                    Container(
                      padding: EdgeInsets.all(12.w),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(
                          color: const Color(0xFF2563EB).withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline_rounded,
                              size: 18.w, color: const Color(0xFF2563EB)),
                          10.wBox,
                          Expanded(
                            child: Text(
                              'Verify items as they arrive at the warehouse. '
                              'Settling the last item will close the rental.',
                              style: TextStyle(
                                fontSize: 12.sp,
                                color: const Color(0xFF1D4ED8),
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    16.hBox,

                    // ── Items Label ────────────────────────────────────────
                    Row(
                      children: [
                        AppText(
                          'IN-TRANSIT ITEMS',
                          size: 11,
                          color: AppColors.textCaption,
                          weight: FontWeight.w700,
                          family: context.fontBold,
                          letterSpacing: 1.2,
                        ),
                        8.wBox,
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 2.h,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF6B21A8),
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          child: AppText(
                            '${ctrl.verdicts.length}',
                            size: 10,
                            color: Colors.white,
                            weight: FontWeight.w700,
                            family: context.fontBold,
                          ),
                        ),
                      ],
                    ),
                    12.hBox,

                    // ── Item Verdicts List ─────────────────────────────────
                    Obx(() => ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: ctrl.verdicts.length,
                          separatorBuilder: (_, __) => 10.hBox,
                          itemBuilder: (ctx, index) {
                            return _WarehouseVerificationItemCard(
                              verdict: ctrl.verdicts[index],
                              index: index,
                              ctrl: ctrl,
                            );
                          },
                        )),
                    24.hBox,
                  ],
                ),
              ),
            ),

            // ── Bottom Submit Button ─────────────────────────────────────
            _buildBottomSubmitBar(context, ctrl),
          ],
        );
      }),
    );
  }

  // ── Site Header Card ───────────────────────────────────────────────────────
  Widget _buildSiteHeaderCard(
    BuildContext context,
    RentalWorkspaceModel ws,
    VerificationController ctrl,
  ) {
    final site = ws.site;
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
        border: Border.all(
          color: const Color(0xFF6B21A8).withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 12.h),
            decoration: BoxDecoration(
              color: const Color(0xFF6B21A8).withValues(alpha: 0.06),
              borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8.w),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6B21A8).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Icon(Icons.warehouse_outlined,
                      color: const Color(0xFF6B21A8), size: 20.w),
                ),
                12.wBox,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        site.name,
                        size: 16,
                        weight: FontWeight.w700,
                        family: context.fontBold,
                        color: AppColors.textH1,
                      ),
                      2.hBox,
                      AppText(
                        site.customer?.displayName ?? 'N/A',
                        size: 12,
                        color: AppColors.textMuted,
                        family: context.fontRegular,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3E8FF),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Text(
                    'Godown Return',
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF6B21A8),
                      fontFamily: context.fontBold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.divider),
          Padding(
            padding: EdgeInsets.all(14.w),
            child: Row(
              children: [
                Icon(Icons.calendar_today_outlined,
                    size: 14.w, color: AppColors.textCaption),
                6.wBox,
                AppText(
                  site.displayDates,
                  size: 12,
                  color: AppColors.textMuted,
                  family: context.fontRegular,
                ),
                const Spacer(),
                if (site.mobile != null && site.mobile!.isNotEmpty) ...[
                  Icon(Icons.phone_outlined,
                      size: 14.w, color: AppColors.textCaption),
                  6.wBox,
                  AppText(
                    site.mobile!,
                    size: 12,
                    color: AppColors.textMuted,
                    family: context.fontRegular,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Summary Badges ─────────────────────────────────────────────────────────
  Widget _buildSummaryBadges(
      BuildContext context, VerificationController ctrl) {
    return Obx(() => Row(
          children: [
            _SummaryChip(
              icon: Icons.check_circle_outline_rounded,
              label: '${ctrl.okCount} OK',
              bgColor: const Color(0xFFDCFCE7),
              fgColor: const Color(0xFF15803D),
            ),
            8.wBox,
            _SummaryChip(
              icon: Icons.warning_amber_rounded,
              label: '${ctrl.damagedCount} Damaged',
              bgColor: const Color(0xFFFEF3C7),
              fgColor: const Color(0xFFB45309),
            ),
            8.wBox,
            _SummaryChip(
              icon: Icons.cancel_outlined,
              label: '${ctrl.missingCount} Missing',
              bgColor: const Color(0xFFFEE2E2),
              fgColor: const Color(0xFFB91C1C),
            ),
          ],
        ));
  }

  // ── Bottom Submit Bar ──────────────────────────────────────────────────────
  Widget _buildBottomSubmitBar(
    BuildContext context,
    VerificationController ctrl,
  ) {
    return Container(
      padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 24.h),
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
          Obx(() => SizedBox(
                width: double.infinity,
                height: 52.h,
                child: ElevatedButton(
                  onPressed: ctrl.isSubmitting.value
                      ? null
                      : () => ctrl.submitWarehouseVerification(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6B21A8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    elevation: 0,
                  ),
                  child: ctrl.isSubmitting.value
                      ? SizedBox(
                          width: 22.w,
                          height: 22.w,
                          child: const CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : Text(
                          'Confirm Warehouse Verification',
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontFamily: context.fontBold,
                            color: Colors.white,
                          ),
                        ),
                ),
              )),
          8.hBox,
          AppText(
            'Verify items arriving at the warehouse',
            size: 11,
            color: AppColors.textCaption,
            family: context.fontRegular,
          ),
        ],
      ),
    );
  }
}

// ── Summary Chip Widget ──────────────────────────────────────────────────────
class _SummaryChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bgColor;
  final Color fgColor;

  const _SummaryChip({
    required this.icon,
    required this.label,
    required this.bgColor,
    required this.fgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10.r),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: fgColor, size: 14.w),
            4.wBox,
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w700,
                  color: fgColor,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Warehouse Verification Item Card ─────────────────────────────────────────
class _WarehouseVerificationItemCard extends StatelessWidget {
  final ItemVerdict verdict;
  final int index;
  final VerificationController ctrl;

  const _WarehouseVerificationItemCard({
    required this.verdict,
    required this.index,
    required this.ctrl,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final result = verdict.result.value;

      Color borderColor;
      switch (result) {
        case VerdictResult.ok:
          borderColor = const Color(0xFF15803D).withValues(alpha: 0.3);
          break;
        case VerdictResult.damaged:
          borderColor = const Color(0xFFB45309).withValues(alpha: 0.4);
          break;
        case VerdictResult.missing:
          borderColor = const Color(0xFFB91C1C).withValues(alpha: 0.4);
          break;
      }

      return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: borderColor, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            // ── Item Header ───────────────────────────────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 10.h),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(8.w),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3E8FF),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Icon(
                      _getItemIcon(verdict.item.kind),
                      size: 18.w,
                      color: const Color(0xFF6B21A8),
                    ),
                  ),
                  10.wBox,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          verdict.item.name,
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textH1,
                            fontFamily: context.fontBold,
                          ),
                        ),
                        2.hBox,
                        Row(
                          children: [
                            Text(
                              verdict.item.code,
                              style: TextStyle(
                                fontSize: 11.sp,
                                color: AppColors.textMuted,
                              ),
                            ),
                            8.wBox,
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 6.w,
                                vertical: 1.h,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3E8FF),
                                borderRadius: BorderRadius.circular(6.r),
                              ),
                              child: Text(
                                'Qty: ${verdict.totalQty}',
                                style: TextStyle(
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF6B21A8),
                                ),
                              ),
                            ),
                            // Show units/boxes as sub-labels
                            if (verdict.item.kind == 'unit_product' &&
                                verdict.item.units.isNotEmpty) ...[
                              8.wBox,
                              Text(
                                verdict.item.units
                                    .map((u) => u.code)
                                    .join(', '),
                                style: TextStyle(
                                  fontSize: 10.sp,
                                  color: AppColors.textCaption,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Verdict Buttons ───────────────────────────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(14.w, 0, 14.w, 12.h),
              child: Row(
                children: [
                  _VerdictButton(
                    label: 'OK',
                    icon: Icons.check_circle_outline_rounded,
                    isSelected: result == VerdictResult.ok,
                    bgColor: const Color(0xFFDCFCE7),
                    fgColor: const Color(0xFF15803D),
                    onTap: () => ctrl.setVerdict(index, VerdictResult.ok),
                  ),
                  8.wBox,
                  _VerdictButton(
                    label: 'Dmg',
                    icon: Icons.warning_amber_rounded,
                    isSelected: result == VerdictResult.damaged,
                    bgColor: const Color(0xFFFEF3C7),
                    fgColor: const Color(0xFFB45309),
                    onTap: () =>
                        ctrl.setVerdict(index, VerdictResult.damaged),
                  ),
                  8.wBox,
                  _VerdictButton(
                    label: 'Miss',
                    icon: Icons.cancel_outlined,
                    isSelected: result == VerdictResult.missing,
                    bgColor: const Color(0xFFFEE2E2),
                    fgColor: const Color(0xFFB91C1C),
                    onTap: () =>
                        ctrl.setVerdict(index, VerdictResult.missing),
                  ),
                ],
              ),
            ),

            // ── Expanded Form ─────────────────────────────────────────────
            if (verdict.isExpanded.value) ...[
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.all(14.w),
                child: result == VerdictResult.damaged
                    ? _buildDamagedForm(context)
                    : _buildMissingForm(context),
              ),
            ],
          ],
        ),
      );
    });
  }

  Widget _buildDamagedForm(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AppText(
              'Damaged Qty',
              size: 12,
              color: AppColors.textH2,
              weight: FontWeight.w600,
              family: context.fontSemiBold,
            ),
            const Spacer(),
            _QtyCounter(value: verdict.damagedQty, maxVal: verdict.totalQty),
          ],
        ),
        12.hBox,
        AppText(
          'Damage Description',
          size: 12,
          color: AppColors.textH2,
          weight: FontWeight.w600,
          family: context.fontSemiBold,
        ),
        6.hBox,
        TextField(
          onChanged: (val) => verdict.damageDescription.value = val,
          maxLines: 2,
          style: TextStyle(fontSize: 13.sp),
          decoration: InputDecoration(
            hintText: 'Describe the damage...',
            hintStyle:
                TextStyle(fontSize: 13.sp, color: AppColors.textCaption),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10.r),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10.r),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10.r),
              borderSide: const BorderSide(color: Color(0xFF6B21A8)),
            ),
            contentPadding:
                EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
          ),
        ),
        12.hBox,
        _buildPhotosSection(context),
      ],
    );
  }

  Widget _buildMissingForm(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AppText(
              'Missing Qty',
              size: 12,
              color: AppColors.textH2,
              weight: FontWeight.w600,
              family: context.fontSemiBold,
            ),
            const Spacer(),
            _QtyCounter(value: verdict.missingQty, maxVal: verdict.totalQty),
          ],
        ),
        12.hBox,
        AppText(
          'Notes',
          size: 12,
          color: AppColors.textH2,
          weight: FontWeight.w600,
          family: context.fontSemiBold,
        ),
        6.hBox,
        TextField(
          onChanged: (val) => verdict.missingNotes.value = val,
          maxLines: 2,
          style: TextStyle(fontSize: 13.sp),
          decoration: InputDecoration(
            hintText: 'Reason or notes...',
            hintStyle:
                TextStyle(fontSize: 13.sp, color: AppColors.textCaption),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10.r),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10.r),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10.r),
              borderSide: const BorderSide(color: Color(0xFF6B21A8)),
            ),
            contentPadding:
                EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
          ),
        ),
      ],
    );
  }

  Widget _buildPhotosSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          'Photos (${verdict.photoLocalPaths.length}/5)',
          size: 12,
          color: AppColors.textH2,
          weight: FontWeight.w600,
          family: context.fontSemiBold,
        ),
        8.hBox,
        Obx(() => SizedBox(
              height: 72.h,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  ...List.generate(verdict.photoLocalPaths.length, (pIdx) {
                    final path = verdict.photoLocalPaths[pIdx];
                    return Padding(
                      padding: EdgeInsets.only(right: 8.w),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10.r),
                            child: Image.file(
                              File(path),
                              width: 72.w,
                              height: 72.h,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                width: 72.w,
                                height: 72.h,
                                color: const Color(0xFFF1F5F9),
                                child:
                                    const Icon(Icons.broken_image_outlined),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 2.h,
                            right: 2.w,
                            child: InkWell(
                              onTap: () => ctrl.removePhoto(index, pIdx),
                              child: Container(
                                padding: EdgeInsets.all(2.w),
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.close_rounded,
                                    size: 14.w, color: Colors.red),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  if (verdict.photoLocalPaths.length < 5)
                    InkWell(
                      onTap: () => _pickImage(context),
                      borderRadius: BorderRadius.circular(10.r),
                      child: Container(
                        width: 72.w,
                        height: 72.h,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10.r),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_a_photo_outlined,
                                size: 20.w, color: AppColors.textCaption),
                            4.hBox,
                            Text(
                              'Add',
                              style: TextStyle(
                                fontSize: 10.sp,
                                color: AppColors.textCaption,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            )),
      ],
    );
  }

  void _pickImage(BuildContext context) {
    Get.bottomSheet(
      Container(
        padding: EdgeInsets.all(20.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Add Damage Photo',
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.bold,
                color: AppColors.textH1,
              ),
            ),
            16.hBox,
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined,
                  color: Color(0xFF6B21A8)),
              title: const Text('Take Photo'),
              onTap: () {
                Get.back();
                _captureFromCamera();
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined,
                  color: Color(0xFF2563EB)),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Get.back();
                _pickFromGallery();
              },
            ),
            8.hBox,
          ],
        ),
      ),
    );
  }

  void _captureFromCamera() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (image != null) {
        ctrl.addPhotoPath(index, image.path);
      }
    } catch (e) {
      showToast('Failed to capture photo', isError: true);
    }
  }

  void _pickFromGallery() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (image != null) {
        ctrl.addPhotoPath(index, image.path);
      }
    } catch (e) {
      showToast('Failed to pick photo', isError: true);
    }
  }

  IconData _getItemIcon(String kind) {
    switch (kind) {
      case 'unit_product':
        return Icons.precision_manufacturing_outlined;
      case 'box':
        return Icons.inventory_2_outlined;
      default:
        return Icons.category_outlined;
    }
  }
}

// ── Verdict Toggle Button ──────────────────────────────────────────────────────
class _VerdictButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final Color bgColor;
  final Color fgColor;
  final VoidCallback onTap;

  const _VerdictButton({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.bgColor,
    required this.fgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10.r),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: EdgeInsets.symmetric(vertical: 8.h),
          decoration: BoxDecoration(
            color: isSelected ? bgColor : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(
              color: isSelected
                  ? fgColor.withValues(alpha: 0.4)
                  : const Color(0xFFE2E8F0),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14.w,
                color: isSelected ? fgColor : AppColors.textCaption,
              ),
              4.wBox,
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? fgColor : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Quantity Counter Widget ──────────────────────────────────────────────────
class _QtyCounter extends StatelessWidget {
  final RxInt value;
  final int maxVal;

  const _QtyCounter({required this.value, required this.maxVal});

  @override
  Widget build(BuildContext context) {
    return Obx(() => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _counterBtn(
              icon: Icons.remove_rounded,
              onTap: () {
                if (value.value > 1) value.value--;
              },
            ),
            Container(
              width: 40.w,
              alignment: Alignment.center,
              child: Text(
                '${value.value}',
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textH1,
                ),
              ),
            ),
            _counterBtn(
              icon: Icons.add_rounded,
              onTap: () {
                if (value.value < maxVal) value.value++;
              },
            ),
          ],
        ));
  }

  Widget _counterBtn({required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8.r),
      child: Container(
        padding: EdgeInsets.all(6.w),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Icon(icon, size: 16.w, color: AppColors.textH2),
      ),
    );
  }
}
