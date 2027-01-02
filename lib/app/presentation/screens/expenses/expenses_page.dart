import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';

import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'package:rentiko/core/theme/colors.dart';
import 'package:rentiko/shared/widgets/app_text.dart';
import 'package:rentiko/app/presentation/controller/expenses_controller.dart';
import 'widgets/expense_card.dart';
import 'widgets/record_expense_sheet.dart';
import 'widgets/staff_cash_summary_card.dart';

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
            // ── Header ─────────────────────────────────────────
            _buildHeader(context),

            // ── Staff Cash Summary ─────────────────────────────
            StaffCashSummaryCard(ctrl: ctrl),

            // ── Month Selector ─────────────────────────────────
            _buildMonthSelector(context),

            // ── Day Strip ───────────────────────────────────
            _buildDayStrip(context),

            // ── Search + Filter Bar ────────────────────────────
            _buildSearchBar(context),

            // ── Active Filter Chips ────────────────────────────
            _buildActiveFilterChips(context),

            // ── Expense List ───────────────────────────────────
            Expanded(
              child: Obx(() {
                if (ctrl.isLoading.value) {
                  return _buildLoadingShimmer();
                }

                final expenses = ctrl.allExpenses;

                if (expenses.isEmpty) {
                  return _buildEmptyState(context);
                }

                return RefreshIndicator(
                  onRefresh: ctrl.refreshExpenses,
                  color: AppColors.primary,
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: EdgeInsets.only(top: 6.h, bottom: 90.h),
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    itemCount: expenses.length + (ctrl.isLoadingMore.value ? 1 : 0),
                    itemBuilder: (ctx, index) {
                      if (index == expenses.length) {
                        return Padding(
                          padding: EdgeInsets.symmetric(vertical: 16.h),
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                              strokeWidth: 2.5,
                            ),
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
        elevation: 6,
        icon: const Icon(Icons.add_rounded, color: Colors.white, size: 20),
        label: AppText(
          'Record expense',
          size: 13,
          weight: FontWeight.w700,
          family: context.fontBold,
          color: Colors.white,
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // HEADER — Clean, minimal
  // ═══════════════════════════════════════════════════════════════
  Widget _buildHeader(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(4.w, 10.h, 16.w, 10.h),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textH1, size: 20),
            onPressed: () => Get.back(),
            splashRadius: 20,
          ),
          Expanded(
            child: AppText(
              'Expenses',
              size: 20,
              weight: FontWeight.w800,
              family: context.fontBold,
              color: AppColors.textH1,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // MONTH SELECTOR — Compact, animated
  // ═══════════════════════════════════════════════════════════════
  Widget _buildMonthSelector(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 10.h),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _monthArrow(Icons.chevron_left_rounded, ctrl.previousMonth),
            InkWell(
              onTap: () => _pickMonth(context),
              borderRadius: BorderRadius.circular(8.r),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.calendar_month_rounded, size: 16.w, color: AppColors.primary),
                    8.wBox,
                    Obx(
                      () => AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        transitionBuilder: (child, anim) => FadeTransition(opacity: anim, child: child),
                        child: AppText(
                          ctrl.formattedCurrentMonth,
                          key: ValueKey(ctrl.formattedCurrentMonth),
                          size: 14,
                          weight: FontWeight.w700,
                          family: context.fontBold,
                          color: AppColors.textH1,
                        ),
                      ),
                    ),
                    6.wBox,
                    Icon(Icons.unfold_more_rounded, size: 16.w, color: AppColors.textCaption),
                  ],
                ),
              ),
            ),
            _monthArrow(Icons.chevron_right_rounded, ctrl.nextMonth),
          ],
        ),
      ),
    );
  }

  Widget _monthArrow(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8.r),
        child: Padding(
          padding: EdgeInsets.all(8.r),
          child: Icon(icon, color: AppColors.textH2, size: 22.w),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // DAY STRIP — Horizontal Date & Day Selector
  // ═══════════════════════════════════════════════════════════════
  Widget _buildDayStrip(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.only(bottom: 10.h),
      child: Obx(() {
        final currentMonth = ctrl.selectedMonth.value;
        final selectedDate = ctrl.selectedDate.value;
        final daysInMonth = DateTime(currentMonth.year, currentMonth.month + 1, 0).day;
        final today = DateTime.now();

        return SizedBox(
          height: 64.h,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            itemCount: daysInMonth + 1, // 0 is "All"
            itemBuilder: (context, index) {
              if (index == 0) {
                final isAllSelected = selectedDate == null;
                return Padding(
                  padding: EdgeInsets.only(right: 8.w),
                  child: GestureDetector(
                    onTap: () => ctrl.setDate(null),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 50.w,
                      decoration: BoxDecoration(
                        color: isAllSelected
                            ? AppColors.primary
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(14.r),
                        border: Border.all(
                          color: isAllSelected
                              ? AppColors.primary
                              : AppColors.divider.withValues(alpha: 0.6),
                        ),
                        boxShadow: isAllSelected
                            ? [
                                BoxShadow(
                                  color: AppColors.primary.withValues(alpha: 0.25),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.calendar_view_month_rounded,
                            size: 16.w,
                            color: isAllSelected ? Colors.white : AppColors.textMuted,
                          ),
                          4.hBox,
                          AppText(
                            'All',
                            size: 12,
                            weight: isAllSelected ? FontWeight.w700 : FontWeight.w600,
                            family: isAllSelected ? context.fontBold : context.fontMedium,
                            color: isAllSelected ? Colors.white : AppColors.textH2,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              final day = index;
              final date = DateTime(currentMonth.year, currentMonth.month, day);
              final isSelected = selectedDate != null &&
                  selectedDate.year == date.year &&
                  selectedDate.month == date.month &&
                  selectedDate.day == date.day;
              final isToday = today.year == date.year &&
                  today.month == date.month &&
                  today.day == date.day;
              final weekdayStr = DateFormat('E').format(date); // e.g. Mon, Tue

              return Padding(
                padding: EdgeInsets.only(right: 8.w),
                child: GestureDetector(
                  onTap: () {
                    if (isSelected) {
                      ctrl.setDate(null); // toggle off
                    } else {
                      ctrl.setDate(date);
                    }
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 48.w,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary
                          : isToday
                              ? AppColors.primary.withValues(alpha: 0.08)
                              : AppColors.surface,
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primary
                            : isToday
                                ? AppColors.primary.withValues(alpha: 0.4)
                                : AppColors.divider.withValues(alpha: 0.6),
                        width: isToday && !isSelected ? 1.5 : 1.0,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.25),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AppText(
                          weekdayStr,
                          size: 11,
                          weight: FontWeight.w500,
                          family: context.fontMedium,
                          color: isSelected
                              ? Colors.white.withValues(alpha: 0.85)
                              : AppColors.textCaption,
                        ),
                        3.hBox,
                        AppText(
                          '$day',
                          size: 15,
                          weight: isSelected ? FontWeight.w800 : FontWeight.w700,
                          family: context.fontBold,
                          color: isSelected
                              ? Colors.white
                              : isToday
                                  ? AppColors.primary
                                  : AppColors.textH1,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      }),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // SEARCH BAR + FILTER ICON
  // ═══════════════════════════════════════════════════════════════
  Widget _buildSearchBar(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 4.h),
      child: Row(
        children: [
          // Search Field
          Expanded(
            child: TextField(
              controller: ctrl.searchController,
              onChanged: (val) => ctrl.searchQuery.value = val,
              style: TextStyle(fontSize: 13.sp, fontFamily: context.fontRegular),
              decoration: InputDecoration(
                hintText: 'Search expenses...',
                hintStyle: TextStyle(
                  fontSize: 13.sp,
                  color: AppColors.textCaption,
                  fontFamily: context.fontRegular,
                ),
                prefixIcon: Icon(Icons.search_rounded, color: AppColors.textCaption, size: 20.w),
                suffixIcon: Obx(() {
                  if (ctrl.searchQuery.value.isNotEmpty) {
                    return IconButton(
                      icon: Icon(Icons.close_rounded, size: 18.w, color: AppColors.textMuted),
                      onPressed: () {
                        ctrl.searchController.clear();
                        ctrl.searchQuery.value = '';
                        ctrl.fetchExpenses();
                      },
                    );
                  }
                  return const SizedBox.shrink();
                }),
                filled: true,
                fillColor: Colors.white,
                contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide(color: AppColors.divider.withValues(alpha: 0.6)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                ),
              ),
            ),
          ),
          10.wBox,

          // Filter Icon with Badge
          Obx(() {
            final count = ctrl.activeFilterCount;
            return Material(
              color: count > 0 ? AppColors.primary.withValues(alpha: 0.08) : Colors.white,
              borderRadius: BorderRadius.circular(12.r),
              child: InkWell(
                onTap: () => _showFilterSheet(context),
                borderRadius: BorderRadius.circular(12.r),
                child: Container(
                  width: 44.w,
                  height: 44.h,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: count > 0 ? AppColors.primary.withValues(alpha: 0.3) : AppColors.divider.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Icon(
                        Icons.tune_rounded,
                        size: 20.w,
                        color: count > 0 ? AppColors.primary : AppColors.textMuted,
                      ),
                      if (count > 0)
                        Positioned(
                          top: 6.h,
                          right: 6.w,
                          child: Container(
                            width: 16.w,
                            height: 16.w,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: AppText(
                                '$count',
                                size: 9,
                                weight: FontWeight.w800,
                                color: Colors.white,
                                family: context.fontBold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // ACTIVE FILTER CHIPS — Dismissible
  // ═══════════════════════════════════════════════════════════════
  Widget _buildActiveFilterChips(BuildContext context) {
    return Obx(() {
      final chips = <Widget>[];

      // Kind filter chip
      if (ctrl.selectedKind.value != 'all') {
        chips.add(_filterChip(
          context,
          label: ctrl.getKindLabel(ctrl.selectedKind.value),
          icon: Icons.category_outlined,
          color: AppColors.primary,
          onRemove: () => ctrl.setKind('all'),
        ));
      }

      // Category filter chip
      if (ctrl.selectedCategoryId.value != 'all') {
        final catName = ctrl.getCategoryName(ctrl.selectedCategoryId.value);
        chips.add(_filterChip(
          context,
          label: catName,
          icon: Icons.label_outline_rounded,
          color: const Color(0xFF8B5CF6),
          onRemove: () => ctrl.setCategoryId('all'),
        ));
      }

      // Unpaid filter chip
      if (ctrl.unpaidOnly.value) {
        chips.add(_filterChip(
          context,
          label: 'Unpaid only',
          icon: Icons.warning_amber_rounded,
          color: const Color(0xFFB45309),
          onRemove: () => ctrl.setUnpaidOnly(false),
        ));
      }

      if (chips.isEmpty) return const SizedBox.shrink();

      return Padding(
        padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 4.h),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              ...chips,
              6.wBox,
              // Clear all button
              InkWell(
                onTap: ctrl.clearAllFilters,
                borderRadius: BorderRadius.circular(8.r),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  child: AppText(
                    'Clear all',
                    size: 11,
                    weight: FontWeight.w600,
                    color: AppColors.textMuted,
                    family: context.fontMedium,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _filterChip(
    BuildContext context, {
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onRemove,
  }) {
    return Container(
      margin: EdgeInsets.only(right: 8.w),
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.w, color: color),
          5.wBox,
          AppText(
            label,
            size: 11,
            weight: FontWeight.w600,
            family: context.fontBold,
            color: color,
          ),
          6.wBox,
          InkWell(
            onTap: onRemove,
            child: Icon(Icons.close_rounded, size: 14.w, color: color.withValues(alpha: 0.7)),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // FILTER BOTTOM SHEET
  // ═══════════════════════════════════════════════════════════════
  void _showFilterSheet(BuildContext context) {
    // Local copies of filter values
    final tempKind = ctrl.selectedKind.value.obs;
    final tempCategoryId = ctrl.selectedCategoryId.value.obs;
    final tempUnpaid = ctrl.unpaidOnly.value.obs;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.75),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Handle + Title ─────────────────────
              Padding(
                padding: EdgeInsets.fromLTRB(20.w, 12.h, 12.w, 0),
                child: Column(
                  children: [
                    Center(
                      child: Container(
                        width: 36.w,
                        height: 4.h,
                        decoration: BoxDecoration(
                          color: AppColors.divider,
                          borderRadius: BorderRadius.circular(2.r),
                        ),
                      ),
                    ),
                    12.hBox,
                    Row(
                      children: [
                        AppText(
                          'Filters',
                          size: 18,
                          weight: FontWeight.w800,
                          family: context.fontBold,
                          color: AppColors.textH1,
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () {
                            tempKind.value = 'all';
                            tempCategoryId.value = 'all';
                            tempUnpaid.value = false;
                          },
                          child: AppText(
                            'Reset',
                            size: 13,
                            weight: FontWeight.w600,
                            color: AppColors.textMuted,
                            family: context.fontMedium,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              8.hBox,
              Divider(height: 1, color: AppColors.divider.withValues(alpha: 0.5)),

              // ── Filter Content (Scrollable) ────────
              Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 8.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── KIND FILTER ─────────────
                      AppText(
                        'TYPE',
                        size: 11,
                        weight: FontWeight.w700,
                        family: context.fontBold,
                        color: AppColors.textCaption,
                        letterSpacing: 1,
                      ),
                      10.hBox,
                      Wrap(
                        spacing: 8.w,
                        runSpacing: 8.h,
                        children: [
                          _kindChip(context, 'all', 'All', tempKind),
                          _kindChip(context, 'operating', 'Operating', tempKind),
                          _kindChip(context, 'labour', 'Labour', tempKind),
                          _kindChip(context, 'asset_purchase', 'Asset Purchase', tempKind),
                          _kindChip(context, 'loan_repayment', 'Loan Repayment', tempKind),
                          _kindChip(context, 'owner_drawing', 'Owner Drawing', tempKind),
                          _kindChip(context, 'tax', 'Tax', tempKind),
                        ],
                      ),

                      24.hBox,

                      // ── CATEGORY FILTER ─────────
                      AppText(
                        'CATEGORY',
                        size: 11,
                        weight: FontWeight.w700,
                        family: context.fontBold,
                        color: AppColors.textCaption,
                        letterSpacing: 1,
                      ),
                      10.hBox,
                      Obx(() {
                        return Column(
                          children: [
                            _categoryRadio(context, 'all', 'All categories', tempCategoryId),
                            ...ctrl.categories.map((cat) =>
                                _categoryRadio(context, cat.id, cat.name, tempCategoryId)),
                          ],
                        );
                      }),

                      20.hBox,

                      // ── UNPAID TOGGLE ───────────
                      Obx(() => Container(
                            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
                            decoration: BoxDecoration(
                              color: tempUnpaid.value
                                  ? const Color(0xFFFEF3C7).withValues(alpha: 0.5)
                                  : AppColors.surface,
                              borderRadius: BorderRadius.circular(12.r),
                              border: Border.all(
                                color: tempUnpaid.value
                                    ? const Color(0xFFF59E0B).withValues(alpha: 0.4)
                                    : AppColors.divider.withValues(alpha: 0.5),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.warning_amber_rounded,
                                  size: 18.w,
                                  color: tempUnpaid.value
                                      ? const Color(0xFFB45309)
                                      : AppColors.textMuted,
                                ),
                                10.wBox,
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      AppText(
                                        'Unpaid only',
                                        size: 14,
                                        weight: FontWeight.w600,
                                        family: context.fontBold,
                                        color: AppColors.textH1,
                                      ),
                                      2.hBox,
                                      AppText(
                                        'Show only expenses with outstanding balance',
                                        size: 11,
                                        color: AppColors.textMuted,
                                        family: context.fontRegular,
                                      ),
                                    ],
                                  ),
                                ),
                                Switch(
                                  value: tempUnpaid.value,
                                  onChanged: (val) => tempUnpaid.value = val,
                                  activeColor: const Color(0xFFB45309),
                                  activeTrackColor: const Color(0xFFFDE68A),
                                ),
                              ],
                            ),
                          )),

                      24.hBox,
                    ],
                  ),
                ),
              ),

              // ── Apply Button ───────────────────────
              Container(
                padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 16.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 8,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      // Apply all filters in a single batch
                      ctrl.applyFilters(
                        kind: tempKind.value,
                        categoryId: tempCategoryId.value,
                        unpaid: tempUnpaid.value,
                        date: ctrl.selectedDate.value,
                      );
                      Navigator.of(ctx).pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      elevation: 0,
                      padding: EdgeInsets.symmetric(vertical: 14.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    child: AppText(
                      'Apply Filters',
                      size: 15,
                      weight: FontWeight.w700,
                      family: context.fontBold,
                      color: Colors.white,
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

  Widget _kindChip(BuildContext context, String value, String label, RxString selected) {
    return Obx(() {
      final isSelected = selected.value == value;
      return GestureDetector(
        onTap: () => selected.value = value,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.white,
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.divider,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : [],
          ),
          child: AppText(
            label,
            size: 12,
            weight: isSelected ? FontWeight.w700 : FontWeight.w500,
            family: isSelected ? context.fontBold : context.fontMedium,
            color: isSelected ? Colors.white : AppColors.textH2,
          ),
        ),
      );
    });
  }

  Widget _categoryRadio(BuildContext context, String id, String name, RxString selected) {
    return Obx(() {
      final isSelected = selected.value == id;
      return InkWell(
        onTap: () => selected.value = id,
        borderRadius: BorderRadius.circular(8.r),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 10.h),
          child: Row(
            children: [
              Container(
                width: 20.w,
                height: 20.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? AppColors.primary : Colors.transparent,
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.divider,
                    width: isSelected ? 0 : 1.5,
                  ),
                ),
                child: isSelected
                    ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                    : null,
              ),
              12.wBox,
              Expanded(
                child: AppText(
                  name,
                  size: 14,
                  weight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  family: isSelected ? context.fontBold : context.fontRegular,
                  color: isSelected ? AppColors.textH1 : AppColors.textH2,
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  // ═══════════════════════════════════════════════════════════════
  // LOADING SHIMMER
  // ═══════════════════════════════════════════════════════════════
  Widget _buildLoadingShimmer() {
    return ListView.builder(
      padding: EdgeInsets.symmetric(vertical: 6.h),
      itemCount: 5,
      itemBuilder: (ctx, i) {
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
            ],
          ),
          child: Shimmer.fromColors(
            baseColor: Colors.grey.shade200,
            highlightColor: Colors.grey.shade50,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14.r),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Accent bar shimmer
                    Container(
                      width: 4.w,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(14.r),
                          bottomLeft: Radius.circular(14.r),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(12.w, 12.h, 14.w, 12.h),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 70.w,
                                  height: 20.h,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(6.r),
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  width: 60.w,
                                  height: 14.h,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(4.r),
                                  ),
                                ),
                              ],
                            ),
                            10.hBox,
                            Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    height: 16.h,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(4.r),
                                    ),
                                  ),
                                ),
                                20.wBox,
                                Container(
                                  width: 50.w,
                                  height: 18.h,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(4.r),
                                  ),
                                ),
                              ],
                            ),
                            10.hBox,
                            Row(
                              children: [
                                Container(
                                  width: 90.w,
                                  height: 12.h,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(4.r),
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  width: 40.w,
                                  height: 16.h,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(5.r),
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
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // EMPTY STATE
  // ═══════════════════════════════════════════════════════════════
  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(40.r),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(20.r),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.06),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.receipt_long_outlined, size: 48.w, color: AppColors.primary.withValues(alpha: 0.6)),
            ),
            20.hBox,
            AppText(
              'No expenses found',
              size: 17,
              weight: FontWeight.w700,
              family: context.fontBold,
              color: AppColors.textH1,
            ),
            8.hBox,
            Obx(() => AppText(
                  ctrl.activeFilterCount > 0
                      ? 'Try adjusting your filters or search query.'
                      : 'No expenses recorded for ${ctrl.formattedCurrentMonth}.',
                  size: 13,
                  color: AppColors.textMuted,
                  align: TextAlign.center,
                  family: context.fontRegular,
                )),
            24.hBox,
            Obx(() {
              if (ctrl.activeFilterCount > 0) {
                return OutlinedButton.icon(
                  onPressed: ctrl.clearAllFilters,
                  icon: Icon(Icons.filter_alt_off_rounded, size: 16.w, color: AppColors.primary),
                  label: AppText('Clear filters', size: 13, color: AppColors.primary, weight: FontWeight.w600),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primary),
                    padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.r)),
                  ),
                );
              }
              return ElevatedButton.icon(
                onPressed: () => showRecordExpenseSheet(context),
                icon: const Icon(Icons.add_rounded, color: Colors.white, size: 18),
                label: AppText('Record an expense', size: 13, color: Colors.white, weight: FontWeight.w700),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  elevation: 0,
                  padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 11.h),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.r)),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // MONTH PICKER
  // ═══════════════════════════════════════════════════════════════
  void _pickMonth(BuildContext context) {
    final currentYear = ctrl.selectedMonth.value.year.obs;

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
          ),
          padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 20.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 36.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              ),
              16.hBox,

              // Year navigator
              Obx(() => Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left_rounded, color: AppColors.textH1),
                        onPressed: () => currentYear.value--,
                      ),
                      AppText(
                        '${currentYear.value}',
                        size: 18,
                        weight: FontWeight.w800,
                        family: context.fontBold,
                        color: AppColors.textH1,
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right_rounded, color: AppColors.textH1),
                        onPressed: () => currentYear.value++,
                      ),
                    ],
                  )),
              16.hBox,

              // Month Grid (4x3)
              Obx(() {
                    // Read observable eagerly so GetX registers dependency
                    final year = currentYear.value;
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        mainAxisSpacing: 10.h,
                        crossAxisSpacing: 10.w,
                        childAspectRatio: 1.8,
                      ),
                      itemCount: 12,
                      itemBuilder: (_, i) {
                        final isSelected = year == ctrl.selectedMonth.value.year &&
                            (i + 1) == ctrl.selectedMonth.value.month;
                        final isCurrentMonth = year == DateTime.now().year &&
                            (i + 1) == DateTime.now().month;

                        return GestureDetector(
                          onTap: () {
                            ctrl.setMonth(DateTime(year, i + 1, 1));
                            Navigator.of(ctx).pop();
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primary
                                  : isCurrentMonth
                                      ? AppColors.primary.withValues(alpha: 0.08)
                                      : Colors.transparent,
                              borderRadius: BorderRadius.circular(10.r),
                              border: isCurrentMonth && !isSelected
                                  ? Border.all(color: AppColors.primary.withValues(alpha: 0.3))
                                  : null,
                            ),
                            alignment: Alignment.center,
                            child: AppText(
                              months[i],
                              size: 13,
                              weight: isSelected ? FontWeight.w700 : FontWeight.w500,
                              family: isSelected ? context.fontBold : context.fontMedium,
                              color: isSelected ? Colors.white : AppColors.textH2,
                            ),
                          ),
                        );
                      },
                    );
                  }),
              12.hBox,
            ],
          ),
        );
      },
    );
  }
}
