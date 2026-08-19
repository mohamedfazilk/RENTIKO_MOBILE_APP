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
    final kindIcon = _getKindIcon(expense.kind);

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => showExpenseDetailSheet(context, expense),
          borderRadius: BorderRadius.circular(14.r),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14.r),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Left Accent Bar ──────────────────────
                  Container(
                    width: 4.w,
                    decoration: BoxDecoration(
                      color: kindColor,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(14.r),
                        bottomLeft: Radius.circular(14.r),
                      ),
                    ),
                  ),

                  // ── Card Body ───────────────────────────
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(12.w, 12.h, 14.w, 12.h),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Top row: Category pill + Date
                          Row(
                            children: [
                              Container(
                                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                                decoration: BoxDecoration(
                                  color: kindColor.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(6.r),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(kindIcon, size: 11.w, color: kindColor),
                                    4.wBox,
                                    AppText(
                                      categoryName.isNotEmpty ? categoryName : expense.kind.toUpperCase(),
                                      size: 11,
                                      weight: FontWeight.w600,
                                      family: context.fontBold,
                                      color: kindColor,
                                    ),
                                  ],
                                ),
                              ),
                              const Spacer(),
                              AppText(
                                expense.formattedIncurredDate,
                                size: 11,
                                color: AppColors.textCaption,
                                family: context.fontRegular,
                              ),
                            ],
                          ),
                          8.hBox,

                          // Middle row: Label + Amount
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
                              8.wBox,
                              AppText(
                                expense.formattedAmount,
                                size: 16,
                                weight: FontWeight.w800,
                                family: context.fontBold,
                                color: AppColors.textH1,
                                letterSpacing: -0.3,
                              ),
                            ],
                          ),
                          8.hBox,

                          // Bottom row: Meta info + Badges
                          Row(
                            children: [
                              // Site
                              if (siteName.isNotEmpty) ...[
                                Icon(Icons.location_on_outlined, size: 13.w, color: AppColors.textCaption),
                                3.wBox,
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
                              ],
                              // Counterparty
                              if (counterpartyName.isNotEmpty) ...[
                                if (siteName.isNotEmpty) ...[
                                  Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 6.w),
                                    child: Container(
                                      width: 3.w,
                                      height: 3.w,
                                      decoration: BoxDecoration(
                                        color: AppColors.textCaption.withValues(alpha: 0.5),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                ],
                                Icon(Icons.person_outline_rounded, size: 13.w, color: AppColors.textCaption),
                                3.wBox,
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
                              ],
                              const Spacer(),

                              // Unpaid badge
                              if (expense.isUnpaid) ...[
                                Container(
                                  padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 2.5.h),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEF3C7),
                                    borderRadius: BorderRadius.circular(5.r),
                                  ),
                                  child: AppText(
                                    'Unpaid ${expense.formattedUnpaid}',
                                    size: 10,
                                    weight: FontWeight.w700,
                                    family: context.fontBold,
                                    color: const Color(0xFFB45309),
                                  ),
                                ),
                                6.wBox,
                              ],

                              // Bill badge
                              if (expense.hasBill)
                                Container(
                                  padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.5.h),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFECFDF5),
                                    borderRadius: BorderRadius.circular(5.r),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.receipt_outlined, size: 10.w, color: const Color(0xFF10B981)),
                                      3.wBox,
                                      AppText(
                                        'Bill',
                                        size: 10,
                                        weight: FontWeight.w600,
                                        color: const Color(0xFF10B981),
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
                ],
              ),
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

  IconData _getKindIcon(String kind) {
    switch (kind.toLowerCase()) {
      case 'labour':
        return Icons.engineering_outlined;
      case 'operating':
        return Icons.settings_outlined;
      case 'asset_purchase':
        return Icons.shopping_cart_outlined;
      case 'loan_repayment':
        return Icons.account_balance_outlined;
      case 'owner_drawing':
        return Icons.account_balance_wallet_outlined;
      case 'tax':
        return Icons.gavel_outlined;
      default:
        return Icons.receipt_long_outlined;
    }
  }
}
