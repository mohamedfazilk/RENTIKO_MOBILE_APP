import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';

import '../../../../core/extensions/localization_extension.dart';
import '../../../../core/extensions/margin_ext.dart';
import '../../../../core/theme/colors.dart';
import '../../../../shared/widgets/app_text.dart';
import '../../../data/models/salary_model.dart';
import '../../controller/salary_controller.dart';
import 'widgets/request_payout_sheet.dart';
import 'widgets/salary_request_details_sheet.dart';

class SalaryPage extends StatelessWidget {
  const SalaryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.put(SalaryController());

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            // ── Top Header ───────────────────────────────────────────
            _SalaryHeader(ctrl: ctrl),

            // ── Content ──────────────────────────────────────────────
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => ctrl.refreshAll(),
                color: AppColors.primary,
                child: ListView(
                  controller: ctrl.scrollController,
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 80.h),
                  children: [
                    // ── Summary Cards ─────────────────────────────────
                    _SalarySummaryCards(ctrl: ctrl),
                    20.hBox,

                    // ── Salary Ledger Section ─────────────────────────
                    _SalaryLedgerSectionHeader(ctrl: ctrl),
                    12.hBox,
                    _SalaryLedgerList(ctrl: ctrl),
                    20.hBox,

                    // ── Requests Section Header ────────────────────────
                    _RequestsSectionHeader(ctrl: ctrl),
                    14.hBox,

                    // ── Requests List ──────────────────────────────────
                    _RequestsList(ctrl: ctrl),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showRequestPayoutSheet(context, ctrl),
        backgroundColor: AppColors.primary,
        elevation: 4,
        icon: const Icon(Icons.add_card_rounded, color: Colors.white),
        label: Text(
          'Request Payout',
          style: TextStyle(
            color: Colors.white,
            fontFamily: context.fontBold,
            fontSize: 14.sp,
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Header
// ─────────────────────────────────────────────────────────────────────────────
class _SalaryHeader extends StatelessWidget {
  const _SalaryHeader({required this.ctrl});
  final SalaryController ctrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      color: Colors.white,
      child: Row(
        children: [
          IconButton(
            onPressed: () => Get.back(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            color: AppColors.textH1,
            iconSize: 20.w,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          14.wBox,
          Container(
            padding: EdgeInsets.all(8.w),
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Icon(
              Icons.payments_rounded,
              color: const Color(0xFF10B981),
              size: 20.w,
            ),
          ),
          10.wBox,
          Expanded(
            child: AppText(
              'Salary & Payouts',
              size: 19,
              weight: FontWeight.w700,
              family: context.fontBold,
              color: AppColors.textH1,
            ),
          ),
          IconButton(
            onPressed: () => ctrl.refreshAll(),
            icon: Icon(
              Icons.refresh_rounded,
              color: AppColors.textH2,
              size: 22.w,
            ),
            tooltip: 'Refresh',
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Summary Cards (Available Unpaid, Earned, Paid)
// ─────────────────────────────────────────────────────────────────────────────
class _SalarySummaryCards extends StatelessWidget {
  const _SalarySummaryCards({required this.ctrl});
  final SalaryController ctrl;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (ctrl.isLoadingTotals.value && ctrl.salaryTotals.value == null) {
        return _SummaryShimmer();
      }

      final totals = ctrl.salaryTotals.value ?? SalaryTotalsModel();
      final hasUnpaid = totals.unpaidPaise > 0;

      return Column(
        children: [
          // ── Hero Card: Available Unpaid Balance ─────────────
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(20.w),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF1E3A8A),
                  Color(0xFF2563EB),
                  Color(0xFF3B82F6),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22.r),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF2563EB).withValues(alpha: 0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(6.w),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.account_balance_wallet_rounded,
                            color: Colors.white,
                            size: 16.w,
                          ),
                        ),
                        8.wBox,
                        Text(
                          'UNPAID BALANCE',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            fontFamily: context.fontBold,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Text(
                        hasUnpaid ? 'Ready for Payout' : 'All Settled',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w600,
                          fontFamily: context.fontSemiBold,
                        ),
                      ),
                    ),
                  ],
                ),
                12.hBox,
                Text(
                  totals.formattedUnpaid,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 32.sp,
                    fontWeight: FontWeight.w800,
                    fontFamily: context.fontBold,
                    letterSpacing: -0.5,
                  ),
                ),
                16.hBox,
                // Quick CTA inside card
                SizedBox(
                  width: double.infinity,
                  height: 42.h,
                  child: ElevatedButton.icon(
                    onPressed: () => showRequestPayoutSheet(context, ctrl),
                    icon: Icon(
                      Icons.add_card_rounded,
                      color: const Color(0xFF1E3A8A),
                      size: 18.w,
                    ),
                    label: Text(
                      hasUnpaid
                          ? 'Request Payout Now'
                          : 'Request Salary Advance',
                      style: TextStyle(
                        color: const Color(0xFF1E3A8A),
                        fontWeight: FontWeight.w700,
                        fontSize: 13.sp,
                        fontFamily: context.fontBold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          12.hBox,

          // ── Two sub cards: Earned & Paid ────────────────────
          Row(
            children: [
              // Total Earned Card
              Expanded(
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 14.h,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16.r),
                    border: Border.all(color: AppColors.divider),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(6.w),
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFF10B981,
                              ).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8.r),
                            ),
                            child: Icon(
                              Icons.trending_up_rounded,
                              color: const Color(0xFF10B981),
                              size: 16.w,
                            ),
                          ),
                          8.wBox,
                          AppText(
                            'Total Earned',
                            size: 12,
                            color: AppColors.textMuted,
                            family: context.fontRegular,
                          ),
                        ],
                      ),
                      10.hBox,
                      AppText(
                        totals.formattedEarned,
                        size: 18,
                        weight: FontWeight.w700,
                        family: context.fontBold,
                        color: AppColors.textH1,
                      ),
                    ],
                  ),
                ),
              ),
              12.wBox,

              // Total Paid Card
              Expanded(
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 14.h,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16.r),
                    border: Border.all(color: AppColors.divider),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(6.w),
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFF6366F1,
                              ).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8.r),
                            ),
                            child: Icon(
                              Icons.check_circle_outline_rounded,
                              color: const Color(0xFF6366F1),
                              size: 16.w,
                            ),
                          ),
                          8.wBox,
                          AppText(
                            'Total Paid',
                            size: 12,
                            color: AppColors.textMuted,
                            family: context.fontRegular,
                          ),
                        ],
                      ),
                      10.hBox,
                      AppText(
                        totals.formattedPaid,
                        size: 18,
                        weight: FontWeight.w700,
                        family: context.fontBold,
                        color: AppColors.textH1,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // ── Starting balance breakdown (if applicable) ────────────
          if (totals.startingBalancePaise > 0) ...[
            12.hBox,
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: 14.w,
                vertical: 11.h,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: AppColors.divider),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(6.w),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Icon(
                      Icons.account_balance_outlined,
                      color: const Color(0xFFD97706),
                      size: 16.w,
                    ),
                  ),
                  10.wBox,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          'Starting Balance',
                          size: 11,
                          color: AppColors.textMuted,
                          family: context.fontRegular,
                        ),
                        2.hBox,
                        AppText(
                          totals.formattedStartingBalance,
                          size: 14,
                          weight: FontWeight.w700,
                          family: context.fontBold,
                          color: AppColors.textH1,
                        ),
                      ],
                    ),
                  ),
                  if (totals.trackedEarningsPaise > 0)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        AppText(
                          'Tracked Salary',
                          size: 11,
                          color: AppColors.textMuted,
                          family: context.fontRegular,
                        ),
                        2.hBox,
                        AppText(
                          totals.formattedTrackedEarnings,
                          size: 14,
                          weight: FontWeight.w700,
                          family: context.fontBold,
                          color: AppColors.textH1,
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ],
      );
    });
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Salary Ledger Section (Earnings & Payments)
// ─────────────────────────────────────────────────────────────────────────────
class _SalaryLedgerSectionHeader extends StatelessWidget {
  const _SalaryLedgerSectionHeader({required this.ctrl});
  final SalaryController ctrl;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4.w,
          height: 16.h,
          decoration: BoxDecoration(
            color: const Color(0xFF10B981),
            borderRadius: BorderRadius.circular(2.r),
          ),
        ),
        8.wBox,
        AppText(
          'SALARY LEDGER',
          size: 12,
          weight: FontWeight.w700,
          family: context.fontBold,
          color: AppColors.textH2,
          letterSpacing: 0.6,
        ),
        const Spacer(),
        Obx(() {
          final count = ctrl.ledgerEntries.length;
          return Container(
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Text(
              '$count entries',
              style: TextStyle(
                fontSize: 11.sp,
                color: const Color(0xFF059669),
                fontFamily: context.fontSemiBold,
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _SalaryLedgerList extends StatelessWidget {
  const _SalaryLedgerList({required this.ctrl});
  final SalaryController ctrl;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (ctrl.isLoadingLedger.value && ctrl.ledgerEntries.isEmpty) {
        return _ListShimmer();
      }

      final items = ctrl.ledgerEntries;
      if (items.isEmpty) {
        return Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(vertical: 20.h, horizontal: 16.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: AppColors.divider),
          ),
          child: Center(
            child: AppText(
              'No salary ledger entries yet',
              size: 13,
              color: AppColors.textMuted,
              family: context.fontRegular,
            ),
          ),
        );
      }

      return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: AppColors.divider),
        ),
        child: ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          separatorBuilder: (_, __) => const Divider(
            height: 1,
            color: AppColors.divider,
          ),
          itemBuilder: (context, index) {
            final entry = items[index];
            final amountColor = entry.isCredit
                ? const Color(0xFF059669)
                : const Color(0xFFDC2626);
            final iconBg = entry.isCredit
                ? const Color(0xFF10B981).withValues(alpha: 0.12)
                : const Color(0xFFEF4444).withValues(alpha: 0.12);

            return Padding(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: EdgeInsets.all(8.w),
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Icon(
                      entry.isCredit
                          ? Icons.arrow_downward_rounded
                          : Icons.arrow_upward_rounded,
                      color: amountColor,
                      size: 16.w,
                    ),
                  ),
                  12.wBox,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          entry.title,
                          size: 14,
                          weight: FontWeight.w600,
                          family: context.fontSemiBold,
                          color: AppColors.textH1,
                        ),
                        if (entry.displaySubtitle.isNotEmpty) ...[
                          3.hBox,
                          AppText(
                            entry.displaySubtitle,
                            size: 12,
                            color: AppColors.textMuted,
                            family: context.fontRegular,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        if (entry.displayDate.isNotEmpty) ...[
                          3.hBox,
                          AppText(
                            entry.displayDate,
                            size: 11,
                            color: AppColors.textCaption,
                            family: context.fontRegular,
                          ),
                        ],
                      ],
                    ),
                  ),
                  10.wBox,
                  AppText(
                    entry.formattedSignedAmount,
                    size: 14,
                    weight: FontWeight.w700,
                    family: context.fontBold,
                    color: amountColor,
                  ),
                ],
              ),
            );
          },
        ),
      );
    });
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Section Header: Payout Requests
// ─────────────────────────────────────────────────────────────────────────────
class _RequestsSectionHeader extends StatelessWidget {
  const _RequestsSectionHeader({required this.ctrl});
  final SalaryController ctrl;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4.w,
          height: 16.h,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(2.r),
          ),
        ),
        8.wBox,
        AppText(
          'PAYOUT REQUESTS',
          size: 12,
          weight: FontWeight.w700,
          family: context.fontBold,
          color: AppColors.textH2,
          letterSpacing: 0.6,
        ),
        const Spacer(),
        Obx(() {
          final count = ctrl.requests.length;
          return Container(
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Text(
              '$count items',
              style: TextStyle(
                fontSize: 11.sp,
                color: AppColors.primary,
                fontFamily: context.fontSemiBold,
              ),
            ),
          );
        }),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Requests List
// ─────────────────────────────────────────────────────────────────────────────
class _RequestsList extends StatelessWidget {
  const _RequestsList({required this.ctrl});
  final SalaryController ctrl;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (ctrl.isLoadingRequests.value && ctrl.requests.isEmpty) {
        return _ListShimmer();
      }

      final items = ctrl.requests;

      if (items.isEmpty) {
        return const _EmptyRequestsView();
      }

      return ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length + (ctrl.isLoadingMore.value ? 1 : 0),
        separatorBuilder: (_, __) => 10.hBox,
        itemBuilder: (context, index) {
          if (index == items.length) {
            return Padding(
              padding: EdgeInsets.symmetric(vertical: 14.h),
              child: const Center(
                child: CircularProgressIndicator(
                  color: AppColors.primary,
                  strokeWidth: 2.5,
                ),
              ),
            );
          }

          final request = items[index];
          return _SalaryRequestCard(
            request: request,
            onTap: () => showSalaryRequestDetailsSheet(context, request),
          );
        },
      );
    });
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Salary Request Card Item
// ─────────────────────────────────────────────────────────────────────────────
class _SalaryRequestCard extends StatelessWidget {
  const _SalaryRequestCard({required this.request, required this.onTap});
  final SalaryRequestModel request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: AppColors.divider.withValues(alpha: 0.8)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Status Icon Circle
            Container(
              width: 42.w,
              height: 42.w,
              decoration: BoxDecoration(
                color: request.statusBgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(
                request.statusIcon,
                color: request.statusColor,
                size: 20.w,
              ),
            ),
            12.wBox,

            // Middle: Amount, Note / Date
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      AppText(
                        request.formattedAmount,
                        size: 16,
                        weight: FontWeight.w700,
                        family: context.fontBold,
                        color: AppColors.textH1,
                      ),
                      const Spacer(),
                      // Status Badge
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 9.w,
                          vertical: 3.h,
                        ),
                        decoration: BoxDecoration(
                          color: request.statusBgColor,
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Text(
                          request.statusLabel,
                          style: TextStyle(
                            fontSize: 10.sp,
                            fontFamily: context.fontBold,
                            color: request.statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  4.hBox,
                  if (request.note != null && request.note!.isNotEmpty) ...[
                    AppText(
                      request.note!,
                      size: 12,
                      color: AppColors.textH2,
                      family: context.fontRegular,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    2.hBox,
                  ],
                  Row(
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: 12.w,
                        color: AppColors.textCaption,
                      ),
                      4.wBox,
                      AppText(
                        request.displayDate,
                        size: 11,
                        color: AppColors.textMuted,
                        family: context.fontRegular,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            6.wBox,
            Icon(
              Icons.chevron_right_rounded,
              size: 20.w,
              color: AppColors.textCaption,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Empty Requests View
// ─────────────────────────────────────────────────────────────────────────────
class _EmptyRequestsView extends StatelessWidget {
  const _EmptyRequestsView();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 40.h, horizontal: 20.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.divider),
      ),
      child: Center(
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.receipt_long_outlined,
                size: 36.w,
                color: AppColors.textCaption,
              ),
            ),
            12.hBox,
            AppText(
              'No payout requests found',
              size: 15,
              weight: FontWeight.w700,
              family: context.fontBold,
              color: AppColors.textH1,
            ),
            4.hBox,
            AppText(
              'Tap "Request Payout" to submit your first salary payout request.',
              size: 12,
              color: AppColors.textMuted,
              family: context.fontRegular,
              align: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Shimmer Loaders
// ─────────────────────────────────────────────────────────────────────────────
class _SummaryShimmer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade200,
      highlightColor: Colors.grey.shade100,
      child: Column(
        children: [
          Container(
            height: 160.h,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22.r),
            ),
          ),
          12.hBox,
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 80.h,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                ),
              ),
              12.wBox,
              Expanded(
                child: Container(
                  height: 80.h,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ListShimmer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade200,
      highlightColor: Colors.grey.shade100,
      child: Column(
        children: List.generate(
          4,
          (i) => Container(
            margin: EdgeInsets.only(bottom: 10.h),
            height: 72.h,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16.r),
            ),
          ),
        ),
      ),
    );
  }
}
