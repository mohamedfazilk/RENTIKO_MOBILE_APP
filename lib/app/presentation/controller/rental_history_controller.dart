import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import '../../../core/dialog/app_snackbar.dart';
import '../../data/models/rental_history_model.dart';
import '../../data/services/api.dart';
import '../../data/services/urls.dart';

class RentalHistoryController extends GetxController {
  final Api _api = Api();

  late final String siteId;
  late final String siteName;
  late final String customerName;

  final ScrollController scrollController = ScrollController();

  final RxList<RentalHistoryOperation> operations =
      <RentalHistoryOperation>[].obs;
  final RxBool isLoading = true.obs;
  final RxBool isLoadingMore = false.obs;
  final RxBool hasMore = false.obs;
  final RxBool isUploadingPhoto = false.obs;
  final Rx<String?> uploadingDamageReportId = Rx<String?>(null);
  final Rx<String?> deletingPhotoId = Rx<String?>(null);
  final Rx<String?> nextCursor = Rx<String?>(null);

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map) {
      siteId = args['siteId']?.toString() ?? '';
      siteName = args['siteName']?.toString() ?? '';
      customerName = args['customerName']?.toString() ?? '';
    } else {
      siteId = '';
      siteName = '';
      customerName = '';
    }
    _setupScrollListener();
    fetchHistory();
  }

  @override
  void onClose() {
    scrollController.dispose();
    super.onClose();
  }

  void _setupScrollListener() {
    scrollController.addListener(() {
      if (scrollController.position.pixels >=
          scrollController.position.maxScrollExtent - 200) {
        if (hasMore.value && !isLoadingMore.value && !isLoading.value) {
          loadNextPage();
        }
      }
    });
  }

  Future<void> fetchHistory({bool isRefresh = false}) async {
    if (siteId.isEmpty) return;

    if (isRefresh) {
      isLoading.value = true;
      nextCursor.value = null;
      operations.clear();
    }

    final queryParams = <String, String>{'limit': '10'};
    if (nextCursor.value != null) {
      queryParams['cursor'] = nextCursor.value!;
    }

    final response = await _api.call(
      endPoint: siteRentalHistoryUrl(siteId),
      method: Method.get,
      queryParams: queryParams,
      isShowToast: false,
    );

    if (response.success && response.data != null) {
      final data = response.data;
      if (data is Map) {
        final items = data['items'];
        if (items is List) {
          final parsed = items
              .map(
                (e) => RentalHistoryOperation.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList();
          operations.addAll(parsed);
        }

        final pageInfo = data['pageInfo'];
        if (pageInfo is Map) {
          hasMore.value = pageInfo['hasMore'] == true;
          nextCursor.value = pageInfo['nextCursor']?.toString();
        }
      }
    } else {
      log('❌ Failed to fetch rental history: ${response.message}');
    }

    isLoading.value = false;
    isLoadingMore.value = false;
  }

  Future<void> loadNextPage() async {
    if (!hasMore.value || isLoadingMore.value) return;
    isLoadingMore.value = true;
    await fetchHistory();
  }

  @override
  Future<void> refresh() async {
    await fetchHistory(isRefresh: true);
  }

  Future<void> addPhotoToDamageRecord(
    String damageReportId, {
    ImageSource source = ImageSource.gallery,
  }) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: source, imageQuality: 80);
      if (picked == null) return;

      isUploadingPhoto.value = true;
      uploadingDamageReportId.value = damageReportId;
      final clientEvidenceId = const Uuid().v4();

      final response = await _api.uploadMultipart(
        endPoint: damageRecordPhotosUrl(siteId, damageReportId),
        filePath: picked.path,
        clientEvidenceId: clientEvidenceId,
      );

      if (response.success) {
        showToast('Damage photo uploaded successfully!');
        await refresh();
      } else {
        showToast(
          response.message.isNotEmpty
              ? response.message
              : 'Failed to upload photo',
          isError: true,
        );
      }
    } catch (e) {
      log('Error uploading damage photo: $e');
      showToast('Error uploading photo', isError: true);
    } finally {
      isUploadingPhoto.value = false;
      uploadingDamageReportId.value = null;
    }
  }

  Future<void> deleteDamagePhoto(String damageReportId, String photoId) async {
    if (photoId.isEmpty) return;
    deletingPhotoId.value = photoId;
    try {
      final response = await _api.call(
        endPoint: removeDamagePhotoUrl(siteId, damageReportId, photoId),
        method: Method.delete,
        isShowToast: true,
      );

      if (response.success) {
        showToast('Photo removed successfully!');
        await refresh();
      }
    } catch (e) {
      log('Error deleting damage photo: $e');
      showToast('Failed to delete photo', isError: true);
    } finally {
      deletingPhotoId.value = null;
    }
  }
}
