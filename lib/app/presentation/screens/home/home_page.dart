import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:rentiko/app/presentation/controller/home_controller.dart';
import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'package:rentiko/core/theme/colors.dart';
import 'package:rentiko/shared/widgets/app_text.dart';
import 'package:rentiko/app/routes/app_routes.dart';
import 'package:rentiko/core/dialog/app_snackbar.dart';

import 'package:rentiko/app/presentation/screens/search/search_product_page.dart';

import 'package:rentiko/app/presentation/screens/sites/sites_page.dart';
import 'package:rentiko/app/presentation/screens/rentals/rentals_tab_view.dart';
import 'package:rentiko/app/presentation/controller/rentals_controller.dart';
import 'package:rentiko/app/presentation/controller/sites_controller.dart';
import 'widgets/account_details_sheet.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  HomePage
// ─────────────────────────────────────────────────────────────────────────────
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.put(HomeController());

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          // ── Tab-switched body ────────────────────────────────
          Expanded(
            child: Obx(() {
              switch (ctrl.currentTabIndex.value) {
                case 1:
                  return const RentalsTabView();

                case 2:
                  return const SitesPage();
                case 0:
                default:
                  return Column(
                    children: [
                      _Header(ctrl: ctrl),
                      _SearchBar(ctrl: ctrl),
                      Expanded(
                        child: RefreshIndicator(
                          onRefresh: () => ctrl.refreshHome(),
                          color: AppColors.primary,
                          child: ListView(
                            padding: EdgeInsets.zero,
                            physics: const AlwaysScrollableScrollPhysics(
                              parent: BouncingScrollPhysics(),
                            ),
                            children: [
                              16.hBox,
                              _ScanCTA(),
                              20.hBox,
                              _OperationsSectionHeader(),
                              12.hBox,
                              _OperationsGrid(ctrl: ctrl),
                              28.hBox,
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
              }
            }),
          ),

          // ── bottom navigation ────────────────────────────────
          _BottomNav(ctrl: ctrl),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Header
// ─────────────────────────────────────────────────────────────────────────────
class _Header extends StatelessWidget {
  const _Header({required this.ctrl});
  final HomeController ctrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(
        20.w,
        MediaQuery.of(context).padding.top + 12.h,
        20.w,
        16.h,
      ),
      child: Row(
        children: [
          // logo
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: 'Rent',
                  style: TextStyle(
                    fontSize: 24.sp,
                    fontFamily: context.fontBold,
                    color: AppColors.textH1,
                    letterSpacing: -0.5,
                  ),
                ),
                TextSpan(
                  text: 'iko',
                  style: TextStyle(
                    fontSize: 24.sp,
                    fontFamily: context.fontBold,
                    color: AppColors.primary,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),

          // notification bell
          Obx(
            () => _IconBadge(
              count: ctrl.notificationCount.value,
              icon: Icons.notifications_outlined,
              onTap: () {},
            ),
          ),
          12.wBox,

          // avatar
          GestureDetector(
            onTap: () => _showProfileMenu(context, ctrl),
            child: Obx(() => _Avatar(name: ctrl.userName.value)),
          ),
        ],
      ),
    );
  }
}

void _showProfileMenu(BuildContext context, HomeController ctrl) {
  Get.bottomSheet(
    Container(
      padding: EdgeInsets.fromLTRB(
        24.w,
        32.h,
        24.w,
        MediaQuery.of(context).padding.bottom + 24.h,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32.r)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // User info
          Obx(() => _Avatar(name: ctrl.userName.value, size: 72, fontSize: 24)),
          16.hBox,
          Obx(
            () => AppText(
              ctrl.userName.value,
              size: 22,
              weight: FontWeight.w700,
              family: context.fontBold,
              color: AppColors.textH1,
            ),
          ),
          6.hBox,
          AppText(
            'Tenant Account',
            size: 14,
            color: AppColors.textMuted,
            family: context.fontRegular,
          ),
          32.hBox,

          // Action Buttons
          _ProfileMenuBtn(
            icon: Icons.person_outline_rounded,
            label: 'Account Details',
            onTap: () {
              Get.back();
              showAccountDetailsSheet(context);
            },
          ),
          24.hBox,

          // Logout Button
          SizedBox(
            width: double.infinity,
            height: 52.h,
            child: ElevatedButton.icon(
              onPressed: () => ctrl.logout(),
              icon: Icon(Icons.logout_rounded, color: Colors.white, size: 20.w),
              label: AppText(
                'Log Out',
                color: Colors.white,
                weight: FontWeight.w700,
                size: 15,
                family: context.fontBold,
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16.r),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
    isScrollControlled: true,
  );
}

class _ProfileMenuBtn extends StatelessWidget {
  const _ProfileMenuBtn({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20.w, color: AppColors.textH2),
            12.wBox,
            Expanded(
              child: AppText(
                label,
                size: 14,
                weight: FontWeight.w600,
                family: context.fontSemiBold,
                color: AppColors.textH1,
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14.w,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Avatar
// ─────────────────────────────────────────────────────────────────────────────
class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, this.size = 38, this.fontSize = 15});
  final String name;
  final double size;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final initials = name.trim().isNotEmpty
        ? name
              .trim()
              .split(' ')
              .map((e) => e.isNotEmpty ? e[0] : '')
              .take(2)
              .join()
              .toUpperCase()
        : 'U';

    return Container(
      width: size.w,
      height: size.w,
      decoration: BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            color: Colors.white,
            fontSize: fontSize.sp,
            fontFamily: context.fontBold,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  IconBadge
// ─────────────────────────────────────────────────────────────────────────────
class _IconBadge extends StatelessWidget {
  const _IconBadge({
    required this.icon,
    required this.count,
    required this.onTap,
  });
  final IconData icon;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38.w,
        height: 38.w,
        decoration: BoxDecoration(
          color: AppColors.surface,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.divider),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(icon, size: 20.w, color: AppColors.textH2),
            if (count > 0)
              Positioned(
                top: 6.h,
                right: 6.w,
                child: Container(
                  width: 8.w,
                  height: 8.w,
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Search Bar
// ─────────────────────────────────────────────────────────────────────────────
class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.ctrl});
  final HomeController ctrl;

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Container(
        color: Colors.white,
        padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 16.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // greeting
            AppText(
              '${ctrl.greeting},',
              size: 13,
              color: AppColors.textMuted,
              family: context.fontRegular,
            ),
            4.hBox,
            Row(
              children: [
                AppText(
                  ctrl.userName.value,
                  size: 18,
                  color: AppColors.textH1,
                  weight: FontWeight.w700,
                  family: context.fontBold,
                ),
                8.wBox,
                Text(ctrl.greetingEmoji, style: TextStyle(fontSize: 18.sp)),
              ],
            ),
            16.hBox,
            // search field
            GestureDetector(
              onTap: () => Get.to(() => const SearchProductPage()),
              child: Container(
                height: 46.h,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  children: [
                    16.wBox,
                    Icon(
                      Icons.search_rounded,
                      size: 20.w,
                      color: AppColors.textMuted,
                    ),
                    12.wBox,
                    AppText(
                      'Search equipment, category…',
                      size: 13,
                      color: AppColors.textCaption,
                      family: context.fontRegular,
                    ),
                    const Spacer(),
                    Container(
                      margin: EdgeInsets.all(6.r),
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 6.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Icon(
                        Icons.tune_rounded,
                        size: 16.w,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Scan CTA
// ─────────────────────────────────────────────────────────────────────────────
class _ScanCTA extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showSelectSiteBottomSheet(context),
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 20.w, vertical: 4.h),
        height: 52.h,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.primary, AppColors.primaryDark],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(14.r),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.4),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.qr_code_scanner_rounded,
              size: 20.w,
              color: Colors.white,
            ),
            12.wBox,
            AppText(
              'Scan QR or Enter ID',
              size: 15,
              color: Colors.white,
              weight: FontWeight.w700,
              family: context.fontSemiBold,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Operations Section Header
// ─────────────────────────────────────────────────────────────────────────────
class _OperationsSectionHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      child: Row(
        children: [
          Container(
            width: 4.w,
            height: 16.h,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, Color(0xFF6366F1)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(2.r),
            ),
          ),
          8.wBox,
          AppText(
            'OPERATIONS',
            size: 13,
            weight: FontWeight.w700,
            family: context.fontBold,
            color: AppColors.textH2,
            letterSpacing: 0.6,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Operations Grid — Compact 3-Column Action Tiles
// ─────────────────────────────────────────────────────────────────────────────
class _OperationsGrid extends StatelessWidget {
  const _OperationsGrid({required this.ctrl});
  final HomeController ctrl;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final crossAxisCount = constraints.maxWidth > 600 ? 4 : 4;
          return GridView.count(
            crossAxisCount: crossAxisCount,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10.w,
            mainAxisSpacing: 10.h,
            childAspectRatio: 0.98,
            children: [
              _OperationCard(
                title: 'Sites',
                icon: Icons.domain_rounded,
                color: const Color(0xFF2563EB),
                gradientColors: const [Color(0xFF2563EB), Color(0xFF3B82F6)],
                onTap: () => ctrl.onTabChanged(2),
                isActive: true,
              ),
              _OperationCard(
                title: 'Warehouse',
                icon: Icons.warehouse_rounded,
                color: const Color(0xFF6B21A8),
                gradientColors: const [Color(0xFF6B21A8), Color(0xFF9333EA)],
                onTap: () => Get.toNamed(AppRoutes.mixedWarehouseVerification),
                isActive: true,
              ),
              _OperationCard(
                title: 'Job Calendar',
                icon: Icons.calendar_month_rounded,
                color: const Color(0xFF6366F1),
                gradientColors: const [Color(0xFF6366F1), Color(0xFF818CF8)],
                onTap: () => showToast('Job Calendar is coming soon!'),
              ),
              _OperationCard(
                title: 'Salary',
                icon: Icons.payments_rounded,
                color: const Color(0xFF10B981),
                gradientColors: const [Color(0xFF10B981), Color(0xFF34D399)],
                onTap: () => Get.toNamed(AppRoutes.salary),
                isActive: true,
              ),
              _OperationCard(
                title: 'Expenses',
                icon: Icons.receipt_long_rounded,
                color: const Color(0xFFF59E0B),
                gradientColors: const [Color(0xFFF59E0B), Color(0xFFFBBF24)],
                onTap: () => Get.toNamed(AppRoutes.expenses),
                isActive: true,
              ),
              _OperationCard(
                title: 'Stock',
                icon: Icons.qr_code_scanner_rounded,
                color: const Color(0xFF0D9488),
                gradientColors: const [Color(0xFF0D9488), Color(0xFF14B8A6)],
                onTap: () => Get.toNamed(AppRoutes.stockLookup),
                isActive: true,
              ),
              _OperationCard(
                title: 'Work Log',
                icon: Icons.work_history_rounded,
                color: const Color(0xFF0284C7),
                gradientColors: const [Color(0xFF0284C7), Color(0xFF38BDF8)],
                onTap: () => _showSelectSiteForWorkLogSheet(context),
                isActive: true,
              ),
              _OperationCard(
                title: 'Complaints',
                icon: Icons.support_agent_rounded,
                color: const Color(0xFFF43F5E),
                gradientColors: const [Color(0xFFF43F5E), Color(0xFFFB7185)],
                onTap: () => showToast('Complaints module is coming soon!'),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Operation Card — Column Layout (Icon Top, Title Below)
// ─────────────────────────────────────────────────────────────────────────────
class _OperationCard extends StatefulWidget {
  const _OperationCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.gradientColors,
    required this.onTap,
    this.isActive = false,
  });

  final String title;
  final IconData icon;
  final Color color;
  final List<Color> gradientColors;
  final VoidCallback onTap;
  final bool isActive;

  @override
  State<_OperationCard> createState() => _OperationCardState();
}

class _OperationCardState extends State<_OperationCard> {
  bool _pressed = false;

  void _onTapDown(TapDownDetails _) {
    setState(() => _pressed = true);
    HapticFeedback.lightImpact();
  }

  void _onTapUp(TapUpDetails _) => setState(() => _pressed = false);
  void _onTapCancel() => setState(() => _pressed = false);

  @override
  Widget build(BuildContext context) {
    final showBadge = !widget.isActive;

    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOut,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 4.h),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(11.r),
            border: Border.all(
              color: widget.color.withValues(alpha: 0.12),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: 0.07),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Icon Box with subtle badge
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 32.w,
                    height: 32.w,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          widget.color.withValues(alpha: 0.14),
                          widget.color.withValues(alpha: 0.06),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(9.r),
                    ),
                    child: Center(
                      child: Icon(widget.icon, color: widget.color, size: 17.w),
                    ),
                  ),
                  if (showBadge)
                    Positioned(
                      top: -1,
                      right: -1,
                      child: Container(
                        width: 5.w,
                        height: 5.w,
                        decoration: BoxDecoration(
                          color: widget.color.withValues(alpha: 0.6),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
              5.hBox,
              // Title
              AppText(
                widget.title,
                size: 11,
                weight: FontWeight.w700,
                family: context.fontBold,
                color: AppColors.textH1,
                align: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Bottom Navigation
// ─────────────────────────────────────────────────────────────────────────────
class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.ctrl});
  final HomeController ctrl;

  static const _items = [
    {'icon': Icons.home_rounded, 'label': 'Home'},
    {'icon': Icons.inventory_2_outlined, 'label': 'Rentals'},
    {'icon': Icons.domain_rounded, 'label': 'Sites'},
    // {'icon': Icons.person_outline_rounded, 'label': 'Profile'},
  ];

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final current = ctrl.currentTabIndex.value;
      return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 8.h),
            child: Row(
              children: List.generate(_items.length, (i) {
                final item = _items[i];
                final isActive = i == current;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => ctrl.onTabChanged(i),
                    behavior: HitTestBehavior.opaque,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: EdgeInsets.symmetric(vertical: 8.h),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            padding: EdgeInsets.symmetric(
                              horizontal: 16.w,
                              vertical: 6.h,
                            ),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? AppColors.primary.withValues(alpha: 0.12)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(20.r),
                            ),
                            child: Icon(
                              item['icon'] as IconData,
                              size: 22.w,
                              color: isActive
                                  ? AppColors.primary
                                  : AppColors.textCaption,
                            ),
                          ),
                          4.hBox,
                          AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 200),
                            style: TextStyle(
                              fontSize: 10.sp,
                              fontFamily: isActive
                                  ? context.fontSemiBold
                                  : context.fontRegular,
                              color: isActive
                                  ? AppColors.primary
                                  : AppColors.textCaption,
                            ),
                            child: Text(item['label'] as String),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      );
    });
  }
}

// ── Select Site BottomSheet for Work Log (Work Entries) ──────────────────────
void _showSelectSiteForWorkLogSheet(BuildContext context) {
  final sitesCtrl = Get.isRegistered<SitesController>()
      ? Get.find<SitesController>()
      : Get.put(SitesController());

  if (sitesCtrl.sites.isEmpty) {
    sitesCtrl.fetchSites(isRefresh: true);
  }

  final searchQuery = ''.obs;
  final searchCtrl = TextEditingController();

  Get.bottomSheet(
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight:
              (MediaQuery.of(context).size.height -
                  MediaQuery.of(context).viewInsets.bottom) *
              0.80,
        ),
        padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 16.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: SafeArea(
          top: false,
          bottom: MediaQuery.of(context).viewInsets.bottom == 0,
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
                          color: const Color(0xFF0284C7).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Icon(
                          Icons.work_history_rounded,
                          color: const Color(0xFF0284C7),
                          size: 20.w,
                        ),
                      ),
                      10.wBox,
                      AppText(
                        'Select Site for Work Log',
                        size: 17,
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
                'Choose a site to view or log your work hours.',
                size: 12,
                color: AppColors.textMuted,
                family: context.fontRegular,
              ),
              12.hBox,
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: AppColors.divider),
                ),
                child: TextField(
                  controller: searchCtrl,
                  onChanged: (val) => searchQuery.value = val,
                  style: TextStyle(
                    fontSize: 14.sp,
                    color: AppColors.textH1,
                    fontFamily: context.fontRegular,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search site, customer, location...',
                    hintStyle: TextStyle(
                      fontSize: 13.sp,
                      color: AppColors.textCaption,
                      fontFamily: context.fontRegular,
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: AppColors.textCaption,
                      size: 20.w,
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 12.h,
                    ),
                  ),
                ),
              ),
              14.hBox,
              Expanded(
                child: Obx(() {
                  if (sitesCtrl.isLoading.value && sitesCtrl.sites.isEmpty) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    );
                  }

                  final q = searchQuery.value.trim().toLowerCase();
                  final filtered = q.isEmpty
                      ? sitesCtrl.sites.toList()
                      : sitesCtrl.sites.where((s) {
                          return s.name.toLowerCase().contains(q) ||
                              (s.eventLocation?.toLowerCase().contains(q) ??
                                  false) ||
                              (s.customer?.name?.toLowerCase().contains(q) ??
                                  false);
                        }).toList();

                  if (filtered.isEmpty) {
                    return Center(
                      child: AppText(
                        'No sites found',
                        size: 14,
                        color: AppColors.textMuted,
                        family: context.fontSemiBold,
                      ),
                    );
                  }

                  return ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => 8.hBox,
                    itemBuilder: (ctx, i) {
                      final site = filtered[i];
                      return InkWell(
                        onTap: () {
                          Get.back();
                          Get.toNamed(
                            AppRoutes.workEntries,
                            arguments: {
                              'siteId': site.id,
                              'siteName': site.name,
                            },
                          );
                        },
                        borderRadius: BorderRadius.circular(12.r),
                        child: Container(
                          padding: EdgeInsets.all(12.r),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12.r),
                            border: Border.all(
                              color: AppColors.divider.withValues(alpha: 0.7),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: EdgeInsets.all(8.r),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFF0284C7,
                                  ).withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(10.r),
                                ),
                                child: Icon(
                                  Icons.domain_rounded,
                                  size: 18.w,
                                  color: const Color(0xFF0284C7),
                                ),
                              ),
                              12.wBox,
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AppText(
                                      site.name,
                                      size: 14,
                                      weight: FontWeight.w700,
                                      family: context.fontBold,
                                      color: AppColors.textH1,
                                    ),
                                    if ((site.customer?.name?.isNotEmpty ??
                                            false) ||
                                        (site.eventLocation?.isNotEmpty ??
                                            false)) ...[
                                      2.hBox,
                                      AppText(
                                        [
                                          if (site.customer?.name?.isNotEmpty ??
                                              false)
                                            site.customer!.name!,
                                          if (site.eventLocation?.isNotEmpty ??
                                              false)
                                            site.eventLocation!,
                                        ].join(' · '),
                                        size: 11,
                                        color: AppColors.textMuted,
                                        family: context.fontRegular,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 13.w,
                                color: AppColors.textCaption,
                              ),
                            ],
                          ),
                        ),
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

// ── Select Site BottomSheet for QR Scan / Rental Creation ─────────────────────
void _showSelectSiteBottomSheet(BuildContext context) {
  final bool isAlreadyRegistered = Get.isRegistered<RentalsController>();
  final rentalsCtrl = isAlreadyRegistered
      ? Get.find<RentalsController>()
      : Get.put(
          RentalsController()..activeOverrideStageFilter.value = 'upcoming',
        );

  if (isAlreadyRegistered) {
    rentalsCtrl.fetchRentals(isRefresh: true, overrideStageFilter: 'upcoming');
  }

  Get.bottomSheet(
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight:
              (MediaQuery.of(context).size.height -
                  MediaQuery.of(context).viewInsets.bottom) *
              0.85,
        ),
        padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 16.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: SafeArea(
          top: false,
          bottom: MediaQuery.of(context).viewInsets.bottom == 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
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
                          Icons.domain_rounded,
                          color: AppColors.primary,
                          size: 20.w,
                        ),
                      ),
                      10.wBox,
                      AppText(
                        'Select Site for Rental',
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
                'Select an upcoming site to start load-out and scan equipment.',
                size: 12,
                color: AppColors.textMuted,
                family: context.fontRegular,
              ),
              12.hBox,

              // Search Input Bar
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: AppColors.divider),
                ),
                child: TextField(
                  controller: rentalsCtrl.searchInputCtrl,
                  onTapOutside: (_) =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                  onChanged: (val) {
                    rentalsCtrl.searchQuery.value = val;
                  },
                  style: TextStyle(
                    fontSize: 14.sp,
                    color: AppColors.textH1,
                    fontFamily: context.fontRegular,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search site, customer, company...',
                    hintStyle: TextStyle(
                      fontSize: 13.sp,
                      color: AppColors.textCaption,
                      fontFamily: context.fontRegular,
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: AppColors.textCaption,
                      size: 20.w,
                    ),
                    suffixIcon: Obx(
                      () => rentalsCtrl.searchQuery.value.isNotEmpty
                          ? IconButton(
                              icon: Icon(
                                Icons.clear_rounded,
                                size: 18.w,
                                color: AppColors.textCaption,
                              ),
                              onPressed: () {
                                rentalsCtrl.searchInputCtrl.clear();
                                rentalsCtrl.searchQuery.value = '';
                              },
                            )
                          : const SizedBox.shrink(),
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 12.h,
                    ),
                  ),
                ),
              ),
              14.hBox,

              // Rentals List
              Expanded(
                child: Obx(() {
                  if (rentalsCtrl.isLoading.value) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    );
                  }

                  final displayRentals = rentalsCtrl.rentals;

                  if (displayRentals.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.location_off_rounded,
                            size: 40.w,
                            color: AppColors.textCaption,
                          ),
                          12.hBox,
                          AppText(
                            'No upcoming rentals found',
                            size: 14,
                            color: AppColors.textMuted,
                            family: context.fontSemiBold,
                          ),
                        ],
                      ),
                    );
                  }

                  final itemCount =
                      displayRentals.length +
                      (rentalsCtrl.isLoadingMore.value ? 1 : 0);

                  return ListView.separated(
                    controller: rentalsCtrl.scrollController,
                    itemCount: itemCount,
                    separatorBuilder: (_, __) => 10.hBox,
                    itemBuilder: (ctx, i) {
                      if (i == displayRentals.length) {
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

                      final rental = displayRentals[i];
                      final site = rental.toSiteModel();
                      return GestureDetector(
                        onTap: () async {
                          Get.back();
                          final result = await Get.toNamed(
                            AppRoutes.newRental,
                            arguments: site,
                          );
                          if (result == true &&
                              Get.isRegistered<HomeController>()) {
                            Get.find<HomeController>().currentTabIndex.value =
                                1;
                          }
                        },
                        child: Container(
                          padding: EdgeInsets.all(14.w),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12.r),
                            border: Border.all(color: AppColors.divider),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: EdgeInsets.all(8.w),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.1,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.person_outline_rounded,
                                  color: AppColors.primary,
                                  size: 18.w,
                                ),
                              ),
                              12.wBox,
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AppText(
                                      rental.customerName,
                                      size: 14,
                                      weight: FontWeight.w700,
                                      family: context.fontBold,
                                      color: AppColors.textH1,
                                    ),
                                    3.hBox,
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.location_on_outlined,
                                          size: 12.w,
                                          color: AppColors.primary,
                                        ),
                                        3.wBox,
                                        Expanded(
                                          child: AppText(
                                            (rental.companyName != null &&
                                                    rental
                                                        .companyName!
                                                        .isNotEmpty &&
                                                    rental.companyName!
                                                            .toLowerCase() !=
                                                        rental.customerName
                                                            .toLowerCase())
                                                ? '${rental.siteName} (${rental.companyName}) • ${rental.displayDateRange}'
                                                : '${rental.siteName} • ${rental.displayDateRange}',
                                            size: 11,
                                            color: AppColors.textMuted,
                                            family: context.fontRegular,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 14.w,
                                color: AppColors.textCaption,
                              ),
                            ],
                          ),
                        ),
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
  ).then((_) {
    rentalsCtrl.searchInputCtrl.clear();
    rentalsCtrl.searchQuery.value = '';
    rentalsCtrl.clearOverrideStageFilter();
  });
}
