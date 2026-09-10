import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import '../../../../core/extensions/localization_extension.dart';
import '../../../../core/extensions/margin_ext.dart';
import '../../../../core/theme/colors.dart';
import '../../../../shared/widgets/app_text.dart';
import '../../../data/models/work_entry_model.dart';
import '../../controller/work_entries_controller.dart';

class WorkEntriesPage extends StatelessWidget {
  const WorkEntriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.put(WorkEntriesController());

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.textH1,
          ),
          onPressed: () => Get.back(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppText(
              ctrl.siteName,
              size: 16,
              weight: FontWeight.w700,
              family: context.fontBold,
              color: AppColors.textH1,
            ),
            2.hBox,
            AppText(
              'Work Entries & Labor Hours',
              size: 11,
              color: AppColors.textMuted,
              family: context.fontRegular,
            ),
          ],
        ),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: 12.w),
            child: IconButton(
              icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
              tooltip: 'Refresh entries',
              onPressed: () => ctrl.fetchWorkEntries(isRefresh: true),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ctrl.fetchWorkEntries(isRefresh: true),
        color: AppColors.primary,
        child: Column(
          children: [
            // ── Summary Cards Header ───────────────────────────────────────
            _SummaryStatsHeader(ctrl: ctrl),

            // ── Filter Chips and Search Bar ───────────────────────────────
            _FilterAndSearchBar(ctrl: ctrl),

            // ── Work Entries List ──────────────────────────────────────────
            Expanded(
              child: Obx(() {
                if (ctrl.isLoading.value) {
                  return _WorkEntriesShimmer();
                }

                final entries = ctrl.filteredEntries;

                if (entries.isEmpty) {
                  return _EmptyWorkEntriesView(ctrl: ctrl);
                }

                final itemCount =
                    entries.length + (ctrl.isLoadingMore.value ? 1 : 0);

                return ListView.separated(
                  controller: ctrl.scrollController,
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 100.h),
                  itemCount: itemCount,
                  separatorBuilder: (_, __) => 12.hBox,
                  itemBuilder: (context, index) {
                    if (index == entries.length) {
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
                    return _WorkEntryCard(entry: entries[index], ctrl: ctrl);
                  },
                );
              }),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showSubmitOrEditWorkEntrySheet(context, ctrl: ctrl),
        backgroundColor: AppColors.primary,
        elevation: 4,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: AppText(
          'Log Work Entry',
          size: 14,
          weight: FontWeight.w700,
          color: Colors.white,
          family: context.fontSemiBold,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Summary Stats Header Widget
// ─────────────────────────────────────────────────────────────────────────────
class _SummaryStatsHeader extends StatelessWidget {
  const _SummaryStatsHeader({required this.ctrl});
  final WorkEntriesController ctrl;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      return Container(
        margin: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 8.h),
        padding: EdgeInsets.all(14.w),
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
          border: Border.all(color: AppColors.divider.withValues(alpha: 0.8)),
        ),
        child: Row(
          children: [
            // Total Hours
            Expanded(
              child: _StatColumn(
                icon: Icons.access_time_filled_rounded,
                iconColor: const Color(0xFF2563EB),
                label: 'Total Hours',
                value: ctrl.formattedTotalDuration,
              ),
            ),
            Container(width: 1, height: 40.h, color: AppColors.divider),
            // Total Estimated Amount
            Expanded(
              child: _StatColumn(
                icon: Icons.account_balance_wallet_rounded,
                iconColor: const Color(0xFF10B981),
                label: 'Est. Amount',
                value: ctrl.formattedTotalAmount,
              ),
            ),
            Container(width: 1, height: 40.h, color: AppColors.divider),
            // Pending Entries
            Expanded(
              child: _StatColumn(
                icon: Icons.pending_actions_rounded,
                iconColor: const Color(0xFFF59E0B),
                label: 'Pending',
                value: '${ctrl.pendingCount}',
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14.w, color: iconColor),
            4.wBox,
            AppText(
              label,
              size: 10,
              color: AppColors.textMuted,
              family: context.fontRegular,
            ),
          ],
        ),
        4.hBox,
        AppText(
          value,
          size: 14,
          weight: FontWeight.w700,
          family: context.fontBold,
          color: AppColors.textH1,
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Filter and Search Bar Widget
// ─────────────────────────────────────────────────────────────────────────────
class _FilterAndSearchBar extends StatelessWidget {
  const _FilterAndSearchBar({required this.ctrl});
  final WorkEntriesController ctrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 12.h),
      child: Column(
        children: [
          // Filter Chips Row
          Obx(
            () => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  _FilterChip(
                    label: 'All (${ctrl.workEntries.length})',
                    isSelected: ctrl.selectedFilter.value == 'all',
                    onTap: () => ctrl.selectedFilter.value = 'all',
                  ),
                  8.wBox,
                  _FilterChip(
                    label: 'Pending (${ctrl.pendingCount})',
                    isSelected: ctrl.selectedFilter.value == 'pending',
                    badgeColor: const Color(0xFFFEF3C7),
                    textColor: const Color(0xFFD97706),
                    onTap: () => ctrl.selectedFilter.value = 'pending',
                  ),
                  8.wBox,
                  _FilterChip(
                    label: 'Approved (${ctrl.approvedCount})',
                    isSelected: ctrl.selectedFilter.value == 'approved',
                    badgeColor: const Color(0xFFD1FAE5),
                    textColor: const Color(0xFF059669),
                    onTap: () => ctrl.selectedFilter.value = 'approved',
                  ),
                  8.wBox,
                  _FilterChip(
                    label: 'Removed (${ctrl.removedCount})',
                    isSelected: ctrl.selectedFilter.value == 'removed',
                    badgeColor: const Color(0xFFFEE2E2),
                    textColor: const Color(0xFFDC2626),
                    onTap: () => ctrl.selectedFilter.value = 'removed',
                  ),
                ],
              ),
            ),
          ),
          10.hBox,

          // Search Field and Include Removed Toggle Row
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 40.h,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(10.r),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Obx(
                    () => TextField(
                      controller: ctrl.searchCtrl,
                      onTapOutside: (_) =>
                          FocusManager.instance.primaryFocus?.unfocus(),
                      onChanged: (val) => ctrl.searchQuery.value = val,
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontFamily: context.fontRegular,
                        color: AppColors.textH1,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search by date, ID, status...',
                        hintStyle: TextStyle(
                          fontSize: 12.sp,
                          color: AppColors.textCaption,
                          fontFamily: context.fontRegular,
                        ),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          size: 18.w,
                          color: AppColors.textMuted,
                        ),
                        suffixIcon: ctrl.searchQuery.value.isNotEmpty
                            ? IconButton(
                                icon: Icon(
                                  Icons.clear_rounded,
                                  size: 16.w,
                                  color: AppColors.textMuted,
                                ),
                                onPressed: () => ctrl.clearSearch(),
                              )
                            : null,
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 10.h),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                ),
              ),

              10.wBox,
              Obx(
                () => InkWell(
                  onTap: () {
                    ctrl.includeRemoved.value = !ctrl.includeRemoved.value;
                    ctrl.fetchWorkEntries(isRefresh: true);
                  },
                  borderRadius: BorderRadius.circular(10.r),
                  child: Container(
                    height: 40.h,
                    padding: EdgeInsets.symmetric(horizontal: 10.w),
                    decoration: BoxDecoration(
                      color: ctrl.includeRemoved.value
                          ? AppColors.primary.withValues(alpha: 0.1)
                          : AppColors.surface,
                      borderRadius: BorderRadius.circular(10.r),
                      border: Border.all(
                        color: ctrl.includeRemoved.value
                            ? AppColors.primary
                            : AppColors.divider,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          ctrl.includeRemoved.value
                              ? Icons.visibility_rounded
                              : Icons.visibility_off_outlined,
                          size: 16.w,
                          color: ctrl.includeRemoved.value
                              ? AppColors.primary
                              : AppColors.textMuted,
                        ),
                        6.wBox,
                        AppText(
                          'Show Removed',
                          size: 11,
                          weight: ctrl.includeRemoved.value
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: ctrl.includeRemoved.value
                              ? AppColors.primary
                              : AppColors.textMuted,
                          family: context.fontSemiBold,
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
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.badgeColor,
    this.textColor,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Color? badgeColor;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final activeBg = badgeColor ?? AppColors.primary;
    final activeText = textColor ?? Colors.white;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: isSelected ? activeBg : AppColors.surface,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: isSelected ? activeBg : AppColors.divider),
        ),
        child: AppText(
          label,
          size: 12,
          weight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color: isSelected ? activeText : AppColors.textH2,
          family: context.fontSemiBold,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Work Entry Card Widget
// ─────────────────────────────────────────────────────────────────────────────
class _WorkEntryCard extends StatelessWidget {
  const _WorkEntryCard({required this.entry, required this.ctrl});
  final WorkEntryModel entry;
  final WorkEntriesController ctrl;

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor(entry);
    final statusBg = _getStatusBg(entry);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
        border: Border.all(
          color: entry.isRemoved
              ? Colors.red.withValues(alpha: 0.3)
              : AppColors.divider,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Card Header: Kind, Date & Status ─────────────────────────────
          Padding(
            padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 8.h),
            child: Row(
              children: [
                // Kind Badge
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: entry.isTimed
                        ? const Color(0xFFEFF6FF)
                        : const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        entry.isTimed
                            ? Icons.timer_outlined
                            : Icons.history_edu_rounded,
                        size: 12.w,
                        color: entry.isTimed
                            ? const Color(0xFF2563EB)
                            : const Color(0xFF4B5563),
                      ),
                      4.wBox,
                      Text(
                        entry.kind.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10.sp,
                          fontFamily: context.fontBold,
                          color: entry.isTimed
                              ? const Color(0xFF2563EB)
                              : const Color(0xFF4B5563),
                        ),
                      ),
                    ],
                  ),
                ),
                8.wBox,
                AppText(
                  entry.formattedDate,
                  size: 13,
                  weight: FontWeight.w700,
                  family: context.fontBold,
                  color: AppColors.textH1,
                ),
                const Spacer(),
                // Status Badge
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 4.h,
                  ),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Text(
                    entry.condition.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontFamily: context.fontBold,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1, color: AppColors.divider),

          // ── Time Interval Body ───────────────────────────────────────────
          Padding(
            padding: EdgeInsets.all(14.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (entry.isTimed &&
                    entry.startTime != null &&
                    entry.endTime != null) ...[
                  Row(
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: 16.w,
                        color: AppColors.primary,
                      ),
                      8.wBox,
                      Expanded(
                        child: Text(
                          entry.timeRange,
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontFamily: context.fontBold,
                            color: AppColors.textH1,
                          ),
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 3.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: AppText(
                          entry.displayDuration,
                          size: 12,
                          weight: FontWeight.w700,
                          color: AppColors.primary,
                          family: context.fontBold,
                        ),
                      ),
                    ],
                  ),
                  10.hBox,
                ] else ...[
                  Row(
                    children: [
                      Icon(
                        Icons.timelapse_rounded,
                        size: 16.w,
                        color: AppColors.textMuted,
                      ),
                      8.wBox,
                      AppText(
                        'Duration: ${entry.displayDuration}',
                        size: 13,
                        weight: FontWeight.w600,
                        color: AppColors.textH1,
                        family: context.fontSemiBold,
                      ),
                    ],
                  ),
                  10.hBox,
                ],

                // Cost & Rate info
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (entry.ratePaise != null && entry.ratePaise! > 0)
                      Row(
                        children: [
                          Icon(
                            Icons.speed_rounded,
                            size: 14.w,
                            color: AppColors.textCaption,
                          ),
                          4.wBox,
                          AppText(
                            'Rate: ${entry.displayRate}',
                            size: 12,
                            color: AppColors.textMuted,
                            family: context.fontRegular,
                          ),
                        ],
                      ),
                    const Spacer(),
                    Row(
                      children: [
                        AppText(
                          'Estimated: ',
                          size: 11,
                          color: AppColors.textMuted,
                          family: context.fontRegular,
                        ),
                        AppText(
                          entry.displayTotalAmount,
                          size: 14,
                          weight: FontWeight.w700,
                          family: context.fontBold,
                          color: const Color(0xFF059669),
                        ),
                      ],
                    ),
                  ],
                ),

                // Removal Reason Warning Box
                if (entry.isRemoved) ...[
                  12.hBox,
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(10.w),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(8.r),
                      border: Border.all(
                        color: Colors.red.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          size: 16.w,
                          color: Colors.red,
                        ),
                        8.wBox,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppText(
                                'Removal Reason:',
                                size: 11,
                                weight: FontWeight.w700,
                                color: Colors.red,
                                family: context.fontBold,
                              ),
                              2.hBox,
                              AppText(
                                entry.removalReason ?? 'No reason specified',
                                size: 12,
                                color: AppColors.textH2,
                                family: context.fontRegular,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // ── Footer Actions ───────────────────────────────────────────────
          const Divider(height: 1, color: AppColors.divider),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
            child: Row(
              children: [
                // History / Audit Button
                TextButton.icon(
                  onPressed: () => _showWorkEntryHistorySheet(
                    context,
                    ctrl: ctrl,
                    workEntryId: entry.id,
                  ),
                  icon: Icon(
                    Icons.history_rounded,
                    size: 16.w,
                    color: AppColors.textMuted,
                  ),
                  label: AppText(
                    'History',
                    size: 12,
                    color: AppColors.textMuted,
                    family: context.fontSemiBold,
                  ),
                ),
                const Spacer(),

                if (entry.isPending) ...[
                  // Edit / Revise Button
                  OutlinedButton.icon(
                    onPressed: () => _showSubmitOrEditWorkEntrySheet(
                      context,
                      ctrl: ctrl,
                      editingEntry: entry,
                    ),
                    icon: Icon(
                      Icons.edit_calendar_rounded,
                      size: 14.w,
                      color: AppColors.primary,
                    ),
                    label: AppText(
                      'Revise',
                      size: 12,
                      color: AppColors.primary,
                      family: context.fontSemiBold,
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.primaryMid),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 6.h,
                      ),
                    ),
                  ),
                  8.wBox,

                  // Remove Button
                  OutlinedButton.icon(
                    onPressed: () => _showRemoveWorkEntryDialog(
                      context,
                      ctrl: ctrl,
                      entry: entry,
                    ),
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 14.w,
                      color: Colors.red,
                    ),
                    label: AppText(
                      'Remove',
                      size: 12,
                      color: Colors.red,
                      family: context.fontSemiBold,
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: Colors.red.withValues(alpha: 0.4),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 6.h,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(WorkEntryModel entry) {
    if (entry.isRemoved) return const Color(0xFFDC2626);
    switch (entry.condition.toLowerCase()) {
      case 'approved':
        return const Color(0xFF059669);
      case 'pending':
        return const Color(0xFFD97706);
      default:
        return const Color(0xFF4B5563);
    }
  }

  Color _getStatusBg(WorkEntryModel entry) {
    if (entry.isRemoved) return const Color(0xFFFEE2E2);
    switch (entry.condition.toLowerCase()) {
      case 'approved':
        return const Color(0xFFD1FAE5);
      case 'pending':
        return const Color(0xFFFEF3C7);
      default:
        return const Color(0xFFF3F4F6);
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Submit or Edit Work Entry Bottom Sheet
// ─────────────────────────────────────────────────────────────────────────────
void _showSubmitOrEditWorkEntrySheet(
  BuildContext context, {
  required WorkEntriesController ctrl,
  WorkEntryModel? editingEntry,
}) {
  final isEditing = editingEntry != null;

  final now = DateTime.now();
  final initialEnd = editingEntry?.endTime?.toLocal() ?? now;
  final initialStart =
      editingEntry?.startTime?.toLocal() ??
      now.subtract(const Duration(hours: 1));

  final selectedDate = Rx<DateTime>(initialStart);
  final startTimeOfDay = Rx<TimeOfDay>(TimeOfDay.fromDateTime(initialStart));
  final endTimeOfDay = Rx<TimeOfDay>(TimeOfDay.fromDateTime(initialEnd));

  Get.bottomSheet(
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: (MediaQuery.of(context).size.height -
                  MediaQuery.of(context).viewInsets.bottom) *
              0.90,
        ),
        padding: EdgeInsets.fromLTRB(
          20.w,
          20.h,
          20.w,
          24.h,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: SafeArea(
          top: false,
          bottom: MediaQuery.of(context).viewInsets.bottom == 0,
        child: SingleChildScrollView(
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
                          isEditing
                              ? Icons.edit_calendar_rounded
                              : Icons.add_alarm_rounded,
                          color: AppColors.primary,
                          size: 20.w,
                        ),
                      ),
                      10.wBox,
                      AppText(
                        isEditing ? 'Revise Work Entry' : 'Log Work Entry',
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
              6.hBox,
              AppText(
                isEditing
                    ? 'Submit a revision for pending work entry.'
                    : 'Record completed work interval and duration.',
                size: 12,
                color: AppColors.textMuted,
                family: context.fontRegular,
              ),
              20.hBox,

              // 1. Date Selector Tile
              AppText(
                'WORK DATE',
                size: 11,
                weight: FontWeight.w700,
                color: AppColors.textCaption,
                family: context.fontSemiBold,
                letterSpacing: 0.8,
              ),
              8.hBox,
              Obx(
                () => InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: selectedDate.value,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) {
                      selectedDate.value = picked;
                    }
                  },
                  borderRadius: BorderRadius.circular(12.r),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 12.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_month_rounded,
                          size: 18.w,
                          color: AppColors.primary,
                        ),
                        10.wBox,
                        AppText(
                          DateFormat(
                            'EEEE, dd MMMM yyyy',
                          ).format(selectedDate.value),
                          size: 14,
                          weight: FontWeight.w600,
                          color: AppColors.textH1,
                          family: context.fontSemiBold,
                        ),
                        const Spacer(),
                        Icon(
                          Icons.arrow_drop_down_rounded,
                          size: 24.w,
                          color: AppColors.textCaption,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              20.hBox,

              // 2. Start Time & End Time Row
              Row(
                children: [
                  // Start Time
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          'START TIME',
                          size: 11,
                          weight: FontWeight.w700,
                          color: AppColors.textCaption,
                          family: context.fontSemiBold,
                          letterSpacing: 0.8,
                        ),
                        8.hBox,
                        Obx(
                          () => InkWell(
                            onTap: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: startTimeOfDay.value,
                              );
                              if (picked != null) {
                                startTimeOfDay.value = picked;
                              }
                            },
                            borderRadius: BorderRadius.circular(12.r),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 12.w,
                                vertical: 12.h,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(12.r),
                                border: Border.all(color: AppColors.divider),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.access_time_rounded,
                                    size: 18.w,
                                    color: AppColors.primary,
                                  ),
                                  8.wBox,
                                  AppText(
                                    startTimeOfDay.value.format(context),
                                    size: 13,
                                    weight: FontWeight.w700,
                                    color: AppColors.textH1,
                                    family: context.fontBold,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  12.wBox,
                  // End Time
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          'END TIME',
                          size: 11,
                          weight: FontWeight.w700,
                          color: AppColors.textCaption,
                          family: context.fontSemiBold,
                          letterSpacing: 0.8,
                        ),
                        8.hBox,
                        Obx(
                          () => InkWell(
                            onTap: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: endTimeOfDay.value,
                              );
                              if (picked != null) {
                                endTimeOfDay.value = picked;
                              }
                            },
                            borderRadius: BorderRadius.circular(12.r),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 12.w,
                                vertical: 12.h,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(12.r),
                                border: Border.all(color: AppColors.divider),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.update_rounded,
                                    size: 18.w,
                                    color: const Color(0xFF10B981),
                                  ),
                                  8.wBox,
                                  AppText(
                                    endTimeOfDay.value.format(context),
                                    size: 13,
                                    weight: FontWeight.w700,
                                    color: AppColors.textH1,
                                    family: context.fontBold,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              20.hBox,

              // 3. Calculated Duration Preview
              Obx(() {
                final d = selectedDate.value;
                final st = startTimeOfDay.value;
                final et = endTimeOfDay.value;

                final startDT = DateTime(
                  d.year,
                  d.month,
                  d.day,
                  st.hour,
                  st.minute,
                );
                final endDT = DateTime(
                  d.year,
                  d.month,
                  d.day,
                  et.hour,
                  et.minute,
                );

                final isNotLater = !endDT.isAfter(startDT);
                final isFutureEnd = endDT.isAfter(DateTime.now());
                final isInvalid = isNotLater || isFutureEnd;

                final diffMinutes = isInvalid
                    ? 0
                    : endDT.difference(startDT).inMinutes;
                final hours = diffMinutes ~/ 60;
                final mins = diffMinutes % 60;

                String errorMessage = '';
                if (isNotLater) {
                  errorMessage = 'End time must be later than start time.';
                } else if (isFutureEnd) {
                  errorMessage =
                      'Work must end before you record it (cannot be in future)';
                }

                return Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(14.w),
                  decoration: BoxDecoration(
                    color: isInvalid
                        ? Colors.red.withValues(alpha: 0.08)
                        : AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: isInvalid
                          ? Colors.red.withValues(alpha: 0.3)
                          : AppColors.primary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isInvalid
                            ? Icons.warning_amber_rounded
                            : Icons.timer_outlined,
                        color: isInvalid ? Colors.red : AppColors.primary,
                        size: 20.w,
                      ),
                      10.wBox,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              isInvalid
                                  ? 'Invalid Time Interval'
                                  : 'Calculated Duration',
                              size: 11,
                              weight: FontWeight.w700,
                              color: isInvalid ? Colors.red : AppColors.primary,
                              family: context.fontBold,
                            ),
                            2.hBox,
                            AppText(
                              isInvalid
                                  ? errorMessage
                                  : '${hours}h ${mins}m ($diffMinutes minutes total)',
                              size: 13,
                              weight: FontWeight.w600,
                              color: isInvalid ? Colors.red : AppColors.textH1,
                              family: context.fontSemiBold,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
              24.hBox,

              // 4. Submit / Revise Action Button
              Obx(() {
                final d = selectedDate.value;
                final st = startTimeOfDay.value;
                final et = endTimeOfDay.value;

                final startDT = DateTime(
                  d.year,
                  d.month,
                  d.day,
                  st.hour,
                  st.minute,
                );
                final endDT = DateTime(
                  d.year,
                  d.month,
                  d.day,
                  et.hour,
                  et.minute,
                );
                final isInvalid =
                    !endDT.isAfter(startDT) || endDT.isAfter(DateTime.now());

                return SizedBox(
                  width: double.infinity,
                  height: 50.h,
                  child: ElevatedButton(
                    onPressed: (ctrl.isSubmitting.value || isInvalid)
                        ? null
                        : () async {
                            if (isEditing) {
                              final success = await ctrl.reviseWorkEntry(
                                workEntryId: editingEntry.id,
                                expectedVersion: editingEntry.version ?? 1,
                                startTime: startDT,
                                endTime: endDT,
                              );
                              if (success) Get.back();
                            } else {
                              final success = await ctrl.submitWorkEntry(
                                startTime: startDT,
                                endTime: endDT,
                              );
                              if (success) Get.back();
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                    ),
                    child: ctrl.isSubmitting.value
                        ? SizedBox(
                            width: 20.w,
                            height: 20.w,
                            child: const CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : AppText(
                            isEditing
                                ? 'Submit Revision'
                                : 'Confirm & Save Entry',
                            size: 15,
                            weight: FontWeight.w700,
                            color: Colors.white,
                            family: context.fontSemiBold,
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
  );
}

// ─────────────────────────────────────────────────────────────────────────────
//  Remove Work Entry Dialog
// ─────────────────────────────────────────────────────────────────────────────
void _showRemoveWorkEntryDialog(
  BuildContext context, {
  required WorkEntriesController ctrl,
  required WorkEntryModel entry,
}) {
  ctrl.removalReasonCtrl.clear();

  Get.dialog(
    Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
      backgroundColor: Colors.white,
      child: Padding(
        padding: EdgeInsets.all(20.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8.w),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.red,
                    size: 24.w,
                  ),
                ),
                12.wBox,
                Expanded(
                  child: AppText(
                    'Remove Work Entry',
                    size: 18,
                    weight: FontWeight.w700,
                    family: context.fontBold,
                    color: AppColors.textH1,
                  ),
                ),
              ],
            ),
            12.hBox,
            AppText(
              'Are you sure you want to remove this pending work entry? Please state the reason below:',
              size: 13,
              color: AppColors.textMuted,
              family: context.fontRegular,
            ),
            16.hBox,

            // TextField Reason
            TextField(
              controller: ctrl.removalReasonCtrl,
              maxLines: 3,
              onTapOutside: (_) =>
                  FocusManager.instance.primaryFocus?.unfocus(),
              style: TextStyle(
                fontSize: 13.sp,
                color: AppColors.textH1,
                fontFamily: context.fontRegular,
              ),
              decoration: InputDecoration(
                hintText: 'Enter reason for removal...',
                hintStyle: TextStyle(
                  fontSize: 12.sp,
                  color: AppColors.textCaption,
                  fontFamily: context.fontRegular,
                ),
                fillColor: AppColors.surface,
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: const BorderSide(color: AppColors.divider),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: const BorderSide(color: Colors.red),
                ),
              ),
            ),
            20.hBox,

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Get.back(),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.divider),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                    ),
                    child: AppText(
                      'Cancel',
                      size: 14,
                      weight: FontWeight.w600,
                      color: AppColors.textH1,
                      family: context.fontSemiBold,
                    ),
                  ),
                ),
                12.wBox,
                Expanded(
                  child: Obx(
                    () => ElevatedButton(
                      onPressed: ctrl.isSubmitting.value
                          ? null
                          : () async {
                              final success = await ctrl.removeWorkEntry(
                                workEntryId: entry.id,
                                expectedVersion: entry.version ?? 1,
                                reason: ctrl.removalReasonCtrl.text,
                              );
                              if (success) Get.back();
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                      ),
                      child: ctrl.isSubmitting.value
                          ? SizedBox(
                              width: 16.w,
                              height: 16.w,
                              child: const CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : AppText(
                              'Remove',
                              size: 14,
                              weight: FontWeight.w700,
                              color: Colors.white,
                              family: context.fontSemiBold,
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

// ─────────────────────────────────────────────────────────────────────────────
//  Work Entry History Sheet Widget
// ─────────────────────────────────────────────────────────────────────────────
void _showWorkEntryHistorySheet(
  BuildContext context, {
  required WorkEntriesController ctrl,
  required String workEntryId,
}) {
  Get.bottomSheet(
    isScrollControlled: true,
    Container(
      height: MediaQuery.of(context).size.height * 0.70,
      padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 16.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
                        Icons.history_toggle_off_rounded,
                        color: AppColors.primary,
                        size: 20.w,
                      ),
                    ),
                    10.wBox,
                    AppText(
                      'Work Entry History',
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
            AppText(
              'Audit log of revisions and state changes.',
              size: 12,
              color: AppColors.textMuted,
              family: context.fontRegular,
            ),
            16.hBox,

            Expanded(
              child: FutureBuilder<List<WorkEntryHistoryModel>>(
                future: ctrl.fetchWorkEntryHistory(workEntryId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    );
                  }

                  final historyList = snapshot.data ?? [];

                  if (historyList.isEmpty) {
                    return Center(
                      child: AppText(
                        'No history logs found for this entry.',
                        size: 13,
                        color: AppColors.textMuted,
                        family: context.fontRegular,
                      ),
                    );
                  }

                  return ListView.separated(
                    itemCount: historyList.length,
                    separatorBuilder: (_, __) => 12.hBox,
                    itemBuilder: (context, index) {
                      final item = historyList[index];
                      return Container(
                        padding: EdgeInsets.all(12.w),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 8.w,
                                    vertical: 3.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.1,
                                    ),
                                    borderRadius: BorderRadius.circular(6.r),
                                  ),
                                  child: AppText(
                                    item.action.toUpperCase(),
                                    size: 11,
                                    weight: FontWeight.w700,
                                    color: AppColors.primary,
                                    family: context.fontBold,
                                  ),
                                ),
                                const Spacer(),
                                AppText(
                                  item.formattedCreatedAt,
                                  size: 11,
                                  color: AppColors.textCaption,
                                  family: context.fontRegular,
                                ),
                              ],
                            ),
                            8.hBox,
                            if (item.reason != null &&
                                item.reason!.isNotEmpty) ...[
                              AppText(
                                'Reason: ${item.reason}',
                                size: 12,
                                color: AppColors.textH2,
                                family: context.fontRegular,
                              ),
                              4.hBox,
                            ],
                            if (item.performedAs != null) ...[
                              AppText(
                                'Performed by: ${item.performedAs}',
                                size: 11,
                                color: AppColors.textMuted,
                                family: context.fontRegular,
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
//  Empty Work Entries View Widget
// ─────────────────────────────────────────────────────────────────────────────
// ─────────────────────────────────────────────────────────────────────────────
//  Empty Work Entries View Widget
// ─────────────────────────────────────────────────────────────────────────────
class _EmptyWorkEntriesView extends StatelessWidget {
  const _EmptyWorkEntriesView({required this.ctrl});
  final WorkEntriesController ctrl;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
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
                        Icons.work_history_outlined,
                        size: 48.w,
                        color: AppColors.primary,
                      ),
                    ),
                    16.hBox,
                    AppText(
                      'No Work Entries Found',
                      size: 18,
                      weight: FontWeight.w700,
                      family: context.fontBold,
                      color: AppColors.textH1,
                    ),
                    8.hBox,
                    AppText(
                      ctrl.searchQuery.value.isNotEmpty
                          ? 'No entries match your search criteria. Try clearing search filters.'
                          : 'Start logging completed work intervals and labor duration for this site.',
                      size: 13,
                      color: AppColors.textMuted,
                      align: TextAlign.center,
                      family: context.fontRegular,
                    ),
                    20.hBox,
                    ElevatedButton.icon(
                      onPressed: () =>
                          _showSubmitOrEditWorkEntrySheet(context, ctrl: ctrl),
                      icon: const Icon(Icons.add_rounded, color: Colors.white),
                      label: AppText(
                        'Log First Work Entry',
                        size: 14,
                        weight: FontWeight.w700,
                        color: Colors.white,
                        family: context.fontSemiBold,
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: EdgeInsets.symmetric(
                          horizontal: 20.w,
                          vertical: 12.h,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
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
}

// ─────────────────────────────────────────────────────────────────────────────
//  Work Entries Shimmer Loader Widget
// ─────────────────────────────────────────────────────────────────────────────
class _WorkEntriesShimmer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(16.w),
      child: Shimmer.fromColors(
        baseColor: Colors.grey[200]!,
        highlightColor: Colors.grey[100]!,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          itemCount: 4,
          separatorBuilder: (_, __) => 12.hBox,
          itemBuilder: (_, __) => Container(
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
