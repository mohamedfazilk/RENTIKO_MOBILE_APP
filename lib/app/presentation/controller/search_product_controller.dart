import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../data/models/product_model.dart';
import '../../data/services/api.dart';
import '../../data/services/urls.dart';

class SearchProductController extends GetxController {
  final Api _api = Api();
  final searchController = TextEditingController();
  final FocusNode searchFocusNode = FocusNode();

  final RxList<ProductModel> products = <ProductModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxString error = ''.obs;

  Timer? _debounce;

  @override
  void onInit() {
    super.onInit();
    _fetchProducts('');
  }

  @override
  void onClose() {
    searchController.dispose();
    searchFocusNode.dispose();
    _debounce?.cancel();
    super.onClose();
  }

  void onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _fetchProducts(query);
    });
  }

  Future<void> _fetchProducts(String query) async {
    isLoading.value = true;
    error.value = '';

    final response = await _api.call(
      endPoint: productsUrl,
      queryParams: query.isNotEmpty ? {'search': query} : null,
      isShowToast: false,
    );

    if (response.success && response.data != null) {
      try {
        final List data = response.data;
        products.value = data.map((e) => ProductModel.fromJson(e)).toList();
      } catch (e) {
        error.value = 'Failed to parse products';
      }
    } else {
      error.value = response.message.isNotEmpty ? response.message : 'Error fetching products';
      products.clear();
    }
    
    isLoading.value = false;
  }
}
