import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:rentiko/app/data/models/rental_model.dart';
import 'package:rentiko/app/presentation/controller/rentals_controller.dart';
import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'package:rentiko/core/theme/colors.dart';
import 'package:rentiko/shared/widgets/app_text.dart';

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
              color: const Color(0xFFFF6B00),
              child: Obx(() {
                if (rentalsCtrl.isLoading.value) {
                  return const Center(
                    child: CircularProgressIndicator(color: Color(0xFFFF6B00)),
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
                            color: Color(0xFFFF6B00),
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
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 14.h),
      color: Colors.white,
      child: Text(
        'Rentals',
        style: TextStyle(
          fontSize: 22.sp,
          fontWeight: FontWeight.w800,
          color: AppColors.textH1,
          fontFamily: context.fontBold,
        ),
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
      padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 10.h),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 42.h,
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: TextField(
                controller: rentalsCtrl.searchInputCtrl,
                onChanged: (val) => rentalsCtrl.searchQuery.value = val,
                style: TextStyle(fontSize: 13.sp, color: AppColors.textH1),
                decoration: InputDecoration(
                  hintText: 'Search customer, company, site...',
                  hintStyle: TextStyle(
                    fontSize: 13.sp,
                    color: AppColors.textCaption,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: AppColors.textMuted,
                    size: 20.w,
                  ),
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
                  contentPadding: EdgeInsets.symmetric(vertical: 10.h),
                ),
              ),
            ),
          ),
          10.wBox,

          // Filter Button Trigger
          InkWell(
            onTap: () => _showFilterBottomSheet(context, rentalsCtrl),
            borderRadius: BorderRadius.circular(10.r),
            child: Container(
              height: 42.h,
              width: 42.h,
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(Icons.tune_rounded, color: AppColors.textH2, size: 20.w),
                  Obx(() {
                    final hasFilter =
                        rentalsCtrl.selectedStageFilter.value != 'all' ||
                        rentalsCtrl.dateFrom.value != null;
                    if (!hasFilter) return const SizedBox.shrink();
                    return Positioned(
                      top: 8.h,
                      right: 8.w,
                      child: Container(
                        width: 8.w,
                        height: 8.w,
                        decoration: const BoxDecoration(
                          color: Color(0xFFFF6B00),
                          shape: BoxShape.circle,
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showFilterBottomSheet(
    BuildContext context,
    RentalsController rentalsCtrl,
  ) {
    Get.bottomSheet(
      Container(
        padding: EdgeInsets.all(20.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Filter & Sort Rentals',
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textH1,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      rentalsCtrl.resetFilters();
                      Get.back();
                    },
                    child: const Text('Reset All'),
                  ),
                ],
              ),
              16.hBox,
              Text(
                'Stage',
                style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600),
              ),
              8.hBox,
              Obx(
                () => Wrap(
                  spacing: 8.w,
                  runSpacing: 8.h,
                  children: [
                    _buildChip(rentalsCtrl, 'all', 'All Stages'),
                    _buildChip(rentalsCtrl, 'ready', 'Ready'),
                    _buildChip(rentalsCtrl, 'rented', 'Rented'),
                    _buildChip(
                      rentalsCtrl,
                      'return_verified',
                      'Return Verified',
                    ),
                    _buildChip(rentalsCtrl, 'closed', 'Closed'),
                  ],
                ),
              ),
              16.hBox,
              Text(
                'Sort Order',
                style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600),
              ),
              8.hBox,
              Obx(
                () => DropdownButtonFormField<String>(
                  value: rentalsCtrl.selectedSort.value,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 10.h,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Default Sort')),
                    DropdownMenuItem(
                      value: '-date',
                      child: Text('Event Date (Newest First)'),
                    ),
                    DropdownMenuItem(
                      value: 'date',
                      child: Text('Event Date (Oldest First)'),
                    ),
                    DropdownMenuItem(
                      value: '-closedAt',
                      child: Text('Closed Date (Newest First)'),
                    ),
                    DropdownMenuItem(
                      value: 'closedAt',
                      child: Text('Closed Date (Oldest First)'),
                    ),
                  ],

                  onChanged: (val) {
                    if (val != null) rentalsCtrl.selectedSort.value = val;
                  },
                ),
              ),
              20.hBox,
              SizedBox(
                width: double.infinity,
                height: 44.h,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF6B00),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                  ),
                  onPressed: () {
                    rentalsCtrl.fetchRentals(isRefresh: true);
                    Get.back();
                  },
                  child: Text(
                    'Apply Filters',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14.sp,
                    ),
                  ),
                ),
              ),
              10.hBox,
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChip(RentalsController ctrl, String value, String label) {
    final isSelected = ctrl.selectedStageFilter.value == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: const Color(0xFFFF6B00).withValues(alpha: 0.15),
      labelStyle: TextStyle(
        color: isSelected ? const Color(0xFFFF6B00) : AppColors.textH2,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      onSelected: (_) => ctrl.selectedStageFilter.value = value,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 3. Rental Card Component Matching Image 2 Reference UI
// ─────────────────────────────────────────────────────────────────────────────
class _RentalCard extends StatelessWidget {
  final RentalModel rental;
  final VoidCallback onTap;

  const _RentalCard({required this.rental, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: const Color(0xFFEEF2F6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14.r),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14.r),
          child: Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Top Row: Customer Name & Stage Badge ──────────────────────
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            rental.customerName,
                            style: TextStyle(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textH1,
                              fontFamily: context.fontBold,
                            ),
                          ),
                          if (rental.companyName != null &&
                              rental.companyName!.trim().isNotEmpty) ...[
                            2.hBox,
                            Text(
                              rental.companyName!,
                              style: TextStyle(
                                fontSize: 12.sp,
                                color: AppColors.textMuted,
                                fontFamily: context.fontRegular,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    // Stage Badge (Completed, Rented, Ready, Return Verified)
                    _buildStageBadge(context, rental.stage),
                  ],
                ),

                12.hBox,

                // ── Middle Section: Site Name & Event Date Range ──────────────
                Row(
                  children: [
                    Icon(
                      Icons.business_center_outlined,
                      size: 15.w,
                      color: AppColors.textCaption,
                    ),
                    6.wBox,
                    Expanded(
                      child: Text(
                        rental.siteName,
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: AppColors.textH2,
                          fontWeight: FontWeight.w500,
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
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 14.w,
                      color: AppColors.textCaption,
                    ),
                    6.wBox,
                    Text(
                      rental.displayDateRange,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),

                14.hBox,
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                10.hBox,

                // ── Bottom Row: Closed Date / Stage info on Left, Issues on Right ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Left Status Info
                    Expanded(
                      child: Text(
                        rental.isClosed
                            ? 'Closed · ${rental.formattedClosedDate}'
                            : (rental.itemCounts != null &&
                                      rental.itemCounts!.atSite > 0
                                  ? '${rental.itemCounts!.atSite} items at site'
                                  : 'Stage · ${rental.stageBadgeText}'),
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: AppColors.textCaption,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),

                    // Right Side Issue Badges (No issues, damage reported, items missing)
                    _buildIssuesBadges(rental),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStageBadge(BuildContext context, String stage) {
    Color bg;
    Color fg;
    String text;

    switch (stage.toLowerCase()) {
      case 'closed':
        bg = const Color(0xFFDCFCE7); // Light Green
        fg = const Color(0xFF15803D);
        text = 'Completed';
        break;
      case 'rented':
        bg = const Color(0xFFDBEAFE); // Light Blue
        fg = const Color(0xFF1D4ED8);
        text = 'Ongoing';
        break;
      case 'return_verified':
      case 'return_verification':
        bg = const Color(0xFFF3E8FF); // Light Purple
        fg = const Color(0xFF6B21A8);
        text = 'Return Verification';
        break;
      case 'ready':
      default:
        bg = const Color(0xFFE0F2FE); // Light Sky
        fg = const Color(0xFF0369A1);
        text = 'Upcoming';
        break;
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

  Widget _buildIssuesBadges(RentalModel rental) {
    final issues = rental.issues;

    // No issues state (Green checkmark badge matching Image 2)
    if (issues == null || issues.hasNoIssues) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
        decoration: BoxDecoration(
          color: const Color(0xFFDCFCE7),
          borderRadius: BorderRadius.circular(10.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_outline_rounded,
              color: const Color(0xFF15803D),
              size: 13.w,
            ),
            4.wBox,
            Text(
              'No issues',
              style: TextStyle(
                fontSize: 11.sp,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF15803D),
              ),
            ),
          ],
        ),
      );
    }

    // Damaged and Missing Badges
    final List<Widget> badgeList = [];

    if (issues.damaged > 0) {
      badgeList.add(
        Container(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF3C7), // Light amber/orange
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: const Color(0xFFB45309),
                size: 13.w,
              ),
              4.wBox,
              Text(
                '${issues.damaged} damage${issues.damaged > 1 ? "s" : ""}',
                style: TextStyle(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFB45309),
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
            color: const Color(0xFFFEE2E2), // Light red
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cancel_outlined,
                color: const Color(0xFFB91C1C),
                size: 13.w,
              ),
              4.wBox,
              Text(
                '${issues.missing} missing',
                style: TextStyle(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFB91C1C),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Wrap(spacing: 6.w, children: badgeList);
  }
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
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.inventory_2_outlined,
              size: 44.w,
              color: AppColors.textCaption,
            ),
          ),
          16.hBox,
          AppText(
            'No Rentals Found',
            size: 16,
            weight: FontWeight.w700,
            family: context.fontBold,
            color: AppColors.textH1,
          ),
          8.hBox,
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 40.w),
            child: AppText(
              rentalsCtrl.searchQuery.value.isNotEmpty
                  ? 'No rentals match your search "${rentalsCtrl.searchQuery.value}"'
                  : 'There are currently no rentals available.',
              size: 13,
              color: AppColors.textMuted,
              align: TextAlign.center,
            ),
          ),
          20.hBox,
          ElevatedButton.icon(
            onPressed: () => rentalsCtrl.fetchRentals(isRefresh: true),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Refresh'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF6B00),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10.r),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
