import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:rentiko/app/data/models/product_model.dart' show ProductModel;
import 'package:rentiko/app/presentation/controller/home_controller.dart';
import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'package:rentiko/core/theme/colors.dart';
import 'package:rentiko/shared/widgets/app_text.dart';
import 'package:shimmer/shimmer.dart';
import 'package:rentiko/app/data/models/category_model.dart';
import 'package:rentiko/app/routes/app_routes.dart';
import 'package:rentiko/core/dialog/app_snackbar.dart';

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
          _Header(ctrl: ctrl),

          // search bar
          _SearchBar(ctrl: ctrl),

          // ── scrollable body ──────────────────────────────────
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              physics: const BouncingScrollPhysics(),
              children: [
                16.hBox,
                // quick stats row
                _QuickStats(ctrl: ctrl),
                16.hBox,
                // page-banner carousel
                _BannerCarousel(ctrl: ctrl),
                16.hBox,
                // scan-QR / enter-ID primary action
                _ScanCTA(),

                // categories
                _SectionHeader(
                  title: 'CATEGORIES',
                  onViewAll: () => showToast('All ${ctrl.categories.length} categories shown', isError: false),
                ),
                16.hBox,
                Obx(
                  () => ctrl.isLoadingCategories.value
                      ? _CategoriesShimmer()
                      : _CategoriesGrid(ctrl: ctrl),
                ),

                24.hBox,
                // new arrivals / featured
                _SectionHeader(
                  title: 'NEW ARRIVALS',
                  onViewAll: () => showToast('All products view coming soon!', isError: false),
                ),
                16.hBox,
                Obx(
                  () => ctrl.isLoadingProducts.value
                      ? _FeaturedShimmer()
                      : _FeaturedItemsList(ctrl: ctrl),
                ),

                24.hBox,
                // active rentals
                _SectionHeader(title: 'ACTIVE RENTALS', onViewAll: () {}),
                16.hBox,
                _ActiveRentalsList(ctrl: ctrl),

                24.hBox,
              ],
            ),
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
          Obx(() => _Avatar(name: ctrl.userName.value)),
        ],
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
  const _Avatar({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    final initials = name
        .trim()
        .split(' ')
        .map((w) => w.isNotEmpty ? w[0] : '')
        .take(2)
        .join();
    return Container(
      width: 40.w,
      height: 40.w,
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
          size: 14,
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
              onTap: () {},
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
//  Banner Carousel
// ─────────────────────────────────────────────────────────────────────────────
class _BannerCarousel extends StatelessWidget {
  const _BannerCarousel({required this.ctrl});
  final HomeController ctrl;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 170.h,
          child: PageView.builder(
            controller: ctrl.bannerController,
            onPageChanged: ctrl.onBannerChanged,
            itemCount: ctrl.banners.length,
            itemBuilder: (ctx, i) {
              final b = ctrl.banners[i];
              return _BannerCard(data: b);
            },
          ),
        ),
        12.hBox,
        // dots
        Obx(
          () => Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(ctrl.banners.length, (i) {
              final active = i == ctrl.activeBannerIndex.value;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: EdgeInsets.symmetric(horizontal: 3.w),
                width: active ? 20.w : 6.w,
                height: 6.h,
                decoration: BoxDecoration(
                  color: active
                      ? AppColors.primary
                      : AppColors.textCaption.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(4.r),
                ),
              );
            }),
          ),
        ),
        12.hBox,
      ],
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 20.w),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [data['gradFrom'] as Color, data['gradTo'] as Color],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: (data['gradFrom'] as Color).withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          // decorative circles
          Positioned(
            right: -20.w,
            top: -20.h,
            child: Container(
              width: 120.w,
              height: 120.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned(
            right: 20.w,
            bottom: -30.h,
            child: Container(
              width: 80.w,
              height: 80.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          // emoji
          Positioned(
            right: 24.w,
            top: 0,
            bottom: 0,
            child: Center(
              child: Text(
                data['emoji'] as String,
                style: TextStyle(fontSize: 52.sp),
              ),
            ),
          ),
          // text
          Padding(
            padding: EdgeInsets.all(20.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AppText(
                  data['title'],
                  size: 18,
                  color: Colors.white,
                  weight: FontWeight.w700,
                  family: context.fontBold,
                  height: 1.3,
                ),
                8.hBox,
                AppText(
                  data['subtitle'],
                  size: 11,
                  color: Colors.white.withValues(alpha: 0.85),
                  family: context.fontRegular,
                ),
                14.hBox,
                _BannerBtn(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BannerBtn extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {},
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppText(
              'Explore Now',
              size: 11,
              color: AppColors.textH1,
              weight: FontWeight.w700,
              family: context.fontSemiBold,
            ),
            4.wBox,
            Icon(
              Icons.arrow_forward_rounded,
              size: 12.w,
              color: AppColors.textH1,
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
      onTap: () => Get.toNamed('/newRental'),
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
//  Featured Items — horizontal scroll
// ─────────────────────────────────────────────────────────────────────────────
class _FeaturedShimmer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 200.h,
      child: Shimmer.fromColors(
        baseColor: Colors.grey.shade200,
        highlightColor: Colors.grey.shade50,
        child: ListView.builder(
          padding: EdgeInsets.symmetric(horizontal: 20.w),
          scrollDirection: Axis.horizontal,
          itemCount: 3,
          itemBuilder: (ctx, i) {
            return Container(
              width: 160.w,
              margin: EdgeInsets.only(right: 14.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18.r),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _FeaturedItemsList extends StatelessWidget {
  const _FeaturedItemsList({required this.ctrl});
  final HomeController ctrl;

  @override
  Widget build(BuildContext context) {
    if (ctrl.featuredItems.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        child: AppText(
          'No items found',
          size: 13,
          color: AppColors.textMuted,
          family: context.fontRegular,
        ),
      );
    }
    return SizedBox(
      height: 200.h,
      child: ListView.builder(
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        scrollDirection: Axis.horizontal,
        itemCount: ctrl.featuredItems.length,
        itemBuilder: (ctx, i) {
          final item = ctrl.featuredItems[i];
          return _FeaturedCard(
            data: item,
            isLast: i == ctrl.featuredItems.length - 1,
          );
        },
      ),
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard({required this.data, required this.isLast});
  final ProductModel data;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final badgeColor = const Color(0xFF10B981); // Default to green
    return GestureDetector(
      onTap: () {},
      child: Container(
        width: 160.w,
        margin: EdgeInsets.only(right: isLast ? 0 : 14.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // image area
            Container(
              height: 100.h,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(18.r)),
              ),
              child: Stack(
                children: [
                  Center(
                    child: Text(data.emoji, style: TextStyle(fontSize: 44.sp)),
                  ),
                  Positioned(
                    top: 8.h,
                    left: 8.w,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 3.h,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor,
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: AppText(
                        data.trackingMode == 'individual' ? 'Rent' : 'Buy',
                        size: 9,
                        color: Colors.white,
                        weight: FontWeight.w700,
                        family: context.fontSemiBold,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8.h,
                    right: 8.w,
                    child: Container(
                      width: 28.w,
                      height: 28.w,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.bookmark_border_rounded,
                        size: 14.w,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // info
            Padding(
              padding: EdgeInsets.all(10.r),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    data.name,
                    size: 12,
                    color: AppColors.textH1,
                    weight: FontWeight.w600,
                    family: context.fontSemiBold,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  4.hBox,
                  AppText(
                    data.category?.name ?? 'Category',
                    size: 10,
                    color: AppColors.textMuted,
                    family: context.fontRegular,
                  ),
                  8.hBox,
                  Row(
                    children: [
                      // star
                      Icon(
                        Icons.star_rounded,
                        size: 12.w,
                        color: const Color(0xFFFBBF24),
                      ),
                      3.wBox,
                      AppText(
                        '5.0', // Placeholder rating
                        size: 10,
                        color: AppColors.textH2,
                        weight: FontWeight.w600,
                        family: context.fontSemiBold,
                      ),
                      4.wBox,
                      AppText(
                        '(${data.stockQuantity})',
                        size: 9,
                        color: AppColors.textCaption,
                        family: context.fontRegular,
                      ),
                      const Spacer(),
                      // price
                      RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: '₹${data.dailyRentalPrice.toInt()}',
                              style: TextStyle(
                                fontSize: 11.sp,
                                fontFamily: context.fontBold,
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            TextSpan(
                              text: ' /day',
                              style: TextStyle(
                                fontSize: 9.sp,
                                fontFamily: context.fontRegular,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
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
    {'icon': Icons.history_rounded, 'label': 'History'},
    {'icon': Icons.person_outline_rounded, 'label': 'Profile'},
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
                          // icon with active background pill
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
