import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/extensions/localization_extension.dart';
import '../../../../core/extensions/margin_ext.dart';
import '../../../../core/theme/colors.dart';
import '../../../../shared/widgets/app_text.dart';
import '../../../data/models/category_model.dart';
import '../../../data/models/product_model.dart';
import '../../../data/services/api.dart';
import '../../../data/services/urls.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  Controller
// ─────────────────────────────────────────────────────────────────────────────
class CategoryProductsController extends GetxController {
  final Api _api = Api();
  final CategoryModel category;

  CategoryProductsController({required this.category});

  final RxList<ProductModel> products = <ProductModel>[].obs;
  final RxBool isLoading = true.obs;

  @override
  void onInit() {
    super.onInit();
    _fetchProducts();
  }

  Future<void> _fetchProducts() async {
    isLoading.value = true;
    final response = await _api.call(
      endPoint: '$productsUrl?categoryId=${category.id}',
      isShowToast: false,
    );

    if (response.success && response.data != null) {
      final List rawList = response.data is List
          ? (response.data as List)
          : (response.data is Map && response.data['items'] is List
              ? (response.data['items'] as List)
              : (response.data is Map && response.data['data'] is List
                  ? (response.data['data'] as List)
                  : []));
      products.value = rawList.map((e) => ProductModel.fromJson(e)).toList();
    }
    isLoading.value = false;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Page
// ─────────────────────────────────────────────────────────────────────────────
class CategoryProductsPage extends StatelessWidget {
  const CategoryProductsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final CategoryModel category = Get.arguments as CategoryModel;
    final ctrl = Get.put(
      CategoryProductsController(category: category),
      tag: category.id,
    );

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20.w),
          color: AppColors.textH1,
          onPressed: () => Get.back(),
        ),
        title: AppText(
          category.name,
          size: 18,
          color: AppColors.textH1,
          weight: FontWeight.w700,
          family: context.fontBold,
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.divider),
        ),
      ),
      body: Obx(() {
        if (ctrl.isLoading.value) {
          return _buildShimmerList();
        }

        if (ctrl.products.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(category.emoji, style: TextStyle(fontSize: 48.sp)),
                16.hBox,
                AppText(
                  'No products found',
                  size: 16,
                  color: AppColors.textMuted,
                  weight: FontWeight.w600,
                  family: context.fontSemiBold,
                ),
                8.hBox,
                AppText(
                  'This category is empty right now',
                  size: 13,
                  color: AppColors.textCaption,
                  family: context.fontRegular,
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
          itemCount: ctrl.products.length,
          itemBuilder: (ctx, i) {
            final product = ctrl.products[i];
            return _ProductListItem(product: product);
          },
        );
      }),
    );
  }

  Widget _buildShimmerList() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade200,
      highlightColor: Colors.grey.shade50,
      child: ListView.builder(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        itemCount: 6,
        itemBuilder: (ctx, i) {
          return Container(
            margin: EdgeInsets.only(bottom: 12.h),
            height: 90.h,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16.r),
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Product List Item Card
// ─────────────────────────────────────────────────────────────────────────────
class _ProductListItem extends StatelessWidget {
  const _ProductListItem({required this.product});
  final ProductModel product;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(14.r),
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
      ),
      child: Row(
        children: [
          // Product Icon
          Container(
            width: 56.w,
            height: 56.w,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14.r),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14.r),
              child: (product.imageUrl != null &&
                      product.imageUrl!.trim().isNotEmpty)
                  ? CachedNetworkImage(
                      imageUrl: product.imageUrl!.trim(),
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Center(
                        child: SizedBox(
                          width: 18.w,
                          height: 18.w,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      errorWidget: (context, url, error) => Center(
                        child: Text(
                          product.emoji,
                          style: TextStyle(fontSize: 28.sp),
                        ),
                      ),
                    )
                  : Center(
                      child: Text(
                        product.emoji,
                        style: TextStyle(fontSize: 28.sp),
                      ),
                    ),
            ),
          ),
          14.wBox,

          // Product Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  product.name,
                  size: 14,
                  color: AppColors.textH1,
                  weight: FontWeight.w600,
                  family: context.fontSemiBold,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                6.hBox,
                Row(
                  children: [
                    // Code badge
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 2.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(6.r),
                      ),
                      child: AppText(
                        product.productCode,
                        size: 10,
                        color: AppColors.primary,
                        weight: FontWeight.w600,
                        family: context.fontSemiBold,
                      ),
                    ),
                    8.wBox,
                    // Stock
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 12.w,
                      color: AppColors.textCaption,
                    ),
                    4.wBox,
                    AppText(
                      '${product.availableStockQuantity}/${product.stockQuantity}',
                      size: 10,
                      color: AppColors.textMuted,
                      family: context.fontRegular,
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Price
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AppText(
                '₹${product.formattedPrice}',
                size: 16,
                color: AppColors.primary,
                weight: FontWeight.w700,
                family: context.fontBold,
              ),
              4.hBox,
              AppText(
                '/day',
                size: 10,
                color: AppColors.textCaption,
                family: context.fontRegular,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
