import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/storage/shared_pref.dart';
import '../../data/models/category_model.dart';
import '../../data/models/product_model.dart';
import '../../data/services/api.dart';
import '../../data/services/urls.dart';

class HomeController extends GetxController {
  final Api _api = Api();

  // ── Navigation ──────────────────────────────────────────────────
  final RxInt currentTabIndex = 0.obs;

  // ── User ────────────────────────────────────────────────────────
  final RxString userName = ''.obs;
  final RxInt notificationCount = 0.obs;

  // ── Banner carousel ─────────────────────────────────────────────
  final RxInt activeBannerIndex = 0.obs;
  late final PageController bannerController;

  // ── Data ────────────────────────────────────────────────────────
  final RxList<CategoryModel> categories = <CategoryModel>[].obs;
  final RxList<ProductModel> featuredItems = <ProductModel>[].obs;
  final RxBool isLoadingCategories = true.obs;
  final RxBool isLoadingProducts = true.obs;

  // ── Greeting ────────────────────────────────────────────────────
  String get greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String get greetingEmoji {
    final h = DateTime.now().hour;
    if (h < 12) return '☀️';
    if (h < 17) return '👋';
    return '🌙';
  }

  // ── Banners ─────────────────────────────────────────────────────
  final List<Map<String, dynamic>> banners = [
    {
      'title': 'Event Equipment\nMade Easy',
      'subtitle': 'Rent pro-grade gear for any occasion',
      'emoji': '🎉',
      'gradFrom': const Color(0xFF2563EB),
      'gradTo': const Color(0xFF1E40AF),
    },
    {
      'title': 'New Arrivals\nThis Week',
      'subtitle': '20+ fresh items just added to our catalog',
      'emoji': '✨',
      'gradFrom': const Color(0xFF7C3AED),
      'gradTo': const Color(0xFF6D28D9),
    },
  ];

  // ── Quick stats ──────────────────────────────────────────────────
  final RxInt activeRentalsCount = 0.obs;
  final RxInt savedItemsCount = 0.obs;
  final RxInt completedRentals = 0.obs;

  @override
  void onInit() {
    super.onInit();
    bannerController = PageController(viewportFraction: 1.0);
    _loadUserInfo();
    _fetchCategories();
    _fetchProducts();
  }

  @override
  void onClose() {
    bannerController.dispose();
    super.onClose();
  }

  Future<void> _loadUserInfo() async {
    final name = await SharedPref.getUserName();
    if (name != null) {
      userName.value = name;
    }
  }

  Future<void> _fetchCategories() async {
    isLoadingCategories.value = true;
    final response = await _api.call(endPoint: categoriesUrl, isShowToast: false);
    
    if (response.success && response.data != null) {
      final List data = response.data;
      categories.value = data.map((e) => CategoryModel.fromJson(e)).toList();
    }
    isLoadingCategories.value = false;
  }

  Future<void> _fetchProducts() async {
    isLoadingProducts.value = true;
    final response = await _api.call(endPoint: productsUrl, isShowToast: false);
    
    if (response.success && response.data != null) {
      final List data = response.data;
      featuredItems.value = data.map((e) => ProductModel.fromJson(e)).toList();
    }
    isLoadingProducts.value = false;
  }

  void onBannerChanged(int index) => activeBannerIndex.value = index;
  void onTabChanged(int index) => currentTabIndex.value = index;
}
