import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';

import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'package:rentiko/core/theme/colors.dart';
import 'package:rentiko/shared/widgets/app_text.dart';
import 'package:rentiko/app/data/models/staff_cash_model.dart';
import 'package:rentiko/app/presentation/controller/expenses_controller.dart';

class StaffCashSummaryCard extends StatelessWidget {
  const StaffCashSummaryCard({super.key, required this.ctrl});

  final ExpensesController ctrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 6.h),
      child: Obx(() {
        final loading = ctrl.isLoadingStaffCash.value &&
            ctrl.staffCashSummary.value == null;

        if (loading) {
          return Shimmer.fromColors(
            baseColor: Colors.grey.shade200,
            highlightColor: Colors.grey.shade50,
            child: Container(
              height: 112.h,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14.r),
              ),
            ),
          );
        }

        final summary = ctrl.staffCashSummary.value ?? StaffCashSummaryModel();
        final isOwed = summary.isOfficeOwes;
        final accentColor = isOwed
            ? const Color(0xFFD97706)
            : (summary.hasCashWithStaff
                  ? const Color(0xFF059669)
                  : AppColors.primary);
        final cardBg = isOwed
            ? const Color(0xFFFFFBEB)
            : (summary.hasCashWithStaff
                  ? const Color(0xFFECFDF5)
                  : AppColors.surface);
        final cardBorder = isOwed
            ? const Color(0xFFFDE68A)
            : (summary.hasCashWithStaff
                  ? const Color(0xFFA7F3D0)
                  : AppColors.divider.withValues(alpha: 0.7));

        return Material(
          color: cardBg,
          borderRadius: BorderRadius.circular(14.r),
          child: InkWell(
            onTap: () => showStaffCashLedgerSheet(context, ctrl),
            borderRadius: BorderRadius.circular(14.r),
            child: Container(
              padding: EdgeInsets.all(14.r),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(7.r),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(9.r),
                        ),
                        child: Icon(
                          isOwed
                              ? Icons.priority_high_rounded
                              : Icons.account_balance_wallet_rounded,
                          size: 16.w,
                          color: accentColor,
                        ),
                      ),
                      10.wBox,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              isOwed ? 'Office owes you' : 'Cash with you',
                              size: 11,
                              weight: FontWeight.w600,
                              family: context.fontMedium,
                              color: AppColors.textMuted,
                            ),
                            1.hBox,
                            AppText(
                              isOwed
                                  ? summary.formattedOfficeOwes
                                  : summary.formattedWithStaff,
                              size: 20,
                              weight: FontWeight.w800,
                              family: context.fontBold,
                              color: accentColor,
                              letterSpacing: -0.3,
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 5.h,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20.r),
                          border: Border.all(
                            color: cardBorder,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppText(
                              'Ledger',
                              size: 11,
                              weight: FontWeight.w700,
                              family: context.fontBold,
                              color: accentColor,
                            ),
                            3.wBox,
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 10.w,
                              color: accentColor,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  12.hBox,
                  Container(
                    height: 1,
                    color: cardBorder.withValues(alpha: 0.7),
                  ),
                  10.hBox,
                  Row(
                    children: [
                      Expanded(
                        child: _metricColumn(
                          context,
                          label: 'Received',
                          value: summary.formattedCollected,
                          color: AppColors.textH1,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 26.h,
                        color: cardBorder.withValues(alpha: 0.7),
                      ),
                      Expanded(
                        child: _metricColumn(
                          context,
                          label: 'Spent',
                          value: summary.formattedSpent,
                          color: const Color(0xFFDC2626),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 26.h,
                        color: cardBorder.withValues(alpha: 0.7),
                      ),
                      Expanded(
                        child: _metricColumn(
                          context,
                          label: ctrl.selectedDate.value != null
                              ? 'Day total'
                              : 'Period total',
                          value: ctrl.formattedTotalExpenses,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _metricColumn(
    BuildContext context, {
    required String label,
    required String value,
    required Color color,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 6.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          AppText(
            label,
            size: 10,
            weight: FontWeight.w500,
            family: context.fontMedium,
            color: AppColors.textCaption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          2.hBox,
          AppText(
            value,
            size: 13,
            weight: FontWeight.w700,
            family: context.fontBold,
            color: color,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

void showStaffCashLedgerSheet(BuildContext context, ExpensesController ctrl) {
  ctrl.fetchCashLedger(loadMore: false);
  Get.bottomSheet(
    StaffCashLedgerSheet(ctrl: ctrl),
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
  );
}

class StaffCashLedgerSheet extends StatefulWidget {
  const StaffCashLedgerSheet({super.key, required this.ctrl});

  final ExpensesController ctrl;

  @override
  State<StaffCashLedgerSheet> createState() => _StaffCashLedgerSheetState();
}

class _StaffCashLedgerSheetState extends State<StaffCashLedgerSheet> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 160) {
        widget.ctrl.fetchCashLedger(loadMore: true);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.only(top: 12.h, bottom: 4.h),
              child: Center(
                child: Container(
                  width: 36.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 8.h, 10.w, 10.h),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          'Staff Cash Ledger',
                          size: 18,
                          weight: FontWeight.w800,
                          family: context.fontBold,
                          color: AppColors.textH1,
                        ),
                        2.hBox,
                        Obx(() {
                          final summary = ctrl.staffCashSummary.value;
                          if (summary == null) {
                            return const SizedBox.shrink();
                          }
                          final text = summary.isOfficeOwes
                              ? 'Office owes ${summary.formattedOfficeOwes}'
                              : 'Balance with you: ${summary.formattedWithStaff}';
                          return AppText(
                            text,
                            size: 12,
                            color: summary.isOfficeOwes
                                ? const Color(0xFFD97706)
                                : const Color(0xFF059669),
                            weight: FontWeight.w600,
                            family: context.fontMedium,
                          );
                        }),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                    onPressed: () => Get.back(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.divider),
            Expanded(
              child: Obx(() {
                if (ctrl.isLoadingCashLedger.value) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primary,
                      strokeWidth: 2.5,
                    ),
                  );
                }

                final items = ctrl.cashLedgerEntries;
                if (items.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: EdgeInsets.all(32.r),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 42.w,
                            color: AppColors.textCaption,
                          ),
                          12.hBox,
                          AppText(
                            'No cash entries yet',
                            size: 15,
                            weight: FontWeight.w700,
                            family: context.fontBold,
                            color: AppColors.textH1,
                          ),
                          6.hBox,
                          AppText(
                            'Cash given, returns, and spends will appear here.',
                            size: 12,
                            color: AppColors.textMuted,
                            align: TextAlign.center,
                            family: context.fontRegular,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () => Future.wait([
                    ctrl.fetchStaffCashSummary(),
                    ctrl.fetchCashLedger(loadMore: false),
                  ]),
                  color: AppColors.primary,
                  child: ListView.separated(
                    controller: _scrollController,
                    padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                    itemCount: items.length +
                        (ctrl.isLoadingMoreCashLedger.value ? 1 : 0),
                    separatorBuilder: (_, __) => 8.hBox,
                    itemBuilder: (ctx, index) {
                      if (index == items.length) {
                        return Padding(
                          padding: EdgeInsets.symmetric(vertical: 12.h),
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                              strokeWidth: 2,
                            ),
                          ),
                        );
                      }
                      final entry = items[index];
                      return _ledgerRow(context, entry);
                    },
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ledgerRow(BuildContext context, StaffCashLedgerEntryModel entry) {
    final amountColor = entry.isInflow
        ? const Color(0xFF059669)
        : (entry.isOutflow ? const Color(0xFFDC2626) : AppColors.textH1);

    return Container(
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.divider.withValues(alpha: 0.6)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(8.r),
            decoration: BoxDecoration(
              color: entry.kindColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Icon(entry.kindIcon, size: 16.w, color: entry.kindColor),
          ),
          12.wBox,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  entry.entry.isNotEmpty ? entry.entry : entry.kindLabel,
                  size: 13,
                  weight: FontWeight.w700,
                  family: context.fontBold,
                  color: AppColors.textH1,
                ),
                4.hBox,
                Wrap(
                  spacing: 6.w,
                  runSpacing: 4.h,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (entry.formattedDate.isNotEmpty)
                      AppText(
                        entry.formattedDate,
                        size: 11,
                        color: AppColors.textCaption,
                        family: context.fontRegular,
                      ),
                    if (entry.siteName != null && entry.siteName!.isNotEmpty)
                      AppText(
                        '• ${entry.siteName}',
                        size: 11,
                        color: AppColors.textMuted,
                        family: context.fontMedium,
                      ),
                  ],
                ),
              ],
            ),
          ),
          8.wBox,
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AppText(
                entry.formattedSignedAmount,
                size: 14,
                weight: FontWeight.w800,
                family: context.fontBold,
                color: amountColor,
              ),
              3.hBox,
              AppText(
                entry.formattedBalanceLabel,
                size: 10,
                weight: FontWeight.w600,
                family: context.fontMedium,
                color: entry.officeOwesPaise > 0
                    ? const Color(0xFFD97706)
                    : AppColors.textCaption,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
