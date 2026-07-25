import 'dart:developer';
import 'package:flutter/material.dart';

import 'package:get/get.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/dialog/app_snackbar.dart';
import '../../data/models/rental_workspace_model.dart';
import '../../data/services/api.dart';
import '../../data/services/urls.dart';

// ── Verdict Types ──────────────────────────────────────────────────────────────
enum VerdictResult { ok, damaged, missing }

// ── Per-item Verdict State ─────────────────────────────────────────────────────
class ItemVerdict {
  final RentalAtSiteItem item;
  final Rx<VerdictResult> result;
  final RxInt damagedQty;
  final RxString damageDescription;
  final RxInt missingQty;
  final RxString missingNotes;
  final RxList<String> photoLocalPaths; // local file paths picked by user
  final RxList<String> uploadedPhotoIds; // server photoIds after upload
  final RxBool isExpanded;

  ItemVerdict({required this.item})
    : result = VerdictResult.ok.obs,
      damagedQty = 0.obs,
      damageDescription = ''.obs,
      missingQty = 0.obs,
      missingNotes = ''.obs,
      photoLocalPaths = <String>[].obs,
      uploadedPhotoIds = <String>[].obs,
      isExpanded = false.obs;

  int get totalQty => item.effectiveTotalQuantity;
}

// ── Verification Controller ────────────────────────────────────────────────────
class VerificationController extends GetxController {
  final Api _api = Api();

  // ── Args ───────────────────────────────────────────────────────────────────
  late final String siteId;
  late final String verificationType; // 'site' or 'warehouse'

  // ── Data ───────────────────────────────────────────────────────────────────
  final Rx<RentalWorkspaceModel?> workspace = Rx<RentalWorkspaceModel?>(null);
  final RxList<ItemVerdict> verdicts = <ItemVerdict>[].obs;

  // ── State ──────────────────────────────────────────────────────────────────
  final RxBool isLoading = true.obs;
  final RxBool isSubmitting = false.obs;
  final RxBool isUploadingPhoto = false.obs;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments as Map<String, dynamic>? ?? {};
    siteId = args['siteId']?.toString() ?? '';
    verificationType = args['verificationType']?.toString() ?? 'site';

    if (siteId.isNotEmpty) {
      fetchWorkspace();
    } else {
      isLoading.value = false;
      showToast('Missing site ID', isError: true);
    }
  }

  // ── Fetch Workspace Details ──────────────────────────────────────────────
  Future<void> fetchWorkspace() async {
    isLoading.value = true;
    try {
      final response = await _api.call(
        endPoint: siteRentalWorkspaceUrl(siteId),
        method: Method.get,
        isShowToast: true,
      );

      if (response.success && response.data != null) {
        final ws = RentalWorkspaceModel.fromJson(
          response.data is Map<String, dynamic>
              ? response.data
              : <String, dynamic>{},
        );
        workspace.value = ws;

        final itemsToVerify =
            (verificationType == 'warehouse' && ws.inTransit.isNotEmpty)
            ? ws.inTransit
            : (ws.atSite.isNotEmpty ? ws.atSite : ws.inTransit);

        _buildVerdicts(itemsToVerify);
      }
    } catch (e) {
      log('Error fetching workspace: $e');
      showToast('Failed to load workspace', isError: true);
    } finally {
      isLoading.value = false;
    }
  }

  void _buildVerdicts(List<RentalAtSiteItem> items) {
    verdicts.assignAll(items.map((item) => ItemVerdict(item: item)).toList());
  }

  // ── Set Verdict ──────────────────────────────────────────────────────────
  void setVerdict(int index, VerdictResult result) {
    final v = verdicts[index];
    v.result.value = result;

    if (result == VerdictResult.ok) {
      v.damagedQty.value = 0;
      v.damageDescription.value = '';
      v.missingQty.value = 0;
      v.missingNotes.value = '';
      v.isExpanded.value = false;
    } else {
      v.isExpanded.value = true;
      if (result == VerdictResult.damaged && v.damagedQty.value == 0) {
        v.damagedQty.value = 1;
      }
      if (result == VerdictResult.missing && v.missingQty.value == 0) {
        v.missingQty.value = 1;
      }
    }
    verdicts.refresh();
  }

  // ── Photo Management ─────────────────────────────────────────────────────
  void addPhotoPath(int index, String path) {
    final v = verdicts[index];
    if (v.photoLocalPaths.length < 5) {
      v.photoLocalPaths.add(path);
    } else {
      showToast('Maximum 5 photos per item', isError: true);
    }
  }

  void removePhoto(int index, int photoIdx) {
    verdicts[index].photoLocalPaths.removeAt(photoIdx);
  }

  // ── Upload a Single Photo in Background ──────────────────────────────────
  Future<String?> uploadDamagePhoto({
    required String damageRecordId,
    required String filePath,
  }) async {
    final clientPhotoId = const Uuid().v4();
    final response = await _api.uploadMultipart(
      endPoint: damageRecordPhotosUrl(siteId, damageRecordId),
      filePath: filePath,
      clientPhotoId: clientPhotoId,
    );

    if (response.success && response.data != null) {
      final data = response.data;
      if (data is Map && data['photoId'] != null) {
        return data['photoId'].toString();
      }
    }
    return null;
  }

  // ── Summary Counts ───────────────────────────────────────────────────────
  int get okCount =>
      verdicts.where((v) => v.result.value == VerdictResult.ok).length;
  int get damagedCount =>
      verdicts.where((v) => v.result.value == VerdictResult.damaged).length;
  int get missingCount =>
      verdicts.where((v) => v.result.value == VerdictResult.missing).length;

  // ── Helper to build verdict payload matching backend DTO ───────────────────
  List<Map<String, dynamic>> _buildVerdictsPayload() {
    final verdictPayload = <Map<String, dynamic>>[];

    for (final v in verdicts) {
      final totalQty = v.totalQty;
      int okQty = totalQty;
      final damagedList = <Map<String, dynamic>>[];
      final missingMap = <String, dynamic>{'quantity': 0};

      if (v.result.value == VerdictResult.damaged) {
        final dmgQty = v.damagedQty.value > 0 ? v.damagedQty.value : 1;
        okQty = (totalQty - dmgQty).clamp(0, totalQty);
        damagedList.add({
          'quantity': dmgQty,
          'description': v.damageDescription.value,
          'clientDamageId': const Uuid().v4(),
        });
      } else if (v.result.value == VerdictResult.missing) {
        final missQty = v.missingQty.value > 0 ? v.missingQty.value : 1;
        okQty = (totalQty - missQty).clamp(0, totalQty);
        missingMap['quantity'] = missQty;
        if (v.missingNotes.value.isNotEmpty) {
          missingMap['notes'] = v.missingNotes.value;
        }
      }

      final String kindStr = v.item.kind == 'unit_product'
          ? 'unit'
          : v.item.kind;

      final entry = <String, dynamic>{
        'kind': kindStr,
        'ok': okQty,
        'damaged': damagedList,
        'missing': missingMap,
      };

      if (kindStr == 'unit' && v.item.units.isNotEmpty) {
        entry['unitId'] = v.item.units.first.id;
      } else if (kindStr == 'box' && v.item.boxes.isNotEmpty) {
        entry['boxId'] = v.item.boxes.first.id;
      } else {
        entry['productId'] = v.item.productId;
      }

      verdictPayload.add(entry);
    }

    return verdictPayload;
  }

  // ── Submit Site Verification (return-verification) ───────────────────────
  Future<void> submitSiteVerification() async {
    if (isSubmitting.value) return;
    isSubmitting.value = true;

    try {
      final body = {
        'idempotencyKey': siteId,
        'verdicts': _buildVerdictsPayload(),
      };

      final response = await _api.call(
        endPoint: siteReturnVerificationUrl(siteId),
        method: Method.post,
        body: body,
        isShowToast: true,
      );

      if (response.success) {
        showToast('Site verification submitted successfully!');
        Get.back(result: true);
      } else if (response.data is Map &&
          response.data['error'] == 'ConflictException') {
        _showConflictDialog();
      }
    } catch (e) {
      log('Error submitting site verification: $e');
      showToast('Failed to submit verification', isError: true);
    } finally {
      isSubmitting.value = false;
    }
  }

  // ── Submit Warehouse Verification (warehouse-verification) ───────────────
  Future<void> submitWarehouseVerification() async {
    if (isSubmitting.value) return;
    isSubmitting.value = true;

    try {
      final body = {
        'idempotencyKey': siteId,
        'verdicts': _buildVerdictsPayload(),
      };

      final response = await _api.call(
        endPoint: siteWarehouseVerificationUrl(siteId),
        method: Method.post,
        body: body,
        isShowToast: true,
      );

      if (response.success) {
        final data = response.data;
        if (data is Map && data['siteCompleted'] == true) {
          showToast('Warehouse verification complete — site closed!');
        } else {
          showToast('Warehouse verification submitted successfully!');
        }
        Get.back(result: true);
      } else if (response.data is Map &&
          response.data['error'] == 'ConflictException') {
        _showConflictDialog();
      }
    } catch (e) {
      log('Error submitting warehouse verification: $e');
      showToast('Failed to submit verification', isError: true);
    } finally {
      isSubmitting.value = false;
    }
  }

  // ── 409 Conflict Dialog ──────────────────────────────────────────────────
  void _showConflictDialog() {
    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: Color(0xFFFEE2E2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: Color(0xFFDC2626),
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Action Not Allowed',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'This action is not allowed at the current rental stage. '
                'The rental may have advanced to a different stage.',
                style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () => Get.back(),
                  child: const Text(
                    'Got It',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
