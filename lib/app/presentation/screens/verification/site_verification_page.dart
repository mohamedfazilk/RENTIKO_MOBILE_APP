import 'dart:io';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:rentiko/app/data/models/rental_workspace_model.dart';
import 'package:rentiko/core/dialog/app_snackbar.dart';
import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'package:rentiko/core/theme/colors.dart';
import 'package:rentiko/shared/widgets/app_text.dart';
import 'package:rentiko/shared/widgets/rental_workflow_stepper.dart';
import '../../controller/verification_controller.dart';
import 'widgets/verification_discard_dialog.dart';
import 'widgets/verification_scan_search_bar.dart';
import 'widgets/verification_item_confirm_dialog.dart';

class SiteVerificationPage extends StatelessWidget {
  const SiteVerificationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.put(VerificationController());

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await handleVerificationBack(
          context: context,
          ctrl: ctrl,
          isWarehouse: false,
        );
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20.w),
            color: AppColors.textH1,
            onPressed: () => handleVerificationBack(
              context: context,
              ctrl: ctrl,
              isWarehouse: false,
            ),
          ),
          title: AppText(
            'Site Verification',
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
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          if (ctrl.workspace.value == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 48.w,
                    color: AppColors.textCaption,
                  ),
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
                      backgroundColor: AppColors.primary,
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
          final isSubmitting = ctrl.isSubmitting.value;

          return Stack(
            children: [
              Column(
                children: [
                  // ── Web-aligned Stepper Header ────────────────────────
                  const RentalWorkflowStepper(currentStep: 2),

                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 16.h,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── Site Info Header Card ──────────────────────────────────
                          _buildSiteHeaderCard(context, ws, ctrl),
                          16.hBox,

                          // ── Summary Badges ────────────────────────────────────────
                          _buildSummaryBadges(context, ctrl),
                          16.hBox,

                          // ── Search & Scan Action Bar ───────────────────────────
                          VerificationScanSearchBar(ctrl: ctrl),

                          // ── Open Issues Section ──────────────────────────────────
                          Obx(() {
                            final issues = ctrl.filteredIssueVerdicts;
                            if (issues.isEmpty) return const SizedBox.shrink();
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                10.hBox,
                                Row(
                                  children: [
                                    AppText(
                                      'OPEN ISSUES',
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
                                        color: const Color(0xFFF97316),
                                        borderRadius: BorderRadius.circular(
                                          10.r,
                                        ),
                                      ),
                                      child: AppText(
                                        '${issues.length}',
                                        size: 10,
                                        color: Colors.white,
                                        weight: FontWeight.w700,
                                        family: context.fontBold,
                                      ),
                                    ),
                                  ],
                                ),
                                10.hBox,
                                ListView.separated(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: issues.length,
                                  separatorBuilder: (_, __) => 10.hBox,
                                  itemBuilder: (ctx, index) {
                                    return _VerificationItemCard(
                                      verdict: issues[index],
                                      index: index,
                                      ctrl: ctrl,
                                      isIssueCard: true,
                                    );
                                  },
                                ),
                                16.hBox,
                              ],
                            );
                          }),

                          // ── Items Label ────────────────────────────────────────────
                          Obx(() {
                            final items = ctrl.filteredVerdicts;
                            final issues = ctrl.filteredIssueVerdicts;
                            if (items.isEmpty && issues.isNotEmpty) {
                              return const SizedBox.shrink();
                            }
                            final totalPieces = ctrl.totalPiecesCount;
                            final cardCount = items.length;
                            final countDisplay = totalPieces > 0
                                ? totalPieces
                                : cardCount;

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    AppText(
                                      'ITEMS AT SITE',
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
                                        color: AppColors.primary,
                                        borderRadius: BorderRadius.circular(10.r),
                                      ),
                                      child: AppText(
                                        '$countDisplay',
                                        size: 10,
                                        color: Colors.white,
                                        weight: FontWeight.w700,
                                        family: context.fontBold,
                                      ),
                                    ),
                                    if (totalPieces > cardCount) ...[
                                      8.wBox,
                                      AppText(
                                        '($cardCount products • $totalPieces pieces)',
                                        size: 11,
                                        color: AppColors.textCaption,
                                        family: context.fontRegular,
                                      ),
                                    ],
                                  ],
                                ),
                                12.hBox,
                              ],
                            );
                          }),

                          // ── Item Verdicts List / Empty State ───────────────────────
                          Obx(() {
                            final items = ctrl.filteredVerdicts;
                            final issues = ctrl.filteredIssueVerdicts;
                            if (items.isEmpty) {
                              if (issues.isNotEmpty) {
                                return const SizedBox.shrink();
                              }
                              final isFiltered =
                                  ctrl.searchQuery.value.isNotEmpty ||
                                  ctrl.statusFilter.value != 'all';
                              return Container(
                                width: double.infinity,
                                padding: EdgeInsets.symmetric(
                                  vertical: 28.h,
                                  horizontal: 16.w,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16.r),
                                  border: Border.all(color: AppColors.divider),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      padding: EdgeInsets.all(10.w),
                                      decoration: const BoxDecoration(
                                        color: Color(0xFFF8FAFC),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        isFiltered
                                            ? Icons.search_off_rounded
                                            : Icons.inventory_2_outlined,
                                        size: 28.w,
                                        color: AppColors.textCaption,
                                      ),
                                    ),
                                    10.hBox,
                                    Text(
                                      isFiltered
                                          ? 'No items matched current filter / search.'
                                          : 'No items are at the site right now.',
                                      style: TextStyle(
                                        fontSize: 13.sp,
                                        color: AppColors.textMuted,
                                        fontFamily: context.fontRegular,
                                      ),
                                    ),
                                    if (isFiltered) ...[
                                      10.hBox,
                                      TextButton(
                                        onPressed: () {
                                          ctrl.clearSearch();
                                          ctrl.statusFilter.value = 'all';
                                        },
                                        child: const Text('Reset Filters'),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            }

                            return ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: items.length,
                              separatorBuilder: (_, __) => 10.hBox,
                              itemBuilder: (ctx, index) {
                                return _VerificationItemCard(
                                  verdict: items[index],
                                  index: index,
                                  ctrl: ctrl,
                                );
                              },
                            );
                          }),
                          24.hBox,
                        ],
                      ),
                    ),
                  ),

                  // ── Bottom Submit Button ─────────────────────────────────────────
                  _buildBottomSubmitBar(context, ctrl),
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
                              'Submitting Site Verification',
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
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
                    Icons.verified_user_outlined,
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
                _buildStageBadge(context, ws.stage),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.divider),
          Padding(
            padding: EdgeInsets.all(14.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildWebHeaderDetailRow(
                  context,
                  icon: Icons.person_outline_rounded,
                  iconColor: const Color(0xFF3B82F6),
                  label: 'Customer',
                  value: site.customer?.displayName ?? 'N/A',
                ),
                8.hBox,
                _buildWebHeaderDetailRow(
                  context,
                  icon: Icons.phone_outlined,
                  iconColor: const Color(0xFF10B981),
                  label: 'Mobile',
                  value: site.mobile ?? 'N/A',
                ),
                8.hBox,
                _buildWebHeaderDetailRow(
                  context,
                  icon: Icons.calendar_today_outlined,
                  iconColor: const Color(0xFF8B5CF6),
                  label: 'Event Date',
                  value: site.displayDates,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWebHeaderDetailRow(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, size: 15.w, color: iconColor),
        8.wBox,
        Text(
          '$label: ',
          style: TextStyle(
            fontSize: 12.sp,
            color: const Color(0xFF6B7280),
            fontFamily: context.fontRegular,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 12.5.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.textH1,
              fontFamily: context.fontBold,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildStageBadge(BuildContext context, String stage) {
    Color bg;
    Color fg;
    String text;

    final s = stage.toLowerCase();
    if (s == 'inventory_settled') {
      bg = const Color(0xFFDCFCE7);
      fg = const Color(0xFF15803D);
      text = 'Inventory Settled';
    } else if (s == 'closed' || s == 'completed') {
      bg = const Color(0xFFDCFCE7);
      fg = const Color(0xFF15803D);
      text = 'Closed';
    } else if (s == 'return_verified' || s == 'return_verification') {
      bg = const Color(0xFFF3E8FF);
      fg = const Color(0xFF6B21A8);
      text = 'Return Verified';
    } else if (s == 'ongoing' || s == 'rented' || s == 'active') {
      bg = const Color(0xFFDBEAFE);
      fg = const Color(0xFF1D4ED8);
      text = 'Ongoing';
    } else {
      bg = const Color(0xFFE0F2FE);
      fg = const Color(0xFF0369A1);
      text = 'Upcoming';
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.sp,
          fontWeight: FontWeight.w700,
          color: fg,
          fontFamily: context.fontBold,
        ),
      ),
    );
  }

  // ── Summary Badges ─────────────────────────────────────────────────────────
  Widget _buildSummaryBadges(
    BuildContext context,
    VerificationController ctrl,
  ) {
    return Obx(
      () => Row(
        children: [
          if (ctrl.pendingCount > 0) ...[
            _SummaryChip(
              icon: Icons.hourglass_top_rounded,
              label: '${ctrl.pendingCount} Pending',
              bgColor: const Color(0xFFF1F5F9),
              fgColor: const Color(0xFF475569),
            ),
            6.wBox,
          ],
          _SummaryChip(
            icon: Icons.check_circle_outline_rounded,
            label: '${ctrl.okCount} OK',
            bgColor: const Color(0xFFDCFCE7),
            fgColor: const Color(0xFF15803D),
          ),
          6.wBox,
          _SummaryChip(
            icon: Icons.warning_amber_rounded,
            label: '${ctrl.damagedCount} Damaged',
            bgColor: const Color(0xFFFEF3C7),
            fgColor: const Color(0xFFB45309),
          ),
          6.wBox,
          _SummaryChip(
            icon: Icons.cancel_outlined,
            label: '${ctrl.missingCount} Missing',
            bgColor: const Color(0xFFFEE2E2),
            fgColor: const Color(0xFFB91C1C),
          ),
        ],
      ),
    );
  }

  // ── Bottom Submit Bar ──────────────────────────────────────────────────────
  Widget _buildBottomSubmitBar(
    BuildContext context,
    VerificationController ctrl,
  ) {
    return const SizedBox.shrink();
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
        padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10.r),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: fgColor, size: 13.w),
            3.wBox,
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 10.5.sp,
                  fontWeight: FontWeight.w700,
                  color: fgColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Item Verification Card ──────────────────────────────────────────────────
class _VerificationItemCard extends StatelessWidget {
  final ItemVerdict verdict;
  final int index;
  final VerificationController ctrl;
  final bool isIssueCard;

  const _VerificationItemCard({
    required this.verdict,
    required this.index,
    required this.ctrl,
    this.isIssueCard = false,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final result = verdict.result.value;
      final isExpanded = verdict.isExpanded.value;
      final isHighlighted = ctrl.highlightedItemId.value == verdict.sanitizedId;

      Color borderColor;
      Color cardBg;
      switch (result) {
        case VerdictResult.ok:
          borderColor = const Color(0xFF16A34A);
          cardBg = const Color(0xFFF0FDF4);
          break;
        case VerdictResult.damaged:
          borderColor = const Color(0xFFD97706);
          cardBg = const Color(0xFFFFFBEB);
          break;
        case VerdictResult.missing:
          borderColor = const Color(0xFFDC2626);
          cardBg = const Color(0xFFFEF2F2);
          break;
        case null:
          borderColor = const Color(0xFFE2E8F0);
          cardBg = Colors.white;
          break;
      }

      if (isHighlighted) {
        borderColor = AppColors.primary;
        cardBg = AppColors.primary.withValues(alpha: 0.05);
      }

      final isBox = verdict.item.kind == 'box';
      final isUnit =
          verdict.item.kind == 'unit' || verdict.item.kind == 'unit_product';

      return AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: borderColor,
            width: isHighlighted ? 2.0 : (result != null ? 1.5 : 1.2),
          ),
          boxShadow: [
            BoxShadow(
              color: isHighlighted
                  ? AppColors.primary.withValues(alpha: 0.18)
                  : (result != null
                        ? borderColor.withValues(alpha: 0.08)
                        : Colors.black.withValues(alpha: 0.02)),
              blurRadius: isHighlighted ? 12 : 8,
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
                  // Product / Box / Unit image
                  Container(
                    width: 42.w,
                    height: 42.w,
                    decoration: BoxDecoration(
                      color: isBox
                          ? const Color(0xFFF3E8FF)
                          : (isUnit
                                ? const Color(0xFFEFF6FF)
                                : AppColors.surface),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: isBox
                            ? const Color(0xFFE9D5FF)
                            : (isUnit
                                  ? const Color(0xFFDBEAFE)
                                  : AppColors.divider),
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        isBox
                            ? Icons.inventory_2_outlined
                            : (isUnit
                                  ? Icons.sell_outlined
                                  : Icons.category_outlined),
                        size: 20.w,
                        color: isBox
                            ? const Color(0xFF7C3AED)
                            : (isUnit
                                  ? const Color(0xFF2563EB)
                                  : AppColors.textCaption),
                      ),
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
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6.w,
                          runSpacing: 4.h,
                          children: [
                            if (verdict.item.effectiveUnitCode != null &&
                                verdict.item.effectiveUnitCode!.isNotEmpty)
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 6.w,
                                  vertical: 1.h,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(4.r),
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: Text(
                                  verdict.item.effectiveUnitCode!,
                                  style: TextStyle(
                                    fontSize: 10.sp,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textH1,
                                  ),
                                ),
                              ),
                            if (verdict.item.code.isNotEmpty)
                              Text(
                                verdict.item.code,
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            // KIND BADGE: BOX / UNIT / PRODUCT
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 6.w,
                                vertical: 2.h,
                              ),
                              decoration: BoxDecoration(
                                color: isBox
                                    ? const Color(0xFFF3E8FF)
                                    : (isUnit
                                          ? const Color(0xFFEFF6FF)
                                          : const Color(0xFFF1F5F9)),
                                borderRadius: BorderRadius.circular(6.r),
                              ),
                              child: Text(
                                isBox ? 'BOX' : (isUnit ? 'UNIT' : 'PRODUCT'),
                                style: TextStyle(
                                  fontSize: 9.sp,
                                  fontWeight: FontWeight.w700,
                                  color: isBox
                                      ? const Color(0xFF7C3AED)
                                      : (isUnit
                                            ? const Color(0xFF2563EB)
                                            : const Color(0xFF475569)),
                                ),
                              ),
                            ),
                            // QUANTITY BADGE
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 6.w,
                                vertical: 1.h,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(6.r),
                              ),
                              child: Text(
                                isBox
                                    ? '${verdict.totalQty} Box'
                                    : (isUnit
                                          ? '${verdict.totalQty} Unit'
                                          : 'Qty: ${verdict.totalQty}'),
                                style: TextStyle(
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textH2,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (verdict.isIssue) ...[
                          4.hBox,
                          InkWell(
                            onTap: () => verdict.showIssueDetails.toggle(),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Reported ${verdict.issue?.issueKind ?? "damaged"} · ${verdict.issue?.openedAt.split("T").first ?? ""}',
                                    style: TextStyle(
                                      fontSize: 11.sp,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFFC2410C),
                                    ),
                                  ),
                                ),
                                Obx(
                                  () => Icon(
                                    verdict.showIssueDetails.value
                                        ? Icons.keyboard_arrow_up_rounded
                                        : Icons.keyboard_arrow_down_rounded,
                                    size: 20.w,
                                    color: const Color(0xFFC2410C),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Obx(() {
                            if (!verdict.showIssueDetails.value) {
                              return const SizedBox.shrink();
                            }
                            if (verdict.issue == null ||
                                ((verdict.issue!.damageDescription == null ||
                                        verdict.issue!.damageDescription!
                                            .trim()
                                            .isEmpty) &&
                                    verdict.issue!.damageEvidence.isEmpty)) {
                              return const SizedBox.shrink();
                            }
                            return Container(
                              width: double.infinity,
                              margin: EdgeInsets.only(top: 4.h),
                              padding: EdgeInsets.all(10.w),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF9C3),
                                borderRadius: BorderRadius.circular(8.r),
                                border: Border.all(
                                  color: const Color(0xFFFDE047),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (verdict.issue!.damageDescription !=
                                          null &&
                                      verdict.issue!.damageDescription!
                                          .trim()
                                          .isNotEmpty) ...[
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Icon(
                                          Icons.warning_amber_rounded,
                                          size: 14.sp,
                                          color: const Color(0xFF854D0E),
                                        ),
                                        4.wBox,
                                        Expanded(
                                          child: Text(
                                            verdict.issue!.damageDescription!
                                                .trim(),
                                            style: TextStyle(
                                              fontSize: 11.sp,
                                              color: const Color(0xFF713F12),
                                              fontFamily: context.fontRegular,
                                            ),
                                            maxLines: 3,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  if (verdict
                                      .issue!
                                      .damageEvidence
                                      .isNotEmpty) ...[
                                    4.hBox,
                                    Text(
                                      '${verdict.issue!.damageEvidence.length} damage photo${verdict.issue!.damageEvidence.length != 1 ? 's' : ''} recorded',
                                      style: TextStyle(
                                        fontSize: 10.sp,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFFA16207),
                                      ),
                                    ),
                                    6.hBox,
                                    Wrap(
                                      spacing: 6.w,
                                      runSpacing: 6.h,
                                      children: List.generate(
                                        verdict.issue!.damageEvidence.length,
                                        (imgIndex) {
                                          final imgUrl = verdict
                                              .issue!
                                              .damageEvidence[imgIndex];
                                          return GestureDetector(
                                            onTap: () => _openImageViewer(
                                              context,
                                              verdict.issue!.damageEvidence,
                                              imgIndex,
                                            ),
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(6.r),
                                              child: CachedNetworkImage(
                                                imageUrl: imgUrl,
                                                width: 48.w,
                                                height: 48.w,
                                                fit: BoxFit.cover,
                                                placeholder: (context, url) =>
                                                    Container(
                                                      width: 48.w,
                                                      height: 48.w,
                                                      color: const Color(
                                                        0xFFFEF08A,
                                                      ),
                                                      child: const Center(
                                                        child: SizedBox(
                                                          width: 14,
                                                          height: 14,
                                                          child:
                                                              CircularProgressIndicator(
                                                                strokeWidth: 2,
                                                                color: Color(
                                                                  0xFF854D0E,
                                                                ),
                                                              ),
                                                        ),
                                                      ),
                                                    ),
                                                errorWidget:
                                                    (
                                                      context,
                                                      url,
                                                      error,
                                                    ) => Container(
                                                      width: 48.w,
                                                      height: 48.w,
                                                      color: const Color(
                                                        0xFFFEF08A,
                                                      ),
                                                      child: Icon(
                                                        Icons
                                                            .broken_image_outlined,
                                                        size: 18.w,
                                                        color: const Color(
                                                          0xFF854D0E,
                                                        ),
                                                      ),
                                                    ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          }),
                        ],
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
                    onTap: () async {
                      if (verdict.serverResult.value == VerdictResult.ok) {
                        return;
                      }
                      if (verdict.totalQty <= 1) {
                        await showVerificationItemConfirmDialog(
                          context: context,
                          ctrl: ctrl,
                          verdict: verdict,
                          result: VerdictResult.ok,
                          quantity: verdict.totalQty,
                        );
                      } else {
                        final targetIndex = isIssueCard
                            ? ctrl.issueVerdicts.indexOf(verdict)
                            : ctrl.verdicts.indexOf(verdict);
                        if (targetIndex != -1) {
                          ctrl.setVerdict(
                            targetIndex,
                            VerdictResult.ok,
                            isIssue: isIssueCard,
                          );
                        }
                      }
                    },
                  ),
                  8.wBox,
                  _VerdictButton(
                    label: 'Dmg',
                    icon: Icons.warning_amber_rounded,
                    isSelected: result == VerdictResult.damaged,
                    bgColor: const Color(0xFFFEF3C7),
                    fgColor: const Color(0xFFB45309),
                    onTap: () {
                      if (verdict.serverResult.value == VerdictResult.damaged) {
                        return;
                      }
                      final targetIndex = isIssueCard
                          ? ctrl.issueVerdicts.indexOf(verdict)
                          : ctrl.verdicts.indexOf(verdict);
                      if (targetIndex != -1) {
                        ctrl.setVerdict(
                          targetIndex,
                          VerdictResult.damaged,
                          isIssue: isIssueCard,
                        );
                      }
                    },
                  ),
                  8.wBox,
                  _VerdictButton(
                    label: 'Miss',
                    icon: Icons.cancel_outlined,
                    isSelected: result == VerdictResult.missing,
                    bgColor: const Color(0xFFFEE2E2),
                    fgColor: const Color(0xFFB91C1C),
                    onTap: () async {
                      if (verdict.serverResult.value == VerdictResult.missing) {
                        return;
                      }
                      if (verdict.totalQty <= 1) {
                        await showVerificationItemConfirmDialog(
                          context: context,
                          ctrl: ctrl,
                          verdict: verdict,
                          result: VerdictResult.missing,
                          quantity: verdict.totalQty,
                        );
                      } else {
                        final targetIndex = isIssueCard
                            ? ctrl.issueVerdicts.indexOf(verdict)
                            : ctrl.verdicts.indexOf(verdict);
                        if (targetIndex != -1) {
                          ctrl.setVerdict(
                            targetIndex,
                            VerdictResult.missing,
                            isIssue: isIssueCard,
                          );
                        }
                      }
                    },
                  ),
                ],
              ),
            ),

            // ── Box Contents Accordion / Toggle ─────────────────────────────
            if (verdict.item.contents.isNotEmpty) ...[
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              InkWell(
                onTap: () => verdict.showContents.toggle(),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 10.h,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        verdict.showContents.value
                            ? Icons.keyboard_arrow_down_rounded
                            : Icons.keyboard_arrow_right_rounded,
                        size: 20.sp,
                        color: const Color(0xFF2563EB),
                      ),
                      4.wBox,
                      Text(
                        'Contents (${verdict.item.contents.length})',
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF2563EB),
                        ),
                      ),
                      const Spacer(),
                      if (verdict.overrideCount > 0)
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 2.h,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(10.r),
                            border: Border.all(color: const Color(0xFFFCA5A5)),
                          ),
                          child: Text(
                            '${verdict.overrideCount} override${verdict.overrideCount != 1 ? 's' : ''}',
                            style: TextStyle(
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFFDC2626),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (verdict.showContents.value)
                Container(
                  color: const Color(0xFFF8FAFC),
                  padding: EdgeInsets.fromLTRB(12.w, 4.h, 12.w, 10.h),
                  child: Column(
                    children: verdict.boxContentVerdicts.map((cv) {
                      return _buildBoxContentCard(context, cv);
                    }).toList(),
                  ),
                ),
            ],

            // ── Expanded Form (Recovered / Damaged / Missing Details) ─────
            if (result != null && isExpanded) ...[
              if (result != verdict.serverResult.value) ...[
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: EdgeInsets.all(14.w),
                  child: result == VerdictResult.ok
                      ? _buildOkForm(context)
                      : (result == VerdictResult.damaged
                            ? _buildDamagedForm(context)
                            : _buildMissingForm(context)),
                ),
              ],
            ],
          ],
        ),
      );
    });
  }

  Widget _buildBoxContentCard(BuildContext context, BoxContentVerdict cv) {
    return Obx(() {
      final currentRes = cv.result.value;
      return Container(
        margin: EdgeInsets.only(bottom: 8.h),
        padding: EdgeInsets.all(10.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(
            color: currentRes != null
                ? const Color(0xFF93C5FD)
                : const Color(0xFFE2E8F0),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cv.content.name,
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textH1,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      2.hBox,
                      Row(
                        children: [
                          if (cv.content.unitCode != null &&
                              cv.content.unitCode!.isNotEmpty) ...[
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 4.w,
                                vertical: 1.h,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(4.r),
                                border: Border.all(
                                  color: const Color(0xFFE2E8F0),
                                ),
                              ),
                              child: Text(
                                cv.content.unitCode!,
                                style: TextStyle(
                                  fontSize: 9.sp,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textH2,
                                ),
                              ),
                            ),
                            4.wBox,
                          ],
                          Text(
                            'Qty: ${cv.content.quantity}',
                            style: TextStyle(
                              fontSize: 10.sp,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (currentRes != null)
                  InkWell(
                    onTap: () => cv.result.value = null,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 4.w,
                        vertical: 2.h,
                      ),
                      child: Text(
                        'Clear override',
                        style: TextStyle(
                          fontSize: 10.5.sp,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF2563EB),
                        ),
                      ),
                    ),
                  )
                else
                  Text(
                    'Follows box',
                    style: TextStyle(
                      fontSize: 10.sp,
                      color: AppColors.textCaption,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
              ],
            ),
            8.hBox,
            Row(
              children: [
                _MiniVerdictBtn(
                  label: 'OK',
                  icon: Icons.check_circle_outline_rounded,
                  isSelected: currentRes == VerdictResult.ok,
                  bgColor: const Color(0xFFDCFCE7),
                  fgColor: const Color(0xFF15803D),
                  onTap: () {
                    cv.result.value = VerdictResult.ok;
                    cv.damagedQty.value = 0;
                    cv.missingQty.value = 0;
                  },
                ),
                6.wBox,
                _MiniVerdictBtn(
                  label: 'Dmg',
                  icon: Icons.warning_amber_rounded,
                  isSelected: currentRes == VerdictResult.damaged,
                  bgColor: const Color(0xFFFEF3C7),
                  fgColor: const Color(0xFFB45309),
                  onTap: () {
                    cv.result.value = VerdictResult.damaged;
                    if (cv.damagedQty.value <= 0) {
                      cv.damagedQty.value = cv.content.quantity > 0
                          ? cv.content.quantity
                          : 1;
                    }
                    cv.missingQty.value = 0;
                  },
                ),
                6.wBox,
                _MiniVerdictBtn(
                  label: 'Miss',
                  icon: Icons.cancel_outlined,
                  isSelected: currentRes == VerdictResult.missing,
                  bgColor: const Color(0xFFFEE2E2),
                  fgColor: const Color(0xFFB91C1C),
                  onTap: () {
                    cv.result.value = VerdictResult.missing;
                    if (cv.missingQty.value <= 0) {
                      cv.missingQty.value = cv.content.quantity > 0
                          ? cv.content.quantity
                          : 1;
                    }
                    cv.damagedQty.value = 0;
                  },
                ),
              ],
            ),
            if (currentRes == VerdictResult.damaged) ...[
              8.hBox,
              Row(
                children: [
                  AppText(
                    'Quantity',
                    size: 11,
                    color: AppColors.textH2,
                    weight: FontWeight.w600,
                  ),
                  const Spacer(),
                  _QtyCounter(
                    value: cv.damagedQty,
                    maxVal: cv.content.quantity,
                  ),
                ],
              ),
              6.hBox,
              _DamageDescriptionField(
                description: cv.damageDescription,
                hintText: 'Describe the damage...',
              ),
              8.hBox,
              _buildBoxContentPhotosSection(context, cv),
            ],
            if (currentRes == VerdictResult.missing) ...[
              8.hBox,
              Row(
                children: [
                  AppText(
                    'Quantity',
                    size: 11,
                    color: AppColors.textH2,
                    weight: FontWeight.w600,
                  ),
                  const Spacer(),
                  _QtyCounter(
                    value: cv.missingQty,
                    maxVal: cv.content.quantity,
                  ),
                ],
              ),
            ],
          ],
        ),
      );
    });
  }

  // ── OK Form ─────────────────────────────────────────────────────────────
  Widget _buildOkForm(BuildContext context) {
    if (verdict.totalQty <= 1) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AppText(
              'OK Qty',
              size: 12,
              color: AppColors.textH2,
              weight: FontWeight.w600,
              family: context.fontSemiBold,
            ),
            const Spacer(),
            _QtyCounter(
              value: verdict.okQty,
              maxVal: verdict.totalQty,
              onChanged: () {
                if (verdict.isAlreadyVerified) {
                  verdict.isModifiedByUser.value = true;
                }
              },
            ),
          ],
        ),
        12.hBox,
        SizedBox(
          width: double.infinity,
          height: 40.h,
          child: ElevatedButton.icon(
            onPressed: () async {
              await showVerificationItemConfirmDialog(
                context: context,
                ctrl: ctrl,
                verdict: verdict,
                result: VerdictResult.ok,
                quantity: verdict.okQty.value,
              );
            },
            icon: const Icon(
              Icons.check_circle_outline_rounded,
              size: 16,
              color: Colors.white,
            ),
            label: Text(
              'Confirm & Save OK',
              style: TextStyle(
                fontSize: 13.sp,
                fontFamily: context.fontBold,
                color: Colors.white,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF16A34A),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── Damaged Form ─────────────────────────────────────────────────────────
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

        // Damage Description
        Row(
          children: [
            AppText(
              'Damage Description',
              size: 12,
              color: AppColors.textH2,
              weight: FontWeight.w600,
              family: context.fontSemiBold,
            ),
            AppText(
              ' *',
              size: 12,
              color: const Color(0xFFDC2626),
              weight: FontWeight.w600,
              family: context.fontSemiBold,
            ),
          ],
        ),
        6.hBox,
        _DamageDescriptionField(
          description: verdict.damageDescription,
          hintText: 'Describe the damage...',
        ),
        12.hBox,

        // Photos Section
        _buildPhotosSection(context),
        12.hBox,

        // Save Damaged Button
        SizedBox(
          width: double.infinity,
          height: 40.h,
          child: ElevatedButton.icon(
            onPressed: () async {
              if (verdict.damageDescription.value.trim().isEmpty) {
                showToast('Please enter a damage description', isError: true);
                return;
              }
              await showVerificationItemConfirmDialog(
                context: context,
                ctrl: ctrl,
                verdict: verdict,
                result: VerdictResult.damaged,
                quantity: verdict.damagedQty.value,
                damageDescription: verdict.damageDescription.value,
                photoPaths: verdict.photoLocalPaths,
              );
            },
            icon: const Icon(
              Icons.warning_amber_rounded,
              size: 16,
              color: Colors.white,
            ),
            label: Text(
              'Confirm & Save Damaged',
              style: TextStyle(
                fontSize: 13.sp,
                fontFamily: context.fontBold,
                color: Colors.white,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD97706),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── Missing Form ─────────────────────────────────────────────────────────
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

        // Save Missing Button
        SizedBox(
          width: double.infinity,
          height: 40.h,
          child: ElevatedButton.icon(
            onPressed: () async {
              await showVerificationItemConfirmDialog(
                context: context,
                ctrl: ctrl,
                verdict: verdict,
                result: VerdictResult.missing,
                quantity: verdict.missingQty.value,
              );
            },
            icon: const Icon(
              Icons.cancel_outlined,
              size: 16,
              color: Colors.white,
            ),
            label: Text(
              'Confirm & Save Missing',
              style: TextStyle(
                fontSize: 13.sp,
                fontFamily: context.fontBold,
                color: Colors.white,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── Photo Thumbnails & Add Button ────────────────────────────────────────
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
        Obx(
          () => SizedBox(
            height: 72.h,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                // Existing photos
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
                              child: const Icon(Icons.broken_image_outlined),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 2.h,
                          right: 2.w,
                          child: InkWell(
                            onTap: () => ctrl.removePhoto(
                              index,
                              pIdx,
                              isIssue: isIssueCard,
                            ),
                            child: Container(
                              padding: EdgeInsets.all(2.w),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.close_rounded,
                                size: 14.w,
                                color: Colors.red,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),

                // Add photo button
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
                        border: Border.all(
                          color: const Color(0xFFE2E8F0),
                          style: BorderStyle.solid,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_a_photo_outlined,
                            size: 20.w,
                            color: AppColors.textCaption,
                          ),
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
          ),
        ),
      ],
    );
  }

  void _pickImage(BuildContext context) {
    // Show bottom sheet to choose camera or gallery
    Get.bottomSheet(
      Container(
        padding: EdgeInsets.all(20.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        ),
        child: SafeArea(
          top: false,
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
                leading: const Icon(
                  Icons.camera_alt_outlined,
                  color: AppColors.primary,
                ),
                title: const Text('Take Photo'),
                onTap: () {
                  Get.back();
                  _captureFromCamera();
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: Color(0xFF2563EB),
                ),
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
      ),
    );
  }

  void _captureFromCamera() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
      );
      if (image != null) {
        ctrl.addPhotoPath(index, image.path, isIssue: isIssueCard);
      }
    } catch (e) {
      log('Error capturing photo from camera: $e');
      showToast('Failed to capture photo', isError: true);
    }
  }

  void _pickFromGallery() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (image != null) {
        ctrl.addPhotoPath(index, image.path, isIssue: isIssueCard);
      }
    } catch (e) {
      log('Error picking photo from gallery: $e');
      showToast('Failed to pick photo from gallery', isError: true);
    }
  }

  void _pickBoxContentImage(BuildContext context, BoxContentVerdict cv) {
    Get.bottomSheet(
      Container(
        padding: EdgeInsets.all(20.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Add Damage Photo (${cv.content.name})',
                style: TextStyle(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textH1,
                ),
              ),
              16.hBox,
              ListTile(
                leading: const Icon(
                  Icons.camera_alt_outlined,
                  color: AppColors.primary,
                ),
                title: const Text('Take Photo'),
                onTap: () async {
                  Get.back();
                  try {
                    final picker = ImagePicker();
                    final img = await picker.pickImage(
                      source: ImageSource.camera,
                      imageQuality: 80,
                    );
                    if (img != null) {
                      if (cv.photoLocalPaths.length < 5) {
                        cv.photoLocalPaths.add(img.path);
                        if (!verdict.photoLocalPaths.contains(img.path)) {
                          verdict.photoLocalPaths.add(img.path);
                        }
                      } else {
                        showToast('Maximum 5 photos per item', isError: true);
                      }
                    }
                  } catch (e) {
                    showToast('Failed to capture photo: $e', isError: true);
                  }
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: Color(0xFF2563EB),
                ),
                title: const Text('Choose from Gallery'),
                onTap: () async {
                  Get.back();
                  try {
                    final picker = ImagePicker();
                    final img = await picker.pickImage(
                      source: ImageSource.gallery,
                      imageQuality: 80,
                    );
                    if (img != null) {
                      if (cv.photoLocalPaths.length < 5) {
                        cv.photoLocalPaths.add(img.path);
                        if (!verdict.photoLocalPaths.contains(img.path)) {
                          verdict.photoLocalPaths.add(img.path);
                        }
                      } else {
                        showToast('Maximum 5 photos per item', isError: true);
                      }
                    }
                  } catch (e) {
                    showToast('Failed to pick photo: $e', isError: true);
                  }
                },
              ),
              8.hBox,
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBoxContentPhotosSection(
    BuildContext context,
    BoxContentVerdict cv,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Obx(
          () => AppText(
            'Photos (${cv.photoLocalPaths.length}/5)',
            size: 11,
            color: AppColors.textH2,
            weight: FontWeight.w600,
            family: context.fontSemiBold,
          ),
        ),
        6.hBox,
        Obx(
          () => SizedBox(
            height: 60.h,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                ...List.generate(cv.photoLocalPaths.length, (pIdx) {
                  final path = cv.photoLocalPaths[pIdx];
                  return Padding(
                    padding: EdgeInsets.only(right: 6.w),
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8.r),
                          child: Image.file(
                            File(path),
                            width: 60.w,
                            height: 60.h,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 60.w,
                              height: 60.h,
                              color: const Color(0xFFF1F5F9),
                              child: const Icon(Icons.broken_image_outlined),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 2.h,
                          right: 2.w,
                          child: InkWell(
                            onTap: () {
                              final removed = cv.photoLocalPaths.removeAt(pIdx);
                              verdict.photoLocalPaths.remove(removed);
                            },
                            child: Container(
                              padding: EdgeInsets.all(2.w),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.close_rounded,
                                size: 12.w,
                                color: Colors.red,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                if (cv.photoLocalPaths.length < 5)
                  InkWell(
                    onTap: () => _pickBoxContentImage(context, cv),
                    borderRadius: BorderRadius.circular(8.r),
                    child: Container(
                      width: 60.w,
                      height: 60.h,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8.r),
                        border: Border.all(
                          color: const Color(0xFFE2E8F0),
                          style: BorderStyle.solid,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_a_photo_outlined,
                            size: 16.w,
                            color: AppColors.textCaption,
                          ),
                          2.hBox,
                          Text(
                            'Add',
                            style: TextStyle(
                              fontSize: 9.sp,
                              color: AppColors.textCaption,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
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
  final VoidCallback? onChanged;

  const _QtyCounter({required this.value, required this.maxVal, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _counterBtn(
            icon: Icons.remove_rounded,
            onTap: () {
              if (value.value > 1) {
                value.value--;
                onChanged?.call();
              }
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
              if (value.value < maxVal) {
                value.value++;
                onChanged?.call();
              }
            },
          ),
        ],
      ),
    );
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

class _MiniVerdictBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final Color bgColor;
  final Color fgColor;
  final VoidCallback onTap;

  const _MiniVerdictBtn({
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
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: EdgeInsets.symmetric(vertical: 5.h),
          decoration: BoxDecoration(
            color: isSelected ? bgColor : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(6.r),
            border: Border.all(
              color: isSelected ? fgColor : const Color(0xFFE2E8F0),
              width: isSelected ? 1.2 : 0.8,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 11.sp,
                color: isSelected ? fgColor : AppColors.textCaption,
              ),
              3.wBox,
              Text(
                label,
                style: TextStyle(
                  fontSize: 10.sp,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? fgColor : AppColors.textCaption,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Two-way Reactive Damage Description Field ────────────────────────────────
class _DamageDescriptionField extends StatefulWidget {
  final RxString description;
  final String hintText;

  const _DamageDescriptionField({
    required this.description,
    this.hintText = 'Describe the damage...',
  });

  @override
  State<_DamageDescriptionField> createState() =>
      _DamageDescriptionFieldState();
}

class _DamageDescriptionFieldState extends State<_DamageDescriptionField> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.description.value);
  }

  @override
  void didUpdateWidget(covariant _DamageDescriptionField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.description != oldWidget.description) {
      _controller.text = widget.description.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final currentVal = widget.description.value;
      if (_controller.text != currentVal) {
        _controller.value = _controller.value.copyWith(
          text: currentVal,
          selection: TextSelection.collapsed(offset: currentVal.length),
        );
      }
      return TextField(
        controller: _controller,
        onChanged: (val) {
          widget.description.value = val;
        },
        maxLines: 2,
        style: TextStyle(fontSize: 12.sp),
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        decoration: InputDecoration(
          hintText: widget.hintText,
          hintStyle: TextStyle(fontSize: 12.sp, color: AppColors.textCaption),
          filled: true,
          fillColor: const Color(0xFFF8FAFC),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8.r),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8.r),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8.r),
            borderSide: const BorderSide(color: Color(0xFF2563EB)),
          ),
          contentPadding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
        ),
      );
    });
  }
}

void _openImageViewer(
  BuildContext context,
  List<String> images,
  int initialIndex,
) {
  showDialog(
    context: context,
    builder: (ctx) {
      final pageController = PageController(initialPage: initialIndex);
      final currentIdx = initialIndex.obs;

      return Dialog(
        backgroundColor: Colors.black.withValues(alpha: 0.95),
        insetPadding: EdgeInsets.zero,
        child: Stack(
          children: [
            PageView.builder(
              controller: pageController,
              itemCount: images.length,
              onPageChanged: (idx) => currentIdx.value = idx,
              itemBuilder: (context, index) {
                return InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 4.0,
                  child: Center(
                    child: CachedNetworkImage(
                      imageUrl: images[index],
                      fit: BoxFit.contain,
                      placeholder: (context, url) => const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                      errorWidget: (context, url, error) => const Center(
                        child: Icon(
                          Icons.broken_image_outlined,
                          color: Colors.white,
                          size: 48,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            Positioned(
              top: 40.h,
              right: 16.w,
              child: IconButton(
                icon: const Icon(
                  Icons.close_rounded,
                  color: Colors.white,
                  size: 28,
                ),
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ),
            if (images.length > 1)
              Positioned(
                bottom: 30.h,
                left: 0,
                right: 0,
                child: Center(
                  child: Obx(
                    () => Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 6.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Text(
                        '${currentIdx.value + 1} / ${images.length}',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}

// ── Verification Confirmation Dialog ─────────────────────────────────────────
// ignore: unused_element
void _showVerificationConfirmDialog({
  required BuildContext context,
  required VerificationController ctrl,
  required bool isWarehouse,
}) {
  final siteName = ctrl.workspace.value?.site.name ?? '';
  final customerName = ctrl.workspace.value?.site.customer?.displayName ?? '';
  final themeColor = isWarehouse ? const Color(0xFF6B21A8) : AppColors.primary;
  final titleText = isWarehouse
      ? 'Confirm Warehouse Verification'
      : 'Confirm Site Verification';
  Get.dialog(
    Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24.r)),
      backgroundColor: Colors.white,
      elevation: 10,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 20.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top Shield Icon Avatar
            Container(
              width: 64.w,
              height: 64.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: themeColor.withValues(alpha: 0.1),
                border: Border.all(
                  color: themeColor.withValues(alpha: 0.25),
                  width: 2,
                ),
              ),
              child: Center(
                child: Icon(
                  isWarehouse
                      ? Icons.warehouse_rounded
                      : Icons.verified_user_rounded,
                  size: 30.w,
                  color: themeColor,
                ),
              ),
            ),
            16.hBox,

            // Title
            Text(
              titleText,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.w800,
                color: AppColors.textH1,
                fontFamily: context.fontBold,
              ),
            ),
            8.hBox,

            // Summary Breakdown Card
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  if (siteName.isNotEmpty) ...[
                    Row(
                      children: [
                        Icon(
                          Icons.business_rounded,
                          size: 14.w,
                          color: AppColors.textCaption,
                        ),
                        6.wBox,
                        Expanded(
                          child: Text(
                            siteName,
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textH1,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    if (customerName.isNotEmpty) ...[
                      4.hBox,
                      Row(
                        children: [
                          Icon(
                            Icons.person_outline_rounded,
                            size: 14.w,
                            color: AppColors.textCaption,
                          ),
                          6.wBox,
                          Expanded(
                            child: Text(
                              customerName,
                              style: TextStyle(
                                fontSize: 11.sp,
                                color: AppColors.textMuted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                    10.hBox,
                    const Divider(height: 1, color: Color(0xFFE2E8F0)),
                    10.hBox,
                  ],
                  Obx(
                    () => Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _buildDialogCountBadge(
                                'OK',
                                ctrl.okCount,
                                const Color(0xFF15803D),
                                const Color(0xFFDCFCE7),
                              ),
                            ),
                            8.wBox,
                            Expanded(
                              child: _buildDialogCountBadge(
                                'Damaged',
                                ctrl.damagedCount,
                                const Color(0xFFB45309),
                                const Color(0xFFFEF3C7),
                              ),
                            ),
                            8.wBox,
                            Expanded(
                              child: _buildDialogCountBadge(
                                'Missing',
                                ctrl.missingCount,
                                const Color(0xFFB91C1C),
                                const Color(0xFFFEE2E2),
                              ),
                            ),
                          ],
                        ),
                        if (ctrl.pendingCount > 0) ...[
                          8.hBox,
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(
                              horizontal: 10.w,
                              vertical: 6.h,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(8.r),
                              border: Border.all(color: const Color(0xFFFDE68A)),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.info_outline_rounded,
                                  size: 13.w,
                                  color: const Color(0xFFD97706),
                                ),
                                6.wBox,
                                Text(
                                  '${ctrl.pendingCount} item${ctrl.pendingCount > 1 ? "s" : ""} will remain pending',
                                  style: TextStyle(
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFFD97706),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            20.hBox,

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 46.h,
                    child: OutlinedButton(
                      onPressed: () => Get.back(),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
                12.wBox,
                Expanded(
                  child: SizedBox(
                    height: 46.h,
                    child: ElevatedButton(
                      onPressed: () {
                        Get.back();
                        if (isWarehouse) {
                          ctrl.submitWarehouseVerification();
                        } else {
                          ctrl.submitSiteVerification();
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: themeColor,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            size: 16.w,
                            color: Colors.white,
                          ),
                          6.wBox,
                          Text(
                            'Confirm',
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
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
}

Widget _buildDialogCountBadge(String label, int count, Color fg, Color bg) {
  return Container(
    padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 6.h),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(8.r),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$count',
          style: TextStyle(
            fontSize: 13.sp,
            fontWeight: FontWeight.w800,
            color: fg,
          ),
        ),
        4.wBox,
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.sp,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ),
  );
}
