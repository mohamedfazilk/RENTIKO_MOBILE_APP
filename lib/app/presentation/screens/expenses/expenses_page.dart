import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';

import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'package:rentiko/core/theme/colors.dart';
import 'package:rentiko/shared/widgets/app_text.dart';
import 'package:rentiko/app/presentation/controller/expenses_controller.dart';
import 'widgets/expense_card.dart';
import 'widgets/record_expense_sheet.dart';

class ExpensesPage extends StatefulWidget {
  const ExpensesPage({super.key});

  @override
  State<ExpensesPage> createState() => _ExpensesPageState();
}

class _ExpensesPageState extends State<ExpensesPage> {
  late final ExpensesController ctrl;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    ctrl = Get.isRegistered<ExpensesController>()
        ? Get.find<ExpensesController>()
        : Get.put(ExpensesController());

    _scrollController.addListener(() {
      if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
        ctrl.fetchExpenses(loadMore: true);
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
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            // ── Top Header ─────────────────────────────────────
            _buildHeader(context),

            // ── Month Selector Bar ─────────────────────────────
            _buildMonthSelector(context),

            // ── Summary Cards ──────────────────────────────────
            _buildSummaryCards(context),

            // ── Search & Filter Controls ───────────────────────
            _buildSearchAndFilters(context),

            // ── Expense List ───────────────────────────────────
            Expanded(
              child: Obx(() {
                if (ctrl.isLoading.value) {
                  return _buildLoadingShimmer();
                }

                final expenses = ctrl.filteredExpenses;

                if (expenses.isEmpty) {
                  return _buildEmptyState(context);
                }

                return RefreshIndicator(
                  onRefresh: ctrl.refreshExpenses,
                  color: AppColors.primary,
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: EdgeInsets.only(top: 8.h, bottom: 90.h),
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    itemCount: expenses.length + (ctrl.isLoadingMore.value ? 1 : 0),
                    itemBuilder: (ctx, index) {
                      if (index == expenses.length) {
                        return Padding(
                          padding: EdgeInsets.symmetric(vertical: 16.h),
                          child: const Center(
                            child: CircularProgressIndicator(color: AppColors.primary),
                          ),
                        );
                      }
                      return ExpenseCard(expense: expenses[index]);
                    },
                  ),
                );
              }),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showRecordExpenseSheet(context),
        backgroundColor: AppColors.primary,
        elevation: 4,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: AppText(
          'Record expense',
          size: 14,
          weight: FontWeight.w700,
          family: context.fontBold,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(16.w, 12.h, 20.w, 12.h),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textH1, size: 20),
            onPressed: () => Get.back(),
          ),
          4.wBox,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  'Expenses',
                  size: 20,
                  weight: FontWeight.w800,
                  family: context.fontBold,
                  color: AppColors.textH1,
                  letterSpacing: -0.3,
                ),
                2.hBox,
                AppText(
                  'Work through costs one month at a time.',
                  size: 12,
                  color: AppColors.textMuted,
                  family: context.fontRegular,
                ),
              ],
            ),
          ),
          ElevatedButton.icon(
            onPressed: () => showRecordExpenseSheet(context),
            icon: const Icon(Icons.add_rounded, size: 16, color: Colors.white),
            label: AppText(
              'Record',
              size: 13,
              weight: FontWeight.w700,
              family: context.fontBold,
              color: Colors.white,
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              elevation: 0,
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10.r),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthSelector(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left_rounded, color: AppColors.textH1),
              onPressed: ctrl.previousMonth,
              splashRadius: 20,
            ),
            InkWell(
              onTap: () => _pickMonth(context),
              borderRadius: BorderRadius.circular(8.r),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_month_rounded, size: 18, color: AppColors.primary),
                    8.wBox,
                    Obx(
                      () => AppText(
                        ctrl.formattedCurrentMonth,
                        size: 15,
                        weight: FontWeight.w700,
                        family: context.fontBold,
                        color: AppColors.textH1,
                      ),
                    ),
                    4.wBox,
                    const Icon(Icons.arrow_drop_down_rounded, color: AppColors.textMuted),
                  ],
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right_rounded, color: AppColors.textH1),
              onPressed: ctrl.nextMonth,
              splashRadius: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCards(BuildContext context) {
    return Obx(() {
      return Container(
        margin: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 8.h),
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18.r),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.28),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    'TOTAL SPENT',
                    size: 11,
                    weight: FontWeight.w700,
                    family: context.fontBold,
                    color: Colors.white.withValues(alpha: 0.75),
                    letterSpacing: 0.5,
                  ),
                  4.hBox,
                  AppText(
                    ctrl.formattedTotalSpent,
                    size: 20,
                    weight: FontWeight.w800,
                    family: context.fontBold,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
            Container(
              width: 1,
              height: 36.h,
              color: Colors.white.withValues(alpha: 0.25),
            ),
            16.wBox,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    'UNPAID DUE',
                    size: 11,
                    weight: FontWeight.w700,
                    family: context.fontBold,
                    color: Colors.white.withValues(alpha: 0.75),
                    letterSpacing: 0.5,
                  ),
                  4.hBox,
                  AppText(
                    ctrl.formattedTotalUnpaid,
                    size: 20,
                    weight: FontWeight.w800,
                    family: context.fontBold,
                    color: const Color(0xFFFDE68A),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildSearchAndFilters(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 8.h),
      child: Column(
        children: [
          // Search Box
          TextField(
            controller: ctrl.searchController,
            onChanged: (val) => ctrl.searchQuery.value = val,
            style: TextStyle(fontSize: 14.sp, fontFamily: context.fontRegular),
            decoration: InputDecoration(
              hintText: 'Search what you spent on...',
              hintStyle: TextStyle(
                fontSize: 13.sp,
                color: AppColors.textCaption,
                fontFamily: context.fontRegular,
              ),
              prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textMuted, size: 20),
              suffixIcon: Obx(() {
                if (ctrl.searchQuery.value.isNotEmpty) {
                  return IconButton(
                    icon: const Icon(Icons.clear_rounded, size: 18, color: AppColors.textMuted),
                    onPressed: () {
                      ctrl.searchController.clear();
                      ctrl.searchQuery.value = '';
                    },
                  );
                }
                return const SizedBox.shrink();
              }),
              filled: true,
              fillColor: Colors.white,
              contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 11.h),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: const BorderSide(color: AppColors.divider),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: const BorderSide(color: AppColors.divider),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
              ),
            ),
          ),
          8.hBox,

          // Filter Row: Kind + Category + Unpaid Toggle
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Obx(() {
              return Row(
                children: [
                  // Kind Filter Dropdown Chip
                  _buildKindFilterDropdown(context),
                  8.wBox,

                  // Category Filter Dropdown Chip
                  _buildCategoryFilterDropdown(context),
                  8.wBox,

                  // Unpaid Only Chip Toggle
                  FilterChip(
                    label: AppText(
                      'Unpaid only',
                      size: 12,
                      weight: ctrl.unpaidOnly.value ? FontWeight.w700 : FontWeight.w500,
                      family: ctrl.unpaidOnly.value ? context.fontBold : context.fontMedium,
                      color: ctrl.unpaidOnly.value ? const Color(0xFFB45309) : AppColors.textH2,
                    ),
                    selected: ctrl.unpaidOnly.value,
                    onSelected: (val) => ctrl.unpaidOnly.value = val,
                    backgroundColor: Colors.white,
                    selectedColor: const Color(0xFFFEF3C7),
                    checkmarkColor: const Color(0xFFB45309),
                    side: BorderSide(
                      color: ctrl.unpaidOnly.value ? const Color(0xFFF59E0B) : AppColors.divider,
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.r)),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildKindFilterDropdown(BuildContext context) {
    const kinds = [
      {'value': 'all', 'label': 'All kinds'},
      {'value': 'operating', 'label': 'Operating'},
      {'value': 'labour', 'label': 'Labour'},
      {'value': 'asset_purchase', 'label': 'Asset purchase'},
      {'value': 'loan_repayment', 'label': 'Loan repayment'},
      {'value': 'owner_drawing', 'label': 'Owner drawing'},
      {'value': 'tax', 'label': 'Tax'},
    ];

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 2.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(
          color: ctrl.selectedKind.value != 'all' ? AppColors.primary : AppColors.divider,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: ctrl.selectedKind.value,
          isDense: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppColors.textMuted),
          items: kinds.map((k) {
            return DropdownMenuItem<String>(
              value: k['value']!,
              child: AppText(
                k['label']!,
                size: 12,
                weight: k['value'] == ctrl.selectedKind.value ? FontWeight.w700 : FontWeight.w500,
                family: k['value'] == ctrl.selectedKind.value ? context.fontBold : context.fontMedium,
                color: k['value'] == ctrl.selectedKind.value ? AppColors.primary : AppColors.textH1,
              ),
            );
          }).toList(),
          onChanged: (val) {
            if (val != null) ctrl.selectedKind.value = val;
          },
        ),
      ),
    );
  }

  Widget _buildCategoryFilterDropdown(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 2.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(
          color: ctrl.selectedCategoryId.value != 'all' ? AppColors.primary : AppColors.divider,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: ctrl.selectedCategoryId.value,
          isDense: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppColors.textMuted),
          items: [
            DropdownMenuItem<String>(
              value: 'all',
              child: AppText(
                'All categories',
                size: 12,
                weight: ctrl.selectedCategoryId.value == 'all' ? FontWeight.w700 : FontWeight.w500,
                family: ctrl.selectedCategoryId.value == 'all' ? context.fontBold : context.fontMedium,
                color: ctrl.selectedCategoryId.value == 'all' ? AppColors.primary : AppColors.textH1,
              ),
            ),
            ...ctrl.categories.map((cat) {
              return DropdownMenuItem<String>(
                value: cat.id,
                child: AppText(
                  cat.name,
                  size: 12,
                  weight: ctrl.selectedCategoryId.value == cat.id ? FontWeight.w700 : FontWeight.w500,
                  family: ctrl.selectedCategoryId.value == cat.id ? context.fontBold : context.fontMedium,
                  color: ctrl.selectedCategoryId.value == cat.id ? AppColors.primary : AppColors.textH1,
                ),
              );
            }),
          ],
          onChanged: (val) {
            if (val != null) ctrl.selectedCategoryId.value = val;
          },
        ),
      ),
    );
  }

  Widget _buildLoadingShimmer() {
    return ListView.builder(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      itemCount: 6,
      itemBuilder: (ctx, i) {
        return Container(
          margin: EdgeInsets.symmetric(horizontal: 20.w, vertical: 6.h),
          height: 100.h,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: AppColors.divider),
          ),
          child: Shimmer.fromColors(
            baseColor: Colors.grey.shade200,
            highlightColor: Colors.grey.shade50,
            child: Padding(
              padding: EdgeInsets.all(14.r),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(width: 80.w, height: 16.h, color: Colors.white),
                      const Spacer(),
                      Container(width: 60.w, height: 14.h, color: Colors.white),
                    ],
                  ),
                  12.hBox,
                  Container(width: 180.w, height: 16.h, color: Colors.white),
                  10.hBox,
                  Row(
                    children: [
                      Container(width: 100.w, height: 14.h, color: Colors.white),
                      const Spacer(),
                      Container(width: 50.w, height: 16.h, color: Colors.white),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(32.r),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(24.r),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.receipt_long_rounded, size: 54.w, color: AppColors.primary),
            ),
            16.hBox,
            AppText(
              'No expenses found',
              size: 18,
              weight: FontWeight.w700,
              family: context.fontBold,
              color: AppColors.textH1,
            ),
            6.hBox,
            AppText(
              'No expense records found for ${ctrl.formattedCurrentMonth}. Record costs to track ledger.',
              size: 13,
              color: AppColors.textMuted,
              align: TextAlign.center,
            ),
            20.hBox,
            ElevatedButton.icon(
              onPressed: () => showRecordExpenseSheet(context),
              icon: const Icon(Icons.add_rounded, color: Colors.white),
              label: AppText('Record an expense', size: 14, color: Colors.white, weight: FontWeight.w700),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickMonth(BuildContext context) async {
    final now = ctrl.selectedMonth.value;
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      initialDatePickerMode: DatePickerMode.year,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.textH1,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      ctrl.setMonth(picked);
    }
  }
}
