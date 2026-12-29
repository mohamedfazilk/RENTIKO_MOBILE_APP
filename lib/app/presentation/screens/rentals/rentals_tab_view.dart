import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:rentiko/app/data/models/rental_model.dart';
import 'package:rentiko/app/presentation/controller/rentals_controller.dart';
import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'package:rentiko/core/extensions/string_ext.dart';
import 'package:rentiko/core/theme/colors.dart';

class RentalsTabView extends StatelessWidget {
  const RentalsTabView({super.key});

  @override
  Widget build(BuildContext context) {
    final rentalsCtrl = Get.put(RentalsController());

    return SafeArea(
      child: Column(
        children: [
          // ── 1. Top Header Bar (Rentals title) ──────────────────────────────
          const _RentalsHeader(),

          // ── 2. Search & Filter Bar ──────────────────────────────────────────
          _RentalsSearchBar(rentalsCtrl: rentalsCtrl),

          12.hBox,

          // ── 3. Main Rental List Grouped by Month ────────────────────────────
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => rentalsCtrl.fetchRentals(isRefresh: true),
              color: AppColors.primary,
              child: Obx(() {
                if (rentalsCtrl.isLoading.value &&
                    rentalsCtrl.rentals.isEmpty) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                }

                if (rentalsCtrl.rentals.isEmpty) {
                  return _RentalsEmptyState(rentalsCtrl: rentalsCtrl);
                }

                final groups = rentalsCtrl.groupedRentals;
                final monthKeys = groups.keys.toList();

                return ListView.builder(
                  controller: rentalsCtrl.scrollController,
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 24.h),
                  itemCount:
                      monthKeys.length +
                      (rentalsCtrl.isLoadingMore.value ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == monthKeys.length) {
                      return Padding(
                        padding: EdgeInsets.symmetric(vertical: 16.h),
                        child: const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                        ),
                      );
                    }

                    final monthKey = monthKeys[index];
                    final rentalList = groups[monthKey] ?? [];

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // // Month Header (e.g. JUL 2025)
                        // Padding(
                        //   padding: EdgeInsets.only(top: 12.h, bottom: 8.h, left: 4.w),
                        //   child: Text(
                        //     monthKey,
                        //     style: TextStyle(
                        //       fontSize: 12.sp,
                        //       fontWeight: FontWeight.w800,
                        //       letterSpacing: 1.2,
                        //       color: AppColors.textCaption,
                        //       fontFamily: context.fontBold,
                        //     ),
                        //   ),
                        // ),

                        // List of cards in this month
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: rentalList.length,
                          padding: EdgeInsets.zero,
                          separatorBuilder: (_, __) => 12.hBox,
                          itemBuilder: (ctx, itemIndex) {
                            final rental = rentalList[itemIndex];
                            return _RentalCard(
                              rental: rental,
                              onTap: () => rentalsCtrl.handleRentalAction(
                                rental,
                                context,
                              ),
                            );
                          },
                        ),

                        16.hBox,
                      ],
                    );
                  },
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 1. Top Header Bar
// ─────────────────────────────────────────────────────────────────────────────
class _RentalsHeader extends StatelessWidget {
  const _RentalsHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20.w, 14.h, 20.w, 10.h),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: const Color(0xFFF1F5F9), width: 1),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 4.w,
            height: 22.h,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.primary, AppColors.primary],
              ),
              borderRadius: BorderRadius.circular(2.r),
            ),
          ),
          10.wBox,
          Text(
            'Rentals',
            style: TextStyle(
              fontSize: 22.sp,
              fontWeight: FontWeight.w800,
              color: AppColors.textH1,
              fontFamily: context.fontBold,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 2. Search & Filter Bar
// ─────────────────────────────────────────────────────────────────────────────
class _RentalsSearchBar extends StatelessWidget {
  final RentalsController rentalsCtrl;

  const _RentalsSearchBar({required this.rentalsCtrl});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 12.h),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 44.h,
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: TextField(
                onTapOutside: (_) =>
                    FocusManager.instance.primaryFocus?.unfocus(),
                controller: rentalsCtrl.searchInputCtrl,
                onChanged: (val) => rentalsCtrl.searchQuery.value = val,
                style: TextStyle(fontSize: 13.sp, color: AppColors.textH1),
                decoration: InputDecoration(
                  hintText: 'Search customer, company, site...',
                  hintStyle: TextStyle(
                    fontSize: 13.sp,
                    color: AppColors.textCaption,
                  ),
                  prefixIcon: Padding(
                    padding: EdgeInsets.only(left: 12.w, right: 8.w),
                    child: Icon(
                      Icons.search_rounded,
                      color: AppColors.textMuted,
                      size: 20.w,
                    ),
                  ),
                  prefixIconConstraints: BoxConstraints(minWidth: 36.w),
                  suffixIcon: Obx(
                    () => rentalsCtrl.searchQuery.value.isNotEmpty
                        ? IconButton(
                            icon: Icon(
                              Icons.clear_rounded,
                              size: 18.w,
                              color: AppColors.textMuted,
                            ),
                            onPressed: rentalsCtrl.clearSearch,
                          )
                        : const SizedBox.shrink(),
                  ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 12.h),
                ),
              ),
            ),
          ),
          10.wBox,

          // Filter Button
          Obx(() {
            final hasFilter =
                (!rentalsCtrl.selectedStageFilters.contains('all') &&
                    rentalsCtrl.selectedStageFilters.isNotEmpty) ||
                (rentalsCtrl.selectedSort.value.isNotEmpty &&
                    rentalsCtrl.selectedSort.value != 'recently_updated') ||
                rentalsCtrl.dateFrom.value != null ||
                rentalsCtrl.activeOverrideStageFilter.value != null;

            return GestureDetector(
              onTap: () => _showFilterBottomSheet(context, rentalsCtrl),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 44.h,
                width: 44.h,
                decoration: BoxDecoration(
                  color: hasFilter
                      ? AppColors.primary.withValues(alpha: 0.08)
                      : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: hasFilter
                        ? AppColors.primary.withValues(alpha: 0.3)
                        : const Color(0xFFE2E8F0),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      Icons.tune_rounded,
                      color: hasFilter ? AppColors.primary : AppColors.textH2,
                      size: 20.w,
                    ),
                    if (hasFilter)
                      Positioned(
                        top: 8.h,
                        right: 8.w,
                        child: Container(
                          width: 8.w,
                          height: 8.w,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  void _showFilterBottomSheet(
    BuildContext context,
    RentalsController rentalsCtrl,
  ) {
    final tempStages = RxList<String>.from(rentalsCtrl.selectedStageFilters);
    final tempSort = rentalsCtrl.selectedSort.value.obs;

    void toggleStage(String value) {
      if (value == 'all') {
        tempStages.assignAll(['all']);
      } else {
        tempStages.remove('all');
        if (tempStages.contains(value)) {
          tempStages.remove(value);
        } else {
          tempStages.add(value);
        }
        if (tempStages.isEmpty) {
          tempStages.assignAll(['all']);
        }
      }
    }

    Get.bottomSheet(
      Container(
        padding: EdgeInsets.all(20.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── Drag Handle ─────────────────────────────────
                Center(
                  child: Container(
                    width: 40.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(2.r),
                    ),
                  ),
                ),
                16.hBox,

                // ── Header ──────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(8.w),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          child: Icon(
                            Icons.tune_rounded,
                            color: AppColors.primary,
                            size: 18.w,
                          ),
                        ),
                        10.wBox,
                        Text(
                          'Filter & Sort',
                          style: TextStyle(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textH1,
                            fontFamily: context.fontBold,
                          ),
                        ),
                      ],
                    ),
                    TextButton.icon(
                      onPressed: () {
                        rentalsCtrl.resetFilters();
                        Get.back();
                      },
                      icon: Icon(
                        Icons.refresh_rounded,
                        size: 16.w,
                        color: AppColors.textMuted,
                      ),
                      label: Text(
                        'Reset',
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                20.hBox,

                // ── Stage Section ───────────────────────────────
                Row(
                  children: [
                    Icon(
                      Icons.layers_outlined,
                      size: 16.w,
                      color: AppColors.textMuted,
                    ),
                    6.wBox,
                    Text(
                      'Stage',
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textH2,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
                10.hBox,
                Wrap(
                  spacing: 8.w,
                  runSpacing: 8.h,
                  children: [
                    _buildChip(
                      tempStages,
                      'all',
                      'All Stages',
                      () => toggleStage('all'),
                    ),
                    _buildChip(
                      tempStages,
                      'upcoming',
                      'Upcoming',
                      () => toggleStage('upcoming'),
                    ),
                    _buildChip(
                      tempStages,
                      'ongoing',
                      'Ongoing',
                      () => toggleStage('ongoing'),
                    ),
                    _buildChip(
                      tempStages,
                      'return_verified',
                      'Return Verified',
                      () => toggleStage('return_verified'),
                    ),
                    _buildChip(
                      tempStages,
                      'inventory_settled',
                      'Inventory Settled',
                      () => toggleStage('inventory_settled'),
                    ),
                  ],
                ),
                20.hBox,

                // ── Sort Section ────────────────────────────────
                Row(
                  children: [
                    Icon(
                      Icons.sort_rounded,
                      size: 16.w,
                      color: AppColors.textMuted,
                    ),
                    6.wBox,
                    Text(
                      'Sort Order',
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textH2,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
                10.hBox,
                Obx(
                  () => DropdownButtonFormField<String>(
                    value: tempSort.value,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                        borderSide: const BorderSide(
                          color: AppColors.primary,
                          width: 1.5,
                        ),
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 12.h,
                      ),
                    ),
                    style: TextStyle(fontSize: 13.sp, color: AppColors.textH1),
                    items: [
                      DropdownMenuItem(
                        value: '',
                        child: Text(
                          'Default Sort',
                          style: TextStyle(
                            fontSize: 13.sp,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'event_date_desc',
                        child: Text(
                          'Event Date (Newest First)',
                          style: TextStyle(fontSize: 13.sp),
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'event_date_asc',
                        child: Text(
                          'Event Date (Oldest First)',
                          style: TextStyle(fontSize: 13.sp),
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'recently_updated',
                        child: Text(
                          'Recently Updated',
                          style: TextStyle(fontSize: 13.sp),
                        ),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) tempSort.value = val;
                    },
                  ),
                ),
                24.hBox,

                // ── Apply Button ────────────────────────────────
                SizedBox(
                  width: double.infinity,
                  height: 48.h,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                      shadowColor: AppColors.primary.withValues(alpha: 0.3),
                    ),
                    onPressed: () {
                      rentalsCtrl.selectedStageFilters.assignAll(tempStages);
                      rentalsCtrl.selectedSort.value = tempSort.value;
                      rentalsCtrl.applyFilters();
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.check_rounded,
                          size: 18.w,
                          color: Colors.white,
                        ),
                        8.wBox,
                        Text(
                          'Apply Filters',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15.sp,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                10.hBox,
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChip(
    RxList<String> tempStages,
    String value,
    String label,
    VoidCallback onTap,
  ) {
    return Obx(() {
      final isSelected = tempStages.contains(value);
      return GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary.withValues(alpha: 0.1)
                : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(
              color: isSelected
                  ? AppColors.primary.withValues(alpha: 0.4)
                  : const Color(0xFFE2E8F0),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isSelected) ...[
                Icon(Icons.check_rounded, size: 14.w, color: AppColors.primary),
                4.wBox,
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5.sp,
                  color: isSelected ? AppColors.primary : AppColors.textH2,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 3. Premium Rental Card Component
// ─────────────────────────────────────────────────────────────────────────────
class _RentalCard extends StatelessWidget {
  final RentalModel rental;
  final VoidCallback onTap;

  const _RentalCard({required this.rental, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final stageStyle = _getStageStyle(rental.stage);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: stageStyle.accent.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16.r),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16.r),
          splashColor: stageStyle.accent.withValues(alpha: 0.08),
          highlightColor: stageStyle.accent.withValues(alpha: 0.04),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16.r),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Left Accent Strip ───────────────────────────────────────
                  Container(
                    width: 4.w,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          stageStyle.accent,
                          stageStyle.accent.withValues(alpha: 0.5),
                        ],
                      ),
                    ),
                  ),

                  // ── Card Content ────────────────────────────────────────────
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(14.w, 14.h, 16.w, 14.h),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── Row 1: Customer + Stage Badge ──────────
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Customer avatar circle
                              Container(
                                width: 36.w,
                                height: 36.w,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      stageStyle.accent.withValues(alpha: 0.15),
                                      stageStyle.accent.withValues(alpha: 0.05),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(10.r),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  rental.customerName.isNotEmpty
                                      ? rental.customerName[0].toUpperCase()
                                      : '?',
                                  style: TextStyle(
                                    fontSize: 15.sp,
                                    fontWeight: FontWeight.w800,
                                    color: stageStyle.accent,
                                    fontFamily: context.fontBold,
                                  ),
                                ),
                              ),
                              10.wBox,
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      rental.customerName.upperFirst,
                                      style: TextStyle(
                                        fontSize: 15.sp,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textH1,
                                        fontFamily: context.fontBold,
                                        height: 1.2,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (rental.companyName != null &&
                                        rental.companyName!
                                            .trim()
                                            .isNotEmpty) ...[
                                      2.hBox,
                                      Text(
                                        rental.companyName?.upperFirst ?? "",
                                        style: TextStyle(
                                          fontSize: 12.sp,
                                          color: AppColors.textMuted,
                                          fontFamily: context.fontRegular,
                                          height: 1.3,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              8.wBox,
                              _buildStageBadge(context, rental.stage),
                            ],
                          ),

                          12.hBox,

                          // ── Row 2: Site & Date info ────────────────
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10.w,
                              vertical: 8.h,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: EdgeInsets.all(4.w),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withValues(
                                          alpha: 0.08,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          6.r,
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.location_on_outlined,
                                        size: 13.w,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    8.wBox,
                                    Expanded(
                                      child: Text(
                                        rental.displayLocation.upperFirst,
                                        style: TextStyle(
                                          fontSize: 12.5.sp,
                                          color: AppColors.textH2,
                                          fontWeight: FontWeight.w600,
                                          height: 1.3,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                                6.hBox,
                                Row(
                                  children: [
                                    Container(
                                      padding: EdgeInsets.all(4.w),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withValues(
                                          alpha: 0.08,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          6.r,
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.calendar_today_outlined,
                                        size: 12.w,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    8.wBox,
                                    Expanded(
                                      child: Text(
                                        rental.displayDateRange,
                                        style: TextStyle(
                                          fontSize: 11.5.sp,
                                          color: AppColors.textMuted,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          10.hBox,

                          // ── Row 3: Status + Issues ─────────────────
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // Left: Status info
                              Expanded(
                                child: Row(
                                  children: [
                                    Icon(
                                      rental.isClosed
                                          ? Icons.check_circle_rounded
                                          : Icons.info_outline_rounded,
                                      size: 13.w,
                                      color: rental.isClosed
                                          ? const Color(0xFF10B981)
                                          : AppColors.textCaption,
                                    ),
                                    6.wBox,
                                    Expanded(
                                      child: Text(
                                        rental.isClosed
                                            ? 'Closed'
                                            : (rental.itemCounts != null &&
                                                      rental
                                                              .itemCounts!
                                                              .atSite >
                                                          0
                                                  ? '${rental.itemCounts!.atSite} items at site'
                                                  : rental.stageBadgeText),
                                        style: TextStyle(
                                          fontSize: 11.sp,
                                          color: rental.isClosed
                                              ? const Color(0xFF10B981)
                                              : AppColors.badgePopular,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // Right: Issue badges
                              _buildIssuesBadges(rental),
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

  Widget _buildStageBadge(BuildContext context, String stage) {
    final style = _getStageStyle(stage);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [style.bg, style.bg.withValues(alpha: 0.7)],
        ),
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: style.accent.withValues(alpha: 0.15),
          width: 0.5,
        ),
      ),
      child: Text(
        style.label,
        style: TextStyle(
          fontSize: 10.sp,
          fontWeight: FontWeight.w700,
          color: style.accent,
          letterSpacing: 0.2,
          fontFamily: context.fontBold,
        ),
      ),
    );
  }

  Widget _buildIssuesBadges(RentalModel rental) {
    final issues = rental.issues;

    if (issues == null || issues.hasNoIssues) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
        decoration: BoxDecoration(
          color: const Color(0xFFECFDF5),
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_rounded,
              color: const Color(0xFF10B981),
              size: 12.w,
            ),
            4.wBox,
            Text(
              'No issues',
              style: TextStyle(
                fontSize: 10.sp,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF059669),
              ),
            ),
          ],
        ),
      );
    }

    final List<Widget> badgeList = [];

    if (issues.damaged > 0) {
      badgeList.add(
        Container(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF7ED),
            borderRadius: BorderRadius.circular(20.r),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.warning_rounded,
                color: const Color(0xFFEA580C),
                size: 12.w,
              ),
              3.wBox,
              Text(
                '${issues.damaged} damage${issues.damaged > 1 ? "s" : ""}',
                style: TextStyle(
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFEA580C),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (issues.missing > 0) {
      badgeList.add(
        Container(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF2F2),
            borderRadius: BorderRadius.circular(20.r),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_rounded,
                color: const Color(0xFFDC2626),
                size: 12.w,
              ),
              3.wBox,
              Text(
                '${issues.missing} missing',
                style: TextStyle(
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFDC2626),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Wrap(spacing: 4.w, children: badgeList);
  }

  _StageStyle _getStageStyle(String stage) {
    final s = stage.toLowerCase();
    switch (s) {
      case 'closed':
      case 'completed':
        return _StageStyle(
          bg: const Color(0xFFDCFCE7),
          accent: const Color(0xFF15803D),
          label: 'Completed',
        );
      case 'inventory_settled':
        return _StageStyle(
          bg: const Color(0xFFDCFCE7),
          accent: const Color(0xFF15803D),
          label: 'Inventory Settled',
        );
      case 'ongoing':
      case 'rented':
      case 'active':
        return _StageStyle(
          bg: const Color(0xFFDBEAFE),
          accent: const Color(0xFF2563EB),
          label: 'Ongoing',
        );
      case 'return_verified':
      case 'return_verification':
        return _StageStyle(
          bg: const Color(0xFFF3E8FF),
          accent: const Color(0xFF7C3AED),
          label: 'Return Verified',
        );
      case 'upcoming':
      case 'ready':
        return _StageStyle(
          bg: const Color(0xFFFFF7ED),
          accent: const Color(0xFFEA580C),
          label: 'Upcoming',
        );
      default:
        final formatted = stage.replaceAll('_', ' ');
        final label = formatted.isNotEmpty
            ? formatted
                  .split(' ')
                  .map(
                    (w) =>
                        w.isNotEmpty ? w[0].toUpperCase() + w.substring(1) : '',
                  )
                  .join(' ')
            : 'Upcoming';
        return _StageStyle(
          bg: const Color(0xFFE0F2FE),
          accent: const Color(0xFF0369A1),
          label: label,
        );
    }
  }
}

class _StageStyle {
  final Color bg;
  final Color accent;
  final String label;

  const _StageStyle({
    required this.bg,
    required this.accent,
    required this.label,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// 4. Empty State Widget
// ─────────────────────────────────────────────────────────────────────────────
class _RentalsEmptyState extends StatelessWidget {
  final RentalsController rentalsCtrl;

  const _RentalsEmptyState({required this.rentalsCtrl});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(20.w),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.primary.withValues(alpha: 0.08),
                    AppColors.primary.withValues(alpha: 0.03),
                  ],
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.inventory_2_outlined,
                size: 48.w,
                color: AppColors.primary.withValues(alpha: 0.6),
              ),
            ),
            20.hBox,
            Text(
              'No Rentals Found',
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.textH1,
                fontFamily: context.fontBold,
              ),
            ),
            8.hBox,
            Text(
              rentalsCtrl.searchQuery.value.isNotEmpty
                  ? 'No rentals match "${rentalsCtrl.searchQuery.value}"'
                  : 'There are currently no rentals available.',
              style: TextStyle(
                fontSize: 13.sp,
                color: AppColors.textMuted,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            24.hBox,
            SizedBox(
              height: 42.h,
              child: ElevatedButton.icon(
                onPressed: () => rentalsCtrl.fetchRentals(isRefresh: true),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Refresh'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  textStyle: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14.sp,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
