import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/theme/colors.dart';
import '../../../../core/extensions/localization_extension.dart';
import '../../../../shared/widgets/app_text.dart';
import '../../controller/search_product_controller.dart';

class SearchProductPage extends StatelessWidget {
  const SearchProductPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.put(SearchProductController());

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20.w,
            color: AppColors.textH1,
          ),
          onPressed: () => Get.back(),
        ),
        title: TextField(
          controller: ctrl.searchController,
          focusNode: ctrl.searchFocusNode,
          autofocus: true,
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          decoration: InputDecoration(
            hintText: 'Search by name or code...',
            hintStyle: TextStyle(
              fontSize: 16.sp,
              fontFamily: context.fontRegular,
              color: AppColors.textCaption,
            ),
            border: InputBorder.none,
          ),
          style: TextStyle(
            fontSize: 16.sp,
            fontFamily: context.fontSemiBold,
            color: AppColors.textH1,
          ),
          onChanged: ctrl.onSearchChanged,
        ),
        actions: [
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: ctrl.searchController,
            builder: (context, value, child) {
              return value.text.isNotEmpty
                  ? IconButton(
                      icon: Icon(
                        Icons.close_rounded,
                        size: 20.w,
                        color: AppColors.textCaption,
                      ),
                      onPressed: () {
                        ctrl.searchController.clear();
                        ctrl.onSearchChanged('');
                      },
                    )
                  : const SizedBox();
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.divider),
        ),
      ),
      body: Obx(() {
        if (ctrl.isLoading.value && ctrl.products.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (ctrl.error.value.isNotEmpty) {
          return Center(
            child: AppText(
              ctrl.error.value,
              color: Colors.red,
              family: context.fontMedium,
            ),
          );
        }

        if (ctrl.products.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.search_off_rounded,
                  size: 48.w,
                  color: AppColors.textCaption,
                ),
                SizedBox(height: 16.h),
                AppText(
                  'No products found',
                  size: 16,
                  color: AppColors.textMuted,
                  family: context.fontMedium,
                ),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: EdgeInsets.all(16.w),
          itemCount: ctrl.products.length,
          separatorBuilder: (context, index) => SizedBox(height: 12.h),
          itemBuilder: (context, index) {
            final product = ctrl.products[index];
            return Container(
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: AppColors.divider),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48.w,
                    height: 48.w,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8.r),
                      child: (product.imageUrl != null &&
                              product.imageUrl!.trim().isNotEmpty)
                          ? CachedNetworkImage(
                              imageUrl: product.imageUrl!.trim(),
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Center(
                                child: SizedBox(
                                  width: 16.w,
                                  height: 16.w,
                                  child: const CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              errorWidget: (context, url, error) => Center(
                                child: Text(
                                  product.emoji,
                                  style: TextStyle(fontSize: 24.sp),
                                ),
                              ),
                            )
                          : Center(
                              child: Text(
                                product.emoji,
                                style: TextStyle(fontSize: 24.sp),
                              ),
                            ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          product.name,
                          size: 16,
                          weight: FontWeight.w700,
                          family: context.fontBold,
                          color: AppColors.textH1,
                        ),
                        SizedBox(height: 4.h),
                        AppText(
                          'Code: ${product.productCode}',
                          size: 13,
                          color: AppColors.textMuted,
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      AppText(
                        '₹${product.formattedPrice}/day',
                        size: 14,
                        weight: FontWeight.w600,
                        family: context.fontSemiBold,
                        color: AppColors.primary,
                      ),
                      SizedBox(height: 4.h),
                      AppText(
                        'Stock: ${product.availableStockQuantity}',
                        size: 12,
                        color: product.availableStockQuantity > 0
                            ? Colors.green
                            : Colors.red,
                        family: context.fontMedium,
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      }),
    );
  }
}
