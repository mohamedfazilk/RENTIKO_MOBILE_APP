import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:rentiko/app/presentation/controller/home_controller.dart';
import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'package:rentiko/core/theme/colors.dart';
import 'package:rentiko/shared/widgets/app_text.dart';
import 'package:shimmer/shimmer.dart';
import 'package:rentiko/app/data/models/category_model.dart';
import 'package:rentiko/app/routes/app_routes.dart';
import 'package:rentiko/core/dialog/app_snackbar.dart';
import 'package:rentiko/app/presentation/screens/search/search_product_page.dart';
import 'package:rentiko/app/presentation/screens/sites/sites_page.dart';
import 'package:rentiko/app/presentation/screens/rentals/rentals_tab_view.dart';
import 'package:rentiko/app/presentation/controller/rentals_controller.dart';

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

                // case 2:
                //   return const SitesPage();
                case 0:
                default:
                  return Column(
                    children: [
                      _Header(ctrl: ctrl),
                      _SearchBar(ctrl: ctrl),
                      Expanded(
                        child: ListView(
                          padding: EdgeInsets.zero,
                          physics: const BouncingScrollPhysics(),
                          children: [
                            16.hBox,
                            // _QuickStats(ctrl: ctrl),
                            // 16.hBox,
                            _ScanCTA(),
                            _SectionHeader(
                              title: 'CATEGORIES',
                              onViewAll: () => showToast(
                                'All ${ctrl.categories.length} categories shown',
                                isError: false,
                              ),
                            ),
                            16.hBox,
                            Obx(
                              () => ctrl.isLoadingCategories.value
                                  ? _CategoriesShimmer()
                                  : _CategoriesGrid(ctrl: ctrl),
                            ),
                            24.hBox,
                            // _SectionHeader(
                            //   title: 'ACTIVE RENTALS',
                            //   onViewAll: () {},
                            // ),
                            // 16.hBox,
                            // _ActiveRentalsList(ctrl: ctrl),
                            24.hBox,
                          ],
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
            title: 'My Profile',
            onTap: () {
              Get.back();
              showToast('Profile view coming soon!', isError: false);
            },
          ),
          12.hBox,
          _ProfileMenuBtn(
            icon: Icons.settings_outlined,
            title: 'Settings',
            onTap: () {
              Get.back();
              showToast('Settings view coming soon!', isError: false);
            },
          ),
          24.hBox,
          Divider(color: AppColors.divider, height: 1),
          24.hBox,

          // Logout Button
          GestureDetector(
            onTap: () {
              Get.back();
              _showLogoutConfirmation(context, ctrl);
            },
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: 16.h),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.logout_rounded, color: Colors.red, size: 20.w),
                  8.wBox,
                  AppText(
                    'Log Out',
                    size: 16,
                    color: Colors.red,
                    weight: FontWeight.w700,
                    family: context.fontBold,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
    isScrollControlled: true,
  );
}

void _showLogoutConfirmation(BuildContext context, HomeController ctrl) {
  Get.dialog(
    Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24.r)),
      backgroundColor: Colors.white,
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.logout_rounded, color: Colors.red, size: 32.w),
            ),
            20.hBox,
            AppText(
              'Log Out',
              size: 20,
              weight: FontWeight.w700,
              family: context.fontBold,
              color: AppColors.textH1,
            ),
            12.hBox,
            AppText(
              'Are you sure you want to log out of your account? You will need to login again to access your data.',
              size: 14,
              color: AppColors.textMuted,
              align: TextAlign.center,
              family: context.fontRegular,
              height: 1.5,
            ),
            24.hBox,
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => Get.back(),
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 14.h),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      alignment: Alignment.center,
                      child: AppText(
                        'Cancel',
                        size: 15,
                        weight: FontWeight.w600,
                        color: AppColors.textH1,
                        family: context.fontSemiBold,
                      ),
                    ),
                  ),
                ),
                12.wBox,
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Get.back();
                      ctrl.logout();
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 14.h),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(12.r),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.red.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: AppText(
                        'Log Out',
                        size: 15,
                        weight: FontWeight.w600,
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

class _ProfileMenuBtn extends StatelessWidget {
  const _ProfileMenuBtn({
    required this.icon,
    required this.title,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20.w, color: AppColors.primary),
            12.wBox,
            AppText(
              title,
              size: 15,
              weight: FontWeight.w600,
              color: AppColors.textH1,
              family: context.fontSemiBold,
            ),
            const Spacer(),
            Icon(
              Icons.chevron_right_rounded,
              size: 20.w,
              color: AppColors.textCaption,
            ),
          ],
        ),
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  const _IconBadge({
    required this.count,
    required this.icon,
    required this.onTap,
  });
  final int count;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 40.w,
            height: 40.w,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.divider),
            ),
            child: Icon(icon, size: 20.w, color: AppColors.textH2),
          ),
          if (count > 0)
            Positioned(
              top: -2.h,
              right: -2.w,
              child: Container(
                padding: EdgeInsets.all(4.r),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: AppText(
                  count > 9 ? '9+' : '$count',
                  size: 8,
                  color: Colors.white,
                  weight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, this.size = 40, this.fontSize = 14});
  final String name;
  final double size;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final initials = name
        .trim()
        .split(' ')
        .map((w) => w.isNotEmpty ? w[0] : '')
        .take(2)
        .join();
    return Container(
      width: size.w,
      height: size.w,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.35),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Center(
        child: AppText(
          initials.toUpperCase(),
          size: fontSize,
          color: Colors.white,
          weight: FontWeight.w700,
          family: context.fontBold,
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
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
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
//  Quick Stats
// ─────────────────────────────────────────────────────────────────────────────
class _QuickStats extends StatelessWidget {
  const _QuickStats({required this.ctrl});
  final HomeController ctrl;

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Container(
        margin: EdgeInsets.fromLTRB(20.w, 0.h, 20.w, 0.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: IntrinsicHeight(
          child: Row(
            children: [
              _StatItem(
                label: 'Active\nRentals',
                value: '${ctrl.activeRentalsCount.value}',
                icon: Icons.inventory_2_outlined,
                color: AppColors.primary,
              ),
              _StatDivider(),
              _StatItem(
                label: 'Saved\nItems',
                value: '${ctrl.savedItemsCount.value}',
                icon: Icons.bookmark_border_rounded,
                color: const Color(0xFF7C3AED),
              ),
              _StatDivider(),
              _StatItem(
                label: 'Completed\nRentals',
                value: '${ctrl.completedRentals.value}',
                icon: Icons.check_circle_outline_rounded,
                color: const Color(0xFF10B981),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      margin: EdgeInsets.symmetric(vertical: 14.h),
      color: AppColors.divider,
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String label, value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 14.h, horizontal: 10.w),
        child: Column(
          children: [
            Container(
              width: 36.w,
              height: 36.w,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18.w, color: color),
            ),
            8.hBox,
            AppText(
              value,
              size: 18,
              weight: FontWeight.w700,
              family: context.fontBold,
              color: AppColors.textH1,
            ),
            4.hBox,
            AppText(
              label,
              size: 10,
              color: AppColors.textMuted,
              align: TextAlign.center,
              family: context.fontRegular,
              height: 1.4,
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
//  Section Header
// ─────────────────────────────────────────────────────────────────────────────
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.onViewAll});
  final String title;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 0.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          AppText(
            title,
            size: 11,
            color: AppColors.textCaption,
            weight: FontWeight.w700,
            family: context.fontSemiBold,
            letterSpacing: 1.2,
          ),
          GestureDetector(
            onTap: onViewAll,
            child: AppText(
              'View all',
              size: 12,
              color: AppColors.primary,
              weight: FontWeight.w600,
              family: context.fontSemiBold,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Categories Grid
// ─────────────────────────────────────────────────────────────────────────────
// ── Shimmer loader for categories ──────────────────────────────────────────
class _CategoriesShimmer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      child: Shimmer.fromColors(
        baseColor: Colors.grey.shade200,
        highlightColor: Colors.grey.shade50,
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          itemCount: 6,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 12.w,
            mainAxisSpacing: 12.h,
            childAspectRatio: 0.95,
          ),
          itemBuilder: (ctx, i) {
            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16.r),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CategoriesGrid extends StatelessWidget {
  const _CategoriesGrid({required this.ctrl});
  final HomeController ctrl;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        itemCount: ctrl.categories.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 12.w,
          mainAxisSpacing: 12.h,
          childAspectRatio: 0.95,
        ),
        itemBuilder: (ctx, i) {
          final cat = ctrl.categories[i];
          return _CategoryCard(data: cat);
        },
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.data});
  final CategoryModel data;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Get.toNamed(AppRoutes.categoryProducts, arguments: data),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 50.w,
              height: 50.w,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: Center(
                child: Text(data.emoji, style: TextStyle(fontSize: 22.sp)),
              ),
            ),
            10.hBox,
            AppText(
              data.name,
              size: 12,
              color: AppColors.textH2,
              weight: FontWeight.w600,
              family: context.fontSemiBold,
              align: TextAlign.center,
            ),
            3.hBox,
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AppText(
                  'View',
                  size: 10,
                  color: AppColors.primary,
                  family: context.fontSemiBold,
                  align: TextAlign.center,
                ),
                4.wBox,
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 8.w,
                  color: AppColors.primary,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Active Rentals
// ─────────────────────────────────────────────────────────────────────────────
class _ActiveRentalsList extends StatelessWidget {
  const _ActiveRentalsList({required this.ctrl});
  final HomeController ctrl;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      child: Column(
        children: [
          // Currently empty in the controller, so we show a placeholder
          Center(
            child: AppText(
              'No active rentals',
              size: 13,
              color: AppColors.textMuted,
              family: context.fontRegular,
            ),
          ),
        ],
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
    // {'icon': Icons.domain_rounded, 'label': 'Sites'},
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
    Container(
      height: MediaQuery.of(context).size.height * 0.80,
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
                    child: CircularProgressIndicator(color: AppColors.primary),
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
                          Get.find<HomeController>().currentTabIndex.value = 1;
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
                                color: AppColors.primary.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.domain_rounded,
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
                                    rental.siteName,
                                    size: 14,
                                    weight: FontWeight.w700,
                                    family: context.fontBold,
                                    color: AppColors.textH1,
                                  ),
                                  2.hBox,
                                  AppText(
                                    'Customer: ${rental.customerName} • ${rental.displayDateRange}',
                                    size: 11,
                                    color: AppColors.textMuted,
                                    family: context.fontRegular,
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
  ).then((_) {
    rentalsCtrl.searchInputCtrl.clear();
    rentalsCtrl.searchQuery.value = '';
    rentalsCtrl.clearOverrideStageFilter();
  });
}
