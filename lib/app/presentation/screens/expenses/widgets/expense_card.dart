import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'package:rentiko/core/theme/colors.dart';
import 'package:rentiko/shared/widgets/app_text.dart';
import 'package:rentiko/app/data/models/expense_model.dart';
import 'package:rentiko/app/presentation/controller/expenses_controller.dart';
import 'expense_detail_sheet.dart';

class ExpenseCard extends StatelessWidget {
  const ExpenseCard({super.key, required this.expense});
  final ExpenseModel expense;

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<ExpensesController>();
    final categoryName = ctrl.getCategoryName(expense.categoryId);
    final siteName = ctrl.getSiteName(expense.siteId);
    final counterpartyName = ctrl.getCounterpartyName(expense.counterparty);

    final kindColor = _getKindColor(expense.kind);

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 20.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.divider),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => showExpenseDetailSheet(context, expense),
          borderRadius: BorderRadius.circular(16.r),
          child: Padding(
            padding: EdgeInsets.all(14.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top row: Kind + Category + Date
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                      decoration: BoxDecoration(
                        color: kindColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6.r),
                      ),
                      child: AppText(
                        categoryName.isNotEmpty ? categoryName : expense.kind.toUpperCase(),
                        size: 11,
                        weight: FontWeight.w700,
                        family: context.fontBold,
                        color: kindColor,
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.calendar_today_outlined, size: 12.w, color: AppColors.textMuted),
                    4.wBox,
                    AppText(
                      expense.formattedIncurredDate,
                      size: 12,
                      color: AppColors.textMuted,
                      family: context.fontRegular,
                    ),
                  ],
                ),
                8.hBox,

                // Main title & Amount
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AppText(
                        expense.label.isNotEmpty ? expense.label : 'Expense',
                        size: 14,
                        weight: FontWeight.w700,
                        family: context.fontBold,
                        color: AppColors.textH1,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    12.wBox,
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        AppText(
                          expense.formattedAmount,
                          size: 16,
                          weight: FontWeight.w800,
                          family: context.fontBold,
                          color: AppColors.textH1,
                        ),
                        if (expense.isUnpaid) ...[
                          2.hBox,
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(4.r),
                            ),
                            child: AppText(
                              'Unpaid ${expense.formattedUnpaid}',
                              size: 10,
                              weight: FontWeight.w700,
                              family: context.fontBold,
                              color: const Color(0xFFB45309),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                8.hBox,

                // Bottom badges (Site, Counterparty, Bill attached)
                Row(
                  children: [
                    if (siteName.isNotEmpty) ...[
                      Icon(Icons.domain_rounded, size: 13.w, color: AppColors.textMuted),
                      4.wBox,
                      Flexible(
                        child: AppText(
                          siteName,
                          size: 11,
                          color: AppColors.textMuted,
                          family: context.fontMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      8.wBox,
                    ],
                    if (counterpartyName.isNotEmpty) ...[
                      Icon(Icons.person_outline_rounded, size: 13.w, color: AppColors.textMuted),
                      4.wBox,
                      Flexible(
                        child: AppText(
                          counterpartyName,
                          size: 11,
                          color: AppColors.textMuted,
                          family: context.fontMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      8.wBox,
                    ],
                    const Spacer(),
                    if (expense.hasBill)
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4.r),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.receipt_rounded, size: 11.w, color: AppColors.primary),
                            3.wBox,
                            AppText(
                              'Bill',
                              size: 10,
                              weight: FontWeight.w700,
                              color: AppColors.primary,
                              family: context.fontBold,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _getKindColor(String kind) {
    switch (kind.toLowerCase()) {
      case 'labour':
        return const Color(0xFF6366F1);
      case 'operating':
        return const Color(0xFF2563EB);
      case 'asset_purchase':
        return const Color(0xFF10B981);
      case 'loan_repayment':
        return const Color(0xFFF59E0B);
      case 'owner_drawing':
        return const Color(0xFF8B5CF6);
      case 'tax':
        return const Color(0xFFEF4444);
      default:
        return const Color(0xFF64748B);
    }
  }
}
