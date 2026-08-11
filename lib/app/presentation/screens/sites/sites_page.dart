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
                    padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 24.h),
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
//  Search & Filter Bar
// ─────────────────────────────────────────────────────────────────────────────
class _SearchAndFilterBar extends StatelessWidget {
  const _SearchAndFilterBar({required this.ctrl});
  final SitesController ctrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 14.h),
      child: Column(
        children: [
          // Search Input Field
          AppTextField(
            hint: 'Search by site name, customer, phone...',
            prefixIcon: Icon(
              Icons.search_rounded,
              color: AppColors.textCaption,
              size: 20.w,
            ),
            onChanged: (val) => ctrl.searchQuery.value = val,
            contentPadding: EdgeInsets.symmetric(
              horizontal: 16.w,
              vertical: 12.h,
            ),
            bgColor: AppColors.surface,
            isOutlineBorder: true,
            borderClr: Colors.transparent,
            borderRadius: 12.r,
          ),
          12.hBox,

          // Filter Chips Row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Obx(() {
              final currentFilter = ctrl.selectedFilter.value;
              return Row(
                children: [
                  _FilterChip(
                    label: 'All Sites',
                    // count: ctrl.sites.length,
                    isSelected: currentFilter == 'all',
                    onTap: () => ctrl.selectedFilter.value = 'all',
                  ),
                  8.wBox,
                  _FilterChip(
                    label: 'Upcoming',
                    isSelected: currentFilter == 'upcoming',
                    onTap: () => ctrl.selectedFilter.value = 'upcoming',
                  ),
                  8.wBox,
                  _FilterChip(
                    label: 'Ongoing',
                    isSelected: currentFilter == 'ongoing',
                    onTap: () => ctrl.selectedFilter.value = 'ongoing',
                  ),
                  8.wBox,
                  _FilterChip(
                    label: 'Completed',
                    isSelected: currentFilter == 'completed',
                    onTap: () => ctrl.selectedFilter.value = 'completed',
                  ),
                  8.wBox,
                  _FilterChip(
                    label: 'Cancelled',
                    isSelected: currentFilter == 'cancelled',
                    onTap: () => ctrl.selectedFilter.value = 'cancelled',
                  ),
                ],
              );
            }),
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
    this.count,
  });

  final String label;
  final int? count;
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
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12.sp,
                fontFamily: isSelected
                    ? context.fontSemiBold
                    : context.fontRegular,
                color: isSelected ? Colors.white : AppColors.textH2,
              ),
            ),
            if (count != null) ...[
              6.wBox,
              Container(
                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.25)
                      : AppColors.divider,
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 10.sp,
                    fontFamily: context.fontBold,
                    color: isSelected ? Colors.white : AppColors.textH2,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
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
                      size: 16.w,
                      color: AppColors.primary,
                    ),
                    label: Text(
                      'Edit Basic Info',
                      style: TextStyle(
                        fontSize: 12.sp,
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
              ],
            ),
          ),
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
void _showCreateSiteBottomSheet(BuildContext context, SitesController ctrl) {
  ctrl.resetCreateForm();

  Get.bottomSheet(
    Container(
      padding: EdgeInsets.fromLTRB(
        20.w,
        20.h,
        20.w,
        MediaQuery.of(context).padding.bottom + 20.h,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: SingleChildScrollView(
        child: Form(
          key: ctrl.createFormKey,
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
              8.hBox,
              AppText(
                'Create an emergency site and assign crew for loading.',
                size: 12,
                color: AppColors.textMuted,
                family: context.fontRegular,
              ),
              16.hBox,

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
                borderClr: inputFieldBorderClr,
                borderRadius: 10.r,
              ),
              12.hBox,

              // Customer / Party Selector
              AppText(
                'Customer / Party',
                size: 13,
                weight: FontWeight.w600,
                family: context.fontSemiBold,
                color: AppColors.textH2,
              ),
              4.hBox,
              Obx(() {
                return GestureDetector(
                  onTap: () => _showCustomerPicker(context, ctrl),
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
                          ctrl.selectedPartyName.value ??
                              'Select Customer (Optional)',
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontFamily: context.fontRegular,
                            color: ctrl.selectedPartyName.value != null
                                ? AppColors.textH1
                                : AppColors.textCaption,
                          ),
                        ),
                        Icon(
                          Icons.arrow_drop_down_rounded,
                          color: AppColors.textH2,
                          size: 24.w,
                        ),
                      ],
                    ),
                  ),
                );
              }),
              12.hBox,

              // Mobile Number
              AppText(
                'Contact Mobile',
                size: 13,
                weight: FontWeight.w600,
                family: context.fontSemiBold,
                color: AppColors.textH2,
              ),
              4.hBox,
              AppTextField(
                controller: ctrl.createMobileCtrl,
                hint: 'e.g. 9876543210',
                keyboardType: TextInputType.phone,
                borderClr: inputFieldBorderClr,
                borderRadius: 10.r,
              ),
              12.hBox,

              // Date Picker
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
                      initialDate: ctrl.selectedDate.value ?? DateTime.now(),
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
                          Icons.calendar_today_rounded,
                          color: AppColors.primary,
                          size: 18.w,
                        ),
                      ],
                    ),
                  ),
                );
              }),
              12.hBox,

              // Notes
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
    isScrollControlled: true,
  );
}

void _showCustomerPicker(BuildContext context, SitesController ctrl) {
  final partyIdCtrl = TextEditingController(
    text: ctrl.selectedPartyId.value ?? '',
  );

  Get.bottomSheet(
    Container(
      padding: EdgeInsets.fromLTRB(
        20.w,
        20.h,
        20.w,
        MediaQuery.of(context).padding.bottom + 20.h,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppText(
            'Enter Customer / Party ID',
            size: 16,
            weight: FontWeight.w700,
            family: context.fontBold,
          ),
          12.hBox,
          AppTextField(
            controller: partyIdCtrl,
            hint: 'Party UUID (optional)',
            borderClr: inputFieldBorderClr,
            borderRadius: 10.r,
          ),
          16.hBox,
          SizedBox(
            width: double.infinity,
            height: 46.h,
            child: ElevatedButton(
              onPressed: () {
                final id = partyIdCtrl.text.trim();
                if (id.isNotEmpty) {
                  ctrl.selectedPartyId.value = id;
                  ctrl.selectedPartyName.value = id.length > 12
                      ? '${id.substring(0, 12)}...'
                      : id;
                } else {
                  ctrl.selectedPartyId.value = null;
                  ctrl.selectedPartyName.value = null;
                }
                Get.back();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
              child: Text(
                'Confirm',
                style: TextStyle(
                  color: Colors.white,
                  fontFamily: context.fontBold,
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

// ─────────────────────────────────────────────────────────────────────────────
//  Edit Site Basic Info Bottom Sheet
// ─────────────────────────────────────────────────────────────────────────────
void _showEditSiteBottomSheet(BuildContext context, SitesController ctrl) {
  Get.bottomSheet(
    Container(
      padding: EdgeInsets.fromLTRB(
        20.w,
        20.h,
        20.w,
        MediaQuery.of(context).padding.bottom + 20.h,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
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
    isScrollControlled: true,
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
