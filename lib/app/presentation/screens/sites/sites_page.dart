import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:rentiko/app/data/models/site_model.dart';
import 'package:rentiko/app/presentation/controller/sites_controller.dart';
import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'package:rentiko/core/theme/colors.dart';
import 'package:rentiko/shared/widgets/app_text.dart';
import 'package:rentiko/shared/widgets/app_text_field.dart';
import 'package:rentiko/app/routes/app_routes.dart';


class SitesPage extends StatelessWidget {
  const SitesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.put(SitesController());

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            // ── Top Header ───────────────────────────────────────────
            _Header(ctrl: ctrl),

            // ── Search & Filter Bar ──────────────────────────────────
            _SearchAndFilterBar(ctrl: ctrl),

            12.hBox,

            // ── Sites List Content ────────────────────────────────────
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => ctrl.fetchSites(isRefresh: true),
                color: AppColors.primary,
                child: Obx(() {
                  if (ctrl.isLoading.value) {
                    return _SitesShimmerList();
                  }

                  final displaySites = ctrl.filteredSites;

                  if (displaySites.isEmpty) {
                    return _EmptySitesView(ctrl: ctrl);
                  }

                  final itemCount =
                      displaySites.length + (ctrl.isLoadingMore.value ? 1 : 0);

                  return ListView.separated(
                    controller: ctrl.scrollController,
                    padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 84.h),
                    itemCount: itemCount,
                    separatorBuilder: (_, __) => 14.hBox,
                    itemBuilder: (context, index) {
                      if (index == displaySites.length) {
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
                      final site = displaySites[index];
                      return _SiteCard(site: site, ctrl: ctrl);
                    },
                  );
                }),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateSiteBottomSheet(context, ctrl),
        backgroundColor: AppColors.primary,
        elevation: 4,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: Text(
          'Quick Site',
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
class _Header extends StatelessWidget {
  const _Header({required this.ctrl});
  final SitesController ctrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 14.h),
      color: Colors.white,
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(10.w),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Icon(
              Icons.domain_rounded,
              color: AppColors.primary,
              size: 24.w,
            ),
          ),
          12.wBox,
          AppText(
            'Sites Management',
            size: 20,
            weight: FontWeight.w700,
            family: context.fontBold,
            color: AppColors.textH1,
          ),
          const Spacer(),
          IconButton(
            onPressed: () => ctrl.fetchSites(isRefresh: true),
            icon: Icon(
              Icons.refresh_rounded,
              color: AppColors.textH2,
              size: 22.w,
            ),
            tooltip: 'Refresh Sites',
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ─────────────────────────────────────────────────────────────────────────────
//  Search & Filter Bar
// ─────────────────────────────────────────────────────────────────────────────
class _SearchAndFilterBar extends StatelessWidget {
  const _SearchAndFilterBar({required this.ctrl});
  final SitesController ctrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 12.h),
      child: Column(
        children: [
          Row(
            children: [
              // Search Input Field
              Expanded(
                child: Obx(
                  () => AppTextField(
                    controller: ctrl.searchCtrl,
                    hint: 'Search sites, customer, phone...',
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: AppColors.textCaption,
                      size: 20.w,
                    ),
                    suffixIcon: ctrl.searchQuery.value.isNotEmpty
                        ? IconButton(
                            icon: Icon(
                              Icons.close_rounded,
                              size: 18.w,
                              color: AppColors.textMuted,
                            ),
                            onPressed: () {
                              ctrl.searchCtrl.clear();
                              ctrl.searchQuery.value = '';
                            },
                          )
                        : null,
                    onChanged: (val) => ctrl.searchQuery.value = val,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 12.h,
                    ),
                    bgColor: AppColors.surface,
                    isOutlineBorder: true,
                    borderClr: Colors.transparent,
                    borderRadius: 12.r,
                  ),
                ),
              ),
              10.wBox,

              // Filter Icon Button with Badge
              Obx(() {
                final count = ctrl.activeFiltersCount;
                final hasActive = count > 0;
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _showSiteFilterBottomSheet(context, ctrl),
                    borderRadius: BorderRadius.circular(12.r),
                    child: Container(
                      width: 48.h,
                      height: 48.h,
                      decoration: BoxDecoration(
                        color: hasActive
                            ? AppColors.primary
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(
                          color: hasActive
                              ? AppColors.primary
                              : AppColors.divider,
                          width: 1,
                        ),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Icon(
                            Icons.tune_rounded,
                            color: hasActive ? Colors.white : AppColors.textH2,
                            size: 22.w,
                          ),
                          if (hasActive)
                            Positioned(
                              top: 6.h,
                              right: 6.w,
                              child: Container(
                                padding: EdgeInsets.all(4.w),
                                decoration: const BoxDecoration(
                                  color: Color(0xFFEF4444),
                                  shape: BoxShape.circle,
                                ),
                                constraints: BoxConstraints(
                                  minWidth: 14.w,
                                  minHeight: 14.w,
                                ),
                                child: Center(
                                  child: Text(
                                    '$count',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 9.sp,
                                      fontWeight: FontWeight.bold,
                                    ),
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

          // Active filter pills row (shown only when filters active)
          Obx(() {
            final hasFilter = ctrl.selectedFilter.value != 'ongoing';
            final hasDate = ctrl.dateFilterMode.value != 'all';
            if (!hasFilter && !hasDate) return const SizedBox.shrink();

            String statusLabel = '';
            switch (ctrl.selectedFilter.value) {
              case 'all':
                statusLabel = 'All Sites';
                break;
              case 'upcoming':
                statusLabel = 'Upcoming';
                break;
              case 'completed':
                statusLabel = 'Completed';
                break;
              case 'cancelled':
                statusLabel = 'Cancelled';
                break;
              default:
                statusLabel = ctrl.selectedFilter.value;
                break;
            }

            String dateLabel = '';
            if (ctrl.dateFilterMode.value == 'today') {
              dateLabel = 'Today';
            } else if (ctrl.dateFilterMode.value == 'custom') {
              final df = ctrl.dateFrom.value;
              final dt = ctrl.dateTo.value;
              if (df != null && dt != null) {
                dateLabel = '${df.month}/${df.day} - ${dt.month}/${dt.day}';
              } else {
                dateLabel = 'Custom Date';
              }
            }

            return Padding(
              padding: EdgeInsets.only(top: 10.h),
              child: Row(
                children: [
                  if (hasFilter) ...[
                    _ActiveFilterPill(
                      label: statusLabel,
                      onRemove: () => ctrl.selectedFilter.value = 'ongoing',
                    ),
                    6.wBox,
                  ],
                  if (hasDate) ...[
                    _ActiveFilterPill(
                      label: dateLabel,
                      icon: Icons.calendar_today_rounded,
                      onRemove: () => ctrl.setDateFilterAll(),
                    ),
                    6.wBox,
                  ],
                  const Spacer(),
                  GestureDetector(
                    onTap: () => ctrl.resetAllFilters(),
                    child: Text(
                      'Clear All',
                      style: TextStyle(
                        fontSize: 11.sp,
                        color: const Color(0xFFEF4444),
                        fontFamily: context.fontSemiBold,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _ActiveFilterPill extends StatelessWidget {
  const _ActiveFilterPill({
    required this.label,
    required this.onRemove,
    this.icon,
  });

  final String label;
  final VoidCallback onRemove;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12.w, color: AppColors.primary),
            4.wBox,
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11.sp,
              fontFamily: context.fontSemiBold,
              color: AppColors.primary,
            ),
          ),
          4.wBox,
          GestureDetector(
            onTap: onRemove,
            child: Icon(
              Icons.close_rounded,
              size: 14.w,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterOptionChip extends StatelessWidget {
  const _FilterOptionChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.divider,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.sp,
            fontFamily: isSelected
                ? context.fontSemiBold
                : context.fontRegular,
            color: isSelected ? Colors.white : AppColors.textH2,
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Site Filter Modal Bottom Sheet
// ─────────────────────────────────────────────────────────────────────────────
void _showSiteFilterBottomSheet(BuildContext context, SitesController ctrl) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
        child: SafeArea(
          top: false,
          child: Obx(() {
            final currentStatus = ctrl.selectedFilter.value;
            final dateMode = ctrl.dateFilterMode.value;
            final df = ctrl.dateFrom.value;
            final dt = ctrl.dateTo.value;

            String customDateText = 'Pick Date Range 📅';
            if (df != null && dt != null) {
              final dfStr = '${df.year}-${df.month.toString().padLeft(2, '0')}-${df.day.toString().padLeft(2, '0')}';
              final dtStr = '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
              customDateText = dfStr == dtStr ? dfStr : '$dfStr → $dtStr';
            }

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Drag handle
                Center(
                  child: Container(
                    width: 40.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2.r),
                    ),
                  ),
                ),
                16.hBox,

                // Header
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(8.w),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Icon(
                        Icons.tune_rounded,
                        color: AppColors.primary,
                        size: 20.w,
                      ),
                    ),
                    10.wBox,
                    AppText(
                      'Filter Sites',
                      size: 17,
                      weight: FontWeight.w700,
                      family: context.fontBold,
                      color: AppColors.textH1,
                    ),
                    const Spacer(),
                    if (ctrl.activeFiltersCount > 0)
                      TextButton(
                        onPressed: () {
                          ctrl.resetAllFilters();
                        },
                        child: Text(
                          'Reset',
                          style: TextStyle(
                            color: const Color(0xFFEF4444),
                            fontFamily: context.fontSemiBold,
                            fontSize: 13.sp,
                          ),
                        ),
                      ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                12.hBox,
                const Divider(height: 1, color: AppColors.divider),
                16.hBox,

                // Section 1: Status
                AppText(
                  'SITE STATUS',
                  size: 11,
                  weight: FontWeight.w700,
                  family: context.fontBold,
                  color: AppColors.textCaption,
                  letterSpacing: 0.8,
                ),
                10.hBox,
                Wrap(
                  spacing: 8.w,
                  runSpacing: 8.h,
                  children: [
                    _FilterOptionChip(
                      label: 'Ongoing',
                      isSelected: currentStatus == 'ongoing',
                      onTap: () => ctrl.selectedFilter.value = 'ongoing',
                    ),
                    _FilterOptionChip(
                      label: 'All Sites',
                      isSelected: currentStatus == 'all',
                      onTap: () => ctrl.selectedFilter.value = 'all',
                    ),
                    _FilterOptionChip(
                      label: 'Upcoming',
                      isSelected: currentStatus == 'upcoming',
                      onTap: () => ctrl.selectedFilter.value = 'upcoming',
                    ),
                    _FilterOptionChip(
                      label: 'Completed',
                      isSelected: currentStatus == 'completed',
                      onTap: () => ctrl.selectedFilter.value = 'completed',
                    ),
                    _FilterOptionChip(
                      label: 'Cancelled',
                      isSelected: currentStatus == 'cancelled',
                      onTap: () => ctrl.selectedFilter.value = 'cancelled',
                    ),
                  ],
                ),
                20.hBox,

                // Section 2: Date Filter
                AppText(
                  'DATE SCHEDULE',
                  size: 11,
                  weight: FontWeight.w700,
                  family: context.fontBold,
                  color: AppColors.textCaption,
                  letterSpacing: 0.8,
                ),
                10.hBox,
                Wrap(
                  spacing: 8.w,
                  runSpacing: 8.h,
                  children: [
                    _FilterOptionChip(
                      label: 'All Dates',
                      isSelected: dateMode == 'all',
                      onTap: () => ctrl.setDateFilterAll(),
                    ),
                    _FilterOptionChip(
                      label: 'Today',
                      isSelected: dateMode == 'today',
                      onTap: () => ctrl.setDateFilterToday(),
                    ),
                    _FilterOptionChip(
                      label: dateMode == 'custom'
                          ? customDateText
                          : 'Custom Date Range 📅',
                      isSelected: dateMode == 'custom',
                      onTap: () async {
                        await ctrl.pickCustomDateRange(context);
                      },
                    ),
                  ],
                ),
                24.hBox,

                // Apply Button
                SizedBox(
                  width: double.infinity,
                  height: 48.h,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      ctrl.fetchSites(isRefresh: true);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    child: Text(
                      'Apply Filters',
                      style: TextStyle(
                        color: Colors.white,
                        fontFamily: context.fontBold,
                        fontSize: 14.sp,
                      ),
                    ),
                  ),
                ),
              ],
            );
          }),
        ),
      );
    },
  );
}


// ─────────────────────────────────────────────────────────────────────────────
//  Site Card Item
// ─────────────────────────────────────────────────────────────────────────────
class _SiteCard extends StatelessWidget {
  const _SiteCard({required this.site, required this.ctrl});
  final SiteModel site;
  final SitesController ctrl;

  @override
  Widget build(BuildContext context) {
    final statusBgColor = _getStatusBgColor(site.status);
    final statusTextColor = _getStatusTextColor(site.status);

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
        border: Border.all(color: AppColors.divider.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header of Card: Name + Status Badge
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 10.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                      if (site.stage != null && site.stage!.isNotEmpty) ...[
                        4.hBox,
                        AppText(
                          'Stage: ${site.stage}',
                          size: 11,
                          color: AppColors.textMuted,
                          family: context.fontRegular,
                        ),
                      ],
                    ],
                  ),
                ),
                10.wBox,
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 4.h,
                  ),
                  decoration: BoxDecoration(
                    color: statusBgColor,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Text(
                    site.formattedStatus,
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontFamily: context.fontBold,
                      color: statusTextColor,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1, color: AppColors.divider),

          // Body Info Grid
          Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              children: [
                // Customer Name
                _InfoRow(
                  icon: Icons.person_outline_rounded,
                  label: 'Customer',
                  value: site.customer?.displayName ?? 'N/A',
                  iconColor: const Color(0xFF2563EB),
                ),
                8.hBox,

                // Contact Mobile
                if (site.mobile != null && site.mobile!.isNotEmpty) ...[
                  _InfoRow(
                    icon: Icons.phone_outlined,
                    label: 'Mobile',
                    value: site.mobile!,
                    iconColor: const Color(0xFF10B981),
                  ),
                  8.hBox,
                ],

                // Event Dates
                _InfoRow(
                  icon: Icons.calendar_today_rounded,
                  label: 'Date',
                  value: site.displayDates,
                  iconColor: const Color(0xFF8B5CF6),
                ),

                // Program Times (if set)
                if (site.displayTimes != 'Time not set') ...[
                  8.hBox,
                  _InfoRow(
                    icon: Icons.access_time_rounded,
                    label: 'Timing',
                    value: site.displayTimes,
                    iconColor: const Color(0xFFF59E0B),
                  ),
                ],

                // Event Location (if set)
                if (site.eventLocation != null &&
                    site.eventLocation!.isNotEmpty) ...[
                  8.hBox,
                  _InfoRow(
                    icon: Icons.location_on_outlined,
                    label: 'Location',
                    value: site.eventLocation!,
                    iconColor: const Color(0xFFEF4444),
                  ),
                ],

                // Notes
                if (site.notes != null && site.notes!.isNotEmpty) ...[
                  10.hBox,
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(10.w),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.notes_rounded,
                          size: 16.w,
                          color: AppColors.textCaption,
                        ),
                        8.wBox,
                        Expanded(
                          child: Text(
                            site.notes!,
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontFamily: context.fontRegular,
                              color: AppColors.textH2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          if (site.status.toLowerCase() != 'completed' &&
              site.status.toLowerCase() != 'cancelled') ...[
            const Divider(height: 1, color: AppColors.divider),

            // Bottom Actions Row
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        ctrl.initEditForm(site);
                        _showEditSiteBottomSheet(context, ctrl);
                      },
                      icon: Icon(
                        Icons.edit_calendar_rounded,
                        size: 15.w,
                        color: AppColors.primary,
                      ),
                      label: Text(
                        'Edit Basic Info',
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontFamily: context.fontSemiBold,
                          color: AppColors.primary,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.primaryMid),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 8.h),
                      ),
                    ),
                  ),
                  8.wBox,
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Get.toNamed(
                          AppRoutes.workEntries,
                          arguments: {
                            'siteId': site.id,
                            'siteName': site.name,
                          },
                        );
                      },
                      icon: Icon(
                        Icons.work_history_rounded,
                        size: 15.w,
                        color: Colors.white,
                      ),
                      label: Text(
                        'Work Entries',
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontFamily: context.fontSemiBold,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 8.h),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );

  }

  Color _getStatusBgColor(String status) {
    switch (status.toLowerCase()) {
      case 'ongoing':
      case 'ready':
      case 'active':
        return const Color(0xFFECFDF5);
      case 'completed':
        return const Color(0xFFF1F5F9);
      case 'cancelled':
        return const Color(0xFFFFE9ED);
      case 'upcoming':
      default:
        return const Color(0xFFEFF6FF);
    }
  }

  Color _getStatusTextColor(String status) {
    switch (status.toLowerCase()) {
      case 'ongoing':
      case 'ready':
      case 'active':
        return const Color(0xFF059669);
      case 'completed':
        return const Color(0xFF64748B);
      case 'cancelled':
        return const Color(0xFFEF4444);
      case 'upcoming':
      default:
        return const Color(0xFF2563EB);
    }
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.iconColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(6.w),
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8.r),
          ),
          child: Icon(icon, size: 14.w, color: iconColor),
        ),
        10.wBox,
        Text(
          '$label: ',
          style: TextStyle(
            fontSize: 12.sp,
            fontFamily: context.fontRegular,
            color: AppColors.textMuted,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13.sp,
              fontFamily: context.fontSemiBold,
              color: AppColors.textH1,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Create Quick Site Bottom Sheet
// ─────────────────────────────────────────────────────────────────────────────
const Color _inputBorderClr = Color(0xFFE2E8F0);

void _showCreateSiteBottomSheet(BuildContext context, SitesController ctrl) {
  ctrl.resetCreateForm();
  if (ctrl.parties.isEmpty) {
    ctrl.fetchParties();
  }

  Get.bottomSheet(
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: (MediaQuery.of(context).size.height -
                  MediaQuery.of(context).viewInsets.bottom) *
              0.88,
        ),
        padding: EdgeInsets.fromLTRB(
          20.w,
          20.h,
          20.w,
          20.h,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: SafeArea(
          top: false,
          bottom: MediaQuery.of(context).viewInsets.bottom == 0,
          child: Column(
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(8.w),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Icon(
                      Icons.flash_on_rounded,
                      color: AppColors.primary,
                      size: 20.w,
                    ),
                  ),
                  10.wBox,
                  AppText(
                    'Create Quick Site',
                    size: 18,
                    weight: FontWeight.w700,
                    family: context.fontBold,
                    color: AppColors.textH1,
                  ),
                ],
              ),
              IconButton(
                onPressed: () => Get.back(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          4.hBox,
          Align(
            alignment: Alignment.centerLeft,
            child: AppText(
              'Create an emergency site and assign crew for loading.',
              size: 12,
              color: AppColors.textMuted,
              family: context.fontRegular,
            ),
          ),
          14.hBox,

          Expanded(
            child: SingleChildScrollView(
              child: Form(
                key: ctrl.createFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Customer Choice Toggle (Existing vs New)
                    AppText(
                      'Customer Option',
                      size: 13,
                      weight: FontWeight.w600,
                      family: context.fontSemiBold,
                      color: AppColors.textH2,
                    ),
                    6.hBox,
                    Obx(() {
                      final isExisting = ctrl.isExistingCustomer.value;
                      return Container(
                        padding: EdgeInsets.all(4.w),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () =>
                                    ctrl.isExistingCustomer.value = true,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: EdgeInsets.symmetric(vertical: 10.h),
                                  decoration: BoxDecoration(
                                    color: isExisting
                                        ? AppColors.primary
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(10.r),
                                    boxShadow: isExisting
                                        ? [
                                            BoxShadow(
                                              color: AppColors.primary
                                                  .withValues(alpha: 0.2),
                                              blurRadius: 4,
                                              offset: const Offset(0, 2),
                                            ),
                                          ]
                                        : [],
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    'Existing Customer',
                                    style: TextStyle(
                                      fontSize: 12.sp,
                                      fontFamily: context.fontBold,
                                      color: isExisting
                                          ? Colors.white
                                          : AppColors.textH2,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () =>
                                    ctrl.isExistingCustomer.value = false,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: EdgeInsets.symmetric(vertical: 10.h),
                                  decoration: BoxDecoration(
                                    color: !isExisting
                                        ? AppColors.primary
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(10.r),
                                    boxShadow: !isExisting
                                        ? [
                                            BoxShadow(
                                              color: AppColors.primary
                                                  .withValues(alpha: 0.2),
                                              blurRadius: 4,
                                              offset: const Offset(0, 2),
                                            ),
                                          ]
                                        : [],
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    'New Customer',
                                    style: TextStyle(
                                      fontSize: 12.sp,
                                      fontFamily: context.fontBold,
                                      color: !isExisting
                                          ? Colors.white
                                          : AppColors.textH2,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    14.hBox,

                    // Existing Customer Picker vs New Customer Fields
                    Obx(() {
                      if (ctrl.isExistingCustomer.value) {
                        final party = ctrl.selectedParty.value;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              'Select Customer *',
                              size: 13,
                              weight: FontWeight.w600,
                              family: context.fontSemiBold,
                              color: AppColors.textH2,
                            ),
                            4.hBox,
                            GestureDetector(
                              onTap: () => _showCustomerPicker(context, ctrl),
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 14.w,
                                  vertical: 12.h,
                                ),
                                decoration: BoxDecoration(
                                  border: Border.all(color: _inputBorderClr),
                                  borderRadius: BorderRadius.circular(10.r),
                                  color: Colors.white,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            party?.displayName ??
                                                'Tap to select customer...',
                                            style: TextStyle(
                                              fontSize: 14.sp,
                                              fontFamily: party != null
                                                  ? context.fontBold
                                                  : context.fontRegular,
                                              color: party != null
                                                  ? AppColors.textH1
                                                  : AppColors.textCaption,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          if (party != null &&
                                              party
                                                  .subtitleText
                                                  .isNotEmpty) ...[
                                            2.hBox,
                                            Text(
                                              party.subtitleText,
                                              style: TextStyle(
                                                fontSize: 11.sp,
                                                color: AppColors.textMuted,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      Icons.person_search_rounded,
                                      color: AppColors.primary,
                                      size: 22.w,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      } else {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              'Customer Name *',
                              size: 13,
                              weight: FontWeight.w600,
                              family: context.fontSemiBold,
                              color: AppColors.textH2,
                            ),
                            4.hBox,
                            AppTextField(
                              controller: ctrl.newCustomerNameCtrl,
                              hint: 'e.g. Anjali Nair',
                              borderClr: _inputBorderClr,
                              borderRadius: 10.r,
                            ),
                            12.hBox,
                            AppText(
                              'Company Name',
                              size: 13,
                              weight: FontWeight.w600,
                              family: context.fontSemiBold,
                              color: AppColors.textH2,
                            ),
                            4.hBox,
                            AppTextField(
                              controller: ctrl.newCustomerCompanyCtrl,
                              hint: 'e.g. Nair Events',
                              borderClr: _inputBorderClr,
                              borderRadius: 10.r,
                            ),
                            12.hBox,
                            AppText(
                              'Customer Mobile',
                              size: 13,
                              weight: FontWeight.w600,
                              family: context.fontSemiBold,
                              color: AppColors.textH2,
                            ),
                            4.hBox,
                            AppTextField(
                              controller: ctrl.newCustomerMobileCtrl,
                              hint: 'e.g. 9444444444',
                              keyboardType: TextInputType.phone,
                              borderClr: _inputBorderClr,
                              borderRadius: 10.r,
                              suffixIcon: IconButton(
                                onPressed: () => ctrl.pickContactPhone(
                                  ctrl.newCustomerMobileCtrl,
                                ),
                                icon: Icon(
                                  Icons.contact_phone_rounded,
                                  color: AppColors.primary,
                                  size: 20.w,
                                ),
                                tooltip: 'Pick from device contacts',
                              ),
                            ),
                          ],
                        );
                      }
                    }),
                    14.hBox,

                    // Site Name
                    AppText(
                      'Site Name *',
                      size: 13,
                      weight: FontWeight.w600,
                      family: context.fontSemiBold,
                      color: AppColors.textH2,
                    ),
                    4.hBox,
                    AppTextField(
                      controller: ctrl.createSiteNameCtrl,
                      hint: 'e.g. Varkala House / Grand Hall',
                      borderClr: _inputBorderClr,
                      borderRadius: 10.r,
                    ),
                    14.hBox,

                    // Event Date Picker
                    AppText(
                      'Event Date *',
                      size: 13,
                      weight: FontWeight.w600,
                      family: context.fontSemiBold,
                      color: AppColors.textH2,
                    ),
                    4.hBox,
                    Obx(() {
                      final dateVal = ctrl.selectedDate.value;
                      final dateText = dateVal != null
                          ? '${dateVal.year}-${dateVal.month.toString().padLeft(2, '0')}-${dateVal.day.toString().padLeft(2, '0')}'
                          : 'Select Event Date';

                      return GestureDetector(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate:
                                ctrl.selectedDate.value ?? DateTime.now(),
                            firstDate: DateTime(2024),
                            lastDate: DateTime(2030),
                          );
                          if (picked != null) {
                            ctrl.selectedDate.value = picked;
                          }
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 14.w,
                            vertical: 14.h,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: _inputBorderClr),
                            borderRadius: BorderRadius.circular(10.r),
                            color: Colors.white,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                dateText,
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  fontFamily: context.fontRegular,
                                  color: dateVal != null
                                      ? AppColors.textH1
                                      : AppColors.textCaption,
                                ),
                              ),
                              Icon(
                                Icons.calendar_today_rounded,
                                color: AppColors.primary,
                                size: 18.w,
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    14.hBox,

                    // Contact Mobile Number
                    AppText(
                      'Site Contact Mobile',
                      size: 13,
                      weight: FontWeight.w600,
                      family: context.fontSemiBold,
                      color: AppColors.textH2,
                    ),
                    4.hBox,
                    AppTextField(
                      controller: ctrl.createMobileCtrl,
                      hint:
                          'e.g. 9444444444 (optional, defaults to customer mobile)',
                      keyboardType: TextInputType.phone,
                      borderClr: _inputBorderClr,
                      borderRadius: 10.r,
                      suffixIcon: IconButton(
                        onPressed: () =>
                            ctrl.pickContactPhone(ctrl.createMobileCtrl),
                        icon: Icon(
                          Icons.contact_phone_rounded,
                          color: AppColors.primary,
                          size: 20.w,
                        ),
                        tooltip: 'Pick from device contacts',
                      ),
                    ),
                    14.hBox,

                    // Setup Notes
                    AppText(
                      'Setup Notes / Remarks',
                      size: 13,
                      weight: FontWeight.w600,
                      family: context.fontSemiBold,
                      color: AppColors.textH2,
                    ),
                    4.hBox,
                    AppTextField(
                      controller: ctrl.createNotesCtrl,
                      hint: 'e.g. Urgent setup required by 5 PM',
                      maxLines: 2,
                      borderClr: _inputBorderClr,
                      borderRadius: 10.r,
                    ),
                    24.hBox,
                  ],
                ),
              ),
            ),
          ),

          // Submit Button
          Obx(() {
            return SizedBox(
              width: double.infinity,
              height: 48.h,
              child: ElevatedButton(
                onPressed: ctrl.isSubmitting.value
                    ? null
                    : () => ctrl.createQuickSite(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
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
                        'Create Quick Site',
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontFamily: context.fontBold,
                          color: Colors.white,
                        ),
                      ),
              ),
            );
          }),
        ],
      ),
    ),
    ),
    ),
  );
}

void _showCustomerPicker(BuildContext context, SitesController ctrl) {
  ctrl.partySearchQuery.value = '';
  ctrl.fetchParties(isRefresh: true);

  Get.bottomSheet(
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: (MediaQuery.of(context).size.height -
                  MediaQuery.of(context).viewInsets.bottom) *
              0.80,
        ),
        padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 16.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: SafeArea(
          top: false,
          bottom: MediaQuery.of(context).viewInsets.bottom == 0,
          child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppText(
                'Select Customer',
                size: 18,
                weight: FontWeight.w700,
                family: context.fontBold,
                color: AppColors.textH1,
              ),
              IconButton(
                onPressed: () => Get.back(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          10.hBox,

          // Search Field (Server API search parameter 'search=...')
          AppTextField(
            hint: 'Search customer name, company, phone...',
            prefixIcon: Icon(
              Icons.search_rounded,
              color: AppColors.textCaption,
              size: 20.w,
            ),
            onChanged: (val) => ctrl.partySearchQuery.value = val,
            borderClr: _inputBorderClr,
            borderRadius: 12.r,
            contentPadding: EdgeInsets.symmetric(
              horizontal: 14.w,
              vertical: 10.h,
            ),
          ),
          12.hBox,

          // Customer List
          Expanded(
            child: Obx(() {
              if (ctrl.isLoadingParties.value) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primary,
                    strokeWidth: 2.5,
                  ),
                );
              }

              final displayParties = ctrl.filteredParties;
              if (displayParties.isEmpty) {
                return Center(
                  child: Text(
                    'No customers found',
                    style: TextStyle(
                      fontSize: 14.sp,
                      color: AppColors.textMuted,
                    ),
                  ),
                );
              }

              final totalCount =
                  displayParties.length +
                  (ctrl.isLoadingMoreParties.value ? 1 : 0);

              return ListView.separated(
                controller: ctrl.partyScrollController,
                itemCount: totalCount,
                separatorBuilder: (_, __) =>
                    const Divider(height: 1, color: Color(0xFFF1F5F9)),
                itemBuilder: (context, index) {
                  if (index == displayParties.length) {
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

                  final p = displayParties[index];
                  final isSelected = ctrl.selectedParty.value?.id == p.id;

                  return ListTile(
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 4.h,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: isSelected
                          ? AppColors.primary
                          : const Color(0xFFEFF6FF),
                      child: Text(
                        p.displayName.isNotEmpty
                            ? p.displayName[0].toUpperCase()
                            : 'C',
                        style: TextStyle(
                          color: isSelected ? Colors.white : AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(
                      p.displayName,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: context.fontBold,
                        color: AppColors.textH1,
                      ),
                    ),
                    subtitle: Text(
                      p.subtitleText,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: AppColors.textMuted,
                      ),
                    ),
                    trailing: isSelected
                        ? Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.primary,
                            size: 20.w,
                          )
                        : null,
                    onTap: () {
                      ctrl.selectParty(p);
                      Get.back();
                    },
                  );
                },
              );
            }),
          ),
        ],
      ),
    ),
    ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
//  Edit Site Basic Info Bottom Sheet
// ─────────────────────────────────────────────────────────────────────────────
void _showEditSiteBottomSheet(BuildContext context, SitesController ctrl) {
  Get.bottomSheet(
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: (MediaQuery.of(context).size.height -
                  MediaQuery.of(context).viewInsets.bottom) *
              0.88,
        ),
        padding: EdgeInsets.fromLTRB(
          20.w,
          20.h,
          20.w,
          20.h,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: SafeArea(
          top: false,
          bottom: MediaQuery.of(context).viewInsets.bottom == 0,
          child: SingleChildScrollView(
        child: Form(
          key: ctrl.editFormKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(8.w),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Icon(
                          Icons.edit_note_rounded,
                          color: AppColors.primary,
                          size: 20.w,
                        ),
                      ),
                      10.wBox,
                      AppText(
                        'Update Basic Info',
                        size: 18,
                        weight: FontWeight.w700,
                        family: context.fontBold,
                        color: AppColors.textH1,
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: () => Get.back(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              8.hBox,
              AppText(
                'Reschedule site date, event days, and program timings.',
                size: 12,
                color: AppColors.textMuted,
                family: context.fontRegular,
              ),
              16.hBox,

              // Site Name
              AppText(
                'Site Name',
                size: 13,
                weight: FontWeight.w600,
                family: context.fontSemiBold,
                color: AppColors.textH2,
              ),
              4.hBox,
              AppTextField(
                controller: ctrl.editSiteNameCtrl,
                hint: 'e.g. Varkala House',
                borderClr: inputFieldBorderClr,
                borderRadius: 10.r,
              ),
              14.hBox,

              // Primary Date Picker
              AppText(
                'Primary Event Date',
                size: 13,
                weight: FontWeight.w600,
                family: context.fontSemiBold,
                color: AppColors.textH2,
              ),
              4.hBox,
              Obx(() {
                final dateVal = ctrl.editDate.value;
                final dateText = dateVal != null
                    ? '${dateVal.year}-${dateVal.month.toString().padLeft(2, '0')}-${dateVal.day.toString().padLeft(2, '0')}'
                    : 'Select Main Date';

                return GestureDetector(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: ctrl.editDate.value ?? DateTime.now(),
                      firstDate: DateTime(2024),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) {
                      ctrl.editDate.value = picked;
                    }
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 14.h,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: inputFieldBorderClr),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          dateText,
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontFamily: context.fontRegular,
                            color: dateVal != null
                                ? AppColors.textH1
                                : AppColors.textCaption,
                          ),
                        ),
                        Icon(
                          Icons.calendar_month_rounded,
                          color: AppColors.primary,
                          size: 18.w,
                        ),
                      ],
                    ),
                  ),
                );
              }),
              14.hBox,

              // Program Start & End Times
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          'Start Time',
                          size: 13,
                          weight: FontWeight.w600,
                          family: context.fontSemiBold,
                          color: AppColors.textH2,
                        ),
                        4.hBox,
                        Obx(() {
                          final tod = ctrl.editStartTime.value;
                          final timeText = tod != null
                              ? tod.format(context)
                              : 'Start Time';
                          return GestureDetector(
                            onTap: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime:
                                    ctrl.editStartTime.value ??
                                    const TimeOfDay(hour: 18, minute: 0),
                              );
                              if (picked != null) {
                                ctrl.editStartTime.value = picked;
                              }
                            },
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 12.w,
                                vertical: 14.h,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(color: inputFieldBorderClr),
                                borderRadius: BorderRadius.circular(10.r),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    timeText,
                                    style: TextStyle(
                                      fontSize: 13.sp,
                                      color: tod != null
                                          ? AppColors.textH1
                                          : AppColors.textCaption,
                                    ),
                                  ),
                                  Icon(
                                    Icons.access_time_rounded,
                                    size: 16.w,
                                    color: AppColors.primary,
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  12.wBox,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          'End Time',
                          size: 13,
                          weight: FontWeight.w600,
                          family: context.fontSemiBold,
                          color: AppColors.textH2,
                        ),
                        4.hBox,
                        Obx(() {
                          final tod = ctrl.editEndTime.value;
                          final timeText = tod != null
                              ? tod.format(context)
                              : 'End Time';
                          return GestureDetector(
                            onTap: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime:
                                    ctrl.editEndTime.value ??
                                    const TimeOfDay(hour: 23, minute: 30),
                              );
                              if (picked != null) {
                                ctrl.editEndTime.value = picked;
                              }
                            },
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 12.w,
                                vertical: 14.h,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(color: inputFieldBorderClr),
                                borderRadius: BorderRadius.circular(10.r),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    timeText,
                                    style: TextStyle(
                                      fontSize: 13.sp,
                                      color: tod != null
                                          ? AppColors.textH1
                                          : AppColors.textCaption,
                                    ),
                                  ),
                                  Icon(
                                    Icons.access_time_filled_rounded,
                                    size: 16.w,
                                    color: AppColors.primary,
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ],
              ),
              14.hBox,

              // Contact Mobile (Phone Keyboard)
              AppText(
                'Contact Mobile',
                size: 13,
                weight: FontWeight.w600,
                family: context.fontSemiBold,
                color: AppColors.textH2,
              ),
              4.hBox,
              AppTextField(
                controller: ctrl.editMobileCtrl,
                hint: 'e.g. 9876543210',
                keyboardType: TextInputType.phone,
                borderClr: inputFieldBorderClr,
                borderRadius: 10.r,
                suffixIcon: IconButton(
                  onPressed: () => ctrl.pickContactPhone(ctrl.editMobileCtrl),
                  icon: Icon(
                    Icons.contact_phone_rounded,
                    color: AppColors.primary,
                    size: 20.w,
                  ),
                  tooltip: 'Pick from device contacts',
                ),
              ),
              14.hBox,

              // Setup Notes / Remarks
              AppText(
                'Setup Notes / Remarks',
                size: 13,
                weight: FontWeight.w600,
                family: context.fontSemiBold,
                color: AppColors.textH2,
              ),
              4.hBox,
              AppTextField(
                controller: ctrl.editNotesCtrl,
                hint: 'e.g. Urgent setup notes',
                maxLines: 2,
                borderClr: inputFieldBorderClr,
                borderRadius: 10.r,
              ),
              20.hBox,

              // Submit Button
              Obx(() {
                return SizedBox(
                  width: double.infinity,
                  height: 48.h,
                  child: ElevatedButton(
                    onPressed: ctrl.isSubmitting.value
                        ? null
                        : () => ctrl.updateSiteBasicInfo(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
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
                            'Save Changes',
                            style: TextStyle(
                              fontSize: 15.sp,
                              fontFamily: context.fontBold,
                              color: Colors.white,
                            ),
                          ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    ),
    ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
//  Empty & Loading States
// ─────────────────────────────────────────────────────────────────────────────
class _EmptySitesView extends StatelessWidget {
  const _EmptySitesView({required this.ctrl});
  final SitesController ctrl;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(32.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(20.w),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.location_off_rounded,
                size: 48.w,
                color: AppColors.primary,
              ),
            ),
            16.hBox,
            AppText(
              'No Sites Found',
              size: 18,
              weight: FontWeight.w700,
              family: context.fontBold,
              color: AppColors.textH1,
            ),
            8.hBox,
            AppText(
              'No active or scheduled sites match your filters. Create a new quick site to get started.',
              size: 13,
              align: TextAlign.center,
              color: AppColors.textMuted,
              family: context.fontRegular,
            ),
            20.hBox,
            ElevatedButton.icon(
              onPressed: () => _showCreateSiteBottomSheet(context, ctrl),
              icon: const Icon(Icons.add_rounded, color: Colors.white),
              label: const Text(
                'Create New Site',
                style: TextStyle(color: Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SitesShimmerList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: EdgeInsets.all(16.w),
      itemCount: 4,
      itemBuilder: (_, __) => Padding(
        padding: EdgeInsets.only(bottom: 14.h),
        child: Shimmer.fromColors(
          baseColor: Colors.grey[200]!,
          highlightColor: Colors.grey[100]!,
          child: Container(
            height: 140.h,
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
