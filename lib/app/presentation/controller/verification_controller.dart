import 'dart:developer';
import 'package:flutter/material.dart';

import 'package:get/get.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/dialog/app_snackbar.dart';
import '../../data/models/rental_workspace_model.dart';
import '../../data/models/scan_result_model.dart';
import '../../data/services/api.dart';
import '../../data/services/urls.dart';
import '../../../../shared/utils/fan.dart';
import 'rentals_controller.dart';
import 'sites_controller.dart';

// ── Verdict Types ──────────────────────────────────────────────────────────────
enum VerdictResult { ok, damaged, missing }

// ── Per-item Verdict State ─────────────────────────────────────────────────────
// ── Box Content Verdict State ──────────────────────────────────────────────────
class BoxContentVerdict {
  final RentalBoxContent content;
  final Rx<VerdictResult?> result; // null = Follows box verdict
  final RxInt okQty;
  final RxInt damagedQty;
  final RxString damageDescription;
  final RxInt missingQty;
  final RxList<String> photoLocalPaths;

  BoxContentVerdict({required this.content})
    : result = Rx<VerdictResult?>(null),
      okQty = (content.quantity > 0 ? content.quantity : 1).obs,
      damagedQty = (content.quantity > 0 ? content.quantity : 1).obs,
      damageDescription = ''.obs,
      missingQty = (content.quantity > 0 ? content.quantity : 1).obs,
      photoLocalPaths = <String>[].obs;

  bool get isOverridden => result.value != null;
}

// ── Per-item Verdict State ─────────────────────────────────────────────────────
class ItemVerdict {
  final RentalAtSiteItem item;
  final bool isIssue;
  final RentalIssueItem? issue;
  bool isAlreadyVerified;
  final Rx<VerdictResult?> serverResult;
  final RxBool isModifiedByUser;
  final Rx<VerdictResult?> result;
  final RxInt okQty;
  final RxInt damagedQty;
  final RxString damageDescription;
  final RxInt missingQty;
  final RxString missingNotes;
  final RxList<String> photoLocalPaths; // local file paths picked by user
  final RxList<String> uploadedPhotoIds; // server photoIds after upload
  final RxBool isExpanded;
  final RxBool showIssueDetails;
  final RxList<BoxContentVerdict> boxContentVerdicts;
  final RxBool showContents;

  ItemVerdict({
    required this.item,
    this.isIssue = false,
    this.issue,
    this.isAlreadyVerified = false,
    VerdictResult? initialResult,
  })  : serverResult = Rx<VerdictResult?>(
          isAlreadyVerified ? (initialResult ?? VerdictResult.ok) : null,
        ),
        result = Rx<VerdictResult?>(
          initialResult ?? (isAlreadyVerified ? VerdictResult.ok : null),
        ),
        isModifiedByUser = false.obs,
        okQty = ((initialResult == VerdictResult.ok ||
                    (initialResult == null && isAlreadyVerified))
                ? item.effectiveTotalQuantity
                : 0)
            .obs,
        damagedQty = (initialResult == VerdictResult.damaged
                ? (issue?.quantity ?? item.effectiveTotalQuantity)
                : 0)
            .obs,
        damageDescription = (issue?.damageDescription ?? '').obs,
        missingQty = (initialResult == VerdictResult.missing
                ? (issue?.quantity ?? item.effectiveTotalQuantity)
                : 0)
            .obs,
        missingNotes = (issue?.damageDescription ?? '').obs,
        photoLocalPaths = <String>[].obs,
        uploadedPhotoIds = <String>[].obs,
        isExpanded = false.obs,
        showIssueDetails = false.obs,
        boxContentVerdicts = item.contents
            .map((c) => BoxContentVerdict(content: c))
            .toList()
            .obs,
        showContents = false.obs;

  int get totalQty => item.effectiveTotalQuantity;

  int get overrideCount =>
      boxContentVerdicts.where((c) => c.isOverridden).length;

  String get displayNameWithCode => item.displayNameWithCode;
  String get displayCode => item.displayCode;

  String get sanitizedId {
    final rawKind = item.kind;
    final kindStr = rawKind == 'unit_product' ? 'unit' : rawKind;
    if (kindStr == 'unit') {
      final uId = (item.unitId != null && item.unitId!.isNotEmpty)
          ? item.unitId!
          : (item.units.isNotEmpty ? item.units.first.id : '');
      return uId.isNotEmpty ? uId : item.productId;
    } else if (kindStr == 'box') {
      return (item.boxUnitId != null && item.boxUnitId!.isNotEmpty)
          ? item.boxUnitId!
          : (item.boxes.isNotEmpty ? item.boxes.first.id : item.productId);
    }
    return item.productId;
  }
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
  final RxList<ItemVerdict> issueVerdicts = <ItemVerdict>[].obs;

  // ── Search & Scan Filtering ────────────────────────────────────────────────
  final searchCtrl = TextEditingController();
  final RxString searchQuery = ''.obs;
  final RxString highlightedItemId = ''.obs;
  final RxString statusFilter =
      'pending'.obs; // 'all', 'pending', 'ok', 'damaged', 'missing'

  List<ItemVerdict> get filteredVerdicts {
    final list = verdicts.where((v) {
      if (searchQuery.value.trim().isNotEmpty) {
        final q = searchQuery.value.trim().toLowerCase();
        final nameMatch = v.item.name.toLowerCase().contains(q);
        final codeMatch = v.item.code.toLowerCase().contains(q);
        final unitCodeMatch = (v.item.unitCode ?? '').toLowerCase().contains(q);
        final unitMatch = v.item.units.any(
          (u) =>
              u.code.toLowerCase().contains(q) ||
              u.id.toLowerCase().contains(q),
        );
        final boxMatch = v.item.boxes.any(
          (b) =>
              b.code.toLowerCase().contains(q) ||
              b.id.toLowerCase().contains(q),
        );
        final contentMatch = v.item.contents.any(
          (c) =>
              c.name.toLowerCase().contains(q) ||
              c.code.toLowerCase().contains(q) ||
              (c.unitCode ?? '').toLowerCase().contains(q),
        );
        if (!nameMatch &&
            !codeMatch &&
            !unitCodeMatch &&
            !unitMatch &&
            !boxMatch &&
            !contentMatch) {
          return false;
        }
      }

      if (statusFilter.value == 'pending') {
        return v.serverResult.value == null;
      } else if (statusFilter.value == 'ok') {
        return v.serverResult.value == VerdictResult.ok;
      } else if (statusFilter.value == 'damaged') {
        return v.serverResult.value == VerdictResult.damaged;
      } else if (statusFilter.value == 'missing') {
        return v.serverResult.value == VerdictResult.missing;
      }
      return true;
    }).toList();

    // Sort: Scanned item at top, pending items next, verified items at bottom
    list.sort((a, b) {
      final aHighlighted =
          (highlightedItemId.value.isNotEmpty &&
              highlightedItemId.value == a.sanitizedId)
          ? 0
          : 1;
      final bHighlighted =
          (highlightedItemId.value.isNotEmpty &&
              highlightedItemId.value == b.sanitizedId)
          ? 0
          : 1;
      if (aHighlighted != bHighlighted) {
        return aHighlighted.compareTo(bHighlighted);
      }
      final aPending = a.serverResult.value == null ? 0 : 1;
      final bPending = b.serverResult.value == null ? 0 : 1;
      return aPending.compareTo(bPending);
    });

    return list;
  }

  List<ItemVerdict> get filteredIssueVerdicts {
    final list = issueVerdicts.where((v) {
      if (searchQuery.value.trim().isNotEmpty) {
        final q = searchQuery.value.trim().toLowerCase();
        final nameMatch = v.item.name.toLowerCase().contains(q);
        final codeMatch = v.item.code.toLowerCase().contains(q);
        final unitCodeMatch = (v.item.unitCode ?? '').toLowerCase().contains(q);
        if (!nameMatch && !codeMatch && !unitCodeMatch) {
          return false;
        }
      }

      if (statusFilter.value == 'pending') {
        return v.serverResult.value == null;
      } else if (statusFilter.value == 'ok') {
        return v.serverResult.value == VerdictResult.ok;
      } else if (statusFilter.value == 'damaged') {
        return v.serverResult.value == VerdictResult.damaged;
      } else if (statusFilter.value == 'missing') {
        return v.serverResult.value == VerdictResult.missing;
      }
      return true;
    }).toList();

    list.sort((a, b) {
      final aHighlighted =
          (highlightedItemId.value.isNotEmpty &&
              highlightedItemId.value == a.sanitizedId)
          ? 0
          : 1;
      final bHighlighted =
          (highlightedItemId.value.isNotEmpty &&
              highlightedItemId.value == b.sanitizedId)
          ? 0
          : 1;
      if (aHighlighted != bHighlighted) {
        return aHighlighted.compareTo(bHighlighted);
      }
      final aPending = a.result.value == null ? 0 : 1;
      final bPending = b.result.value == null ? 0 : 1;
      return aPending.compareTo(bPending);
    });

    return list;
  }

  ItemVerdict? findItemByCode(String code) {
    final clean = code.trim().toLowerCase();
    if (clean.isEmpty) return null;

    final upper = code.trim().toUpperCase();
    String rawUnit = '';
    if (upper.startsWith('RTK:U:')) {
      rawUnit = code.trim().substring(6).trim().toLowerCase();
    } else if (upper.startsWith('RTK:UID:')) {
      rawUnit = code.trim().substring(8).trim().toLowerCase();
    }

    bool matches(ItemVerdict v) {
      if (rawUnit.isNotEmpty) {
        if ((v.item.unitCode ?? '').toLowerCase() == rawUnit) return true;
        if ((v.issue?.unitCode ?? '').toLowerCase() == rawUnit) return true;
        if (v.item.units.any(
          (u) =>
              u.code.toLowerCase() == rawUnit || u.id.toLowerCase() == rawUnit,
        )) {
          return true;
        }
        if (v.item.contents.any(
          (c) =>
              (c.unitCode ?? '').toLowerCase() == rawUnit ||
              (c.boxUnitId ?? '').toLowerCase() == rawUnit,
        )) {
          return true;
        }
        return false;
      }

      return v.item.code.toLowerCase() == clean ||
          (v.item.unitCode != null &&
              v.item.unitCode!.toLowerCase() == clean) ||
          v.item.units.any(
            (u) => u.code.toLowerCase() == clean || u.id.toLowerCase() == clean,
          ) ||
          v.item.boxes.any(
            (b) => b.code.toLowerCase() == clean || b.id.toLowerCase() == clean,
          ) ||
          v.item.productId.toLowerCase() == clean ||
          v.item.name.toLowerCase() == clean ||
          v.item.contents.any(
            (c) =>
                (c.unitCode != null && c.unitCode!.toLowerCase() == clean) ||
                (c.boxUnitId != null && c.boxUnitId!.toLowerCase() == clean) ||
                c.code.toLowerCase() == clean ||
                (c.productId != null && c.productId!.toLowerCase() == clean) ||
                c.name.toLowerCase() == clean,
          );
    }

    // 1. Search in main verdicts
    for (final v in verdicts) {
      if (matches(v)) return v;
    }

    // 2. Search in issue verdicts
    for (final v in issueVerdicts) {
      if (matches(v)) return v;
    }
    return null;
  }

  ItemVerdict? findItemByScanResult(ScanResultModel scanResult) {
    final unit = scanResult.unit;
    final product = scanResult.product;

    final uId = unit?.id.trim().toLowerCase() ?? '';
    final uCode = unit?.unitCode.trim().toLowerCase() ?? '';

    final pId = product?.id.trim().toLowerCase() ?? '';
    final pCode = product?.productCode.trim().toLowerCase() ?? '';
    final pName = product?.name.trim().toLowerCase() ?? '';

    final isBoxScan = scanResult.isBox;
    final isUnitScan = !isBoxScan && (scanResult.isUnit || unit != null);

    bool matchesVerdict(ItemVerdict v) {
      final item = v.item;
      final issue = v.issue;

      // 1. Box match
      if (isBoxScan) {
        if (uId.isNotEmpty && item.boxUnitId?.toLowerCase() == uId) return true;
        if (item.boxes.any(
          (b) =>
              (uId.isNotEmpty && b.id.toLowerCase() == uId) ||
              (uCode.isNotEmpty && b.code.toLowerCase() == uCode),
        )) {
          return true;
        }
        if (pId.isNotEmpty && item.productId.toLowerCase() == pId) return true;
        if (pCode.isNotEmpty && item.code.toLowerCase() == pCode) return true;
        return false;
      }

      // 2. Unit match
      if (isUnitScan) {
        if (uId.isNotEmpty) {
          if (item.unitId?.toLowerCase() == uId) return true;
          if (issue?.unitId?.toLowerCase() == uId) return true;
          if (item.boxUnitId?.toLowerCase() == uId) return true;
          if (item.units.any((u) => u.id.toLowerCase() == uId)) return true;
          if (item.boxes.any((b) => b.id.toLowerCase() == uId)) return true;
          if (item.contents.any(
            (c) =>
                (c.boxUnitId ?? '').toLowerCase() == uId ||
                c.boxContentId.toLowerCase() == uId,
          )) {
            return true;
          }
        }
        if (uCode.isNotEmpty) {
          if (item.unitCode?.toLowerCase() == uCode) return true;
          if (issue?.unitCode?.toLowerCase() == uCode) return true;
          if (item.units.any((u) => u.code.toLowerCase() == uCode)) return true;
          if (item.contents.any(
            (c) => (c.unitCode ?? '').toLowerCase() == uCode,
          )) {
            return true;
          }
        }
        // Unit scan should NOT fall through to general product matching!
        return false;
      }

      // 3. Product match (bulk/non-serialized items)
      if (pId.isNotEmpty) {
        if (item.productId.toLowerCase() == pId) return true;
        if (issue?.productId.toLowerCase() == pId) return true;
        if (item.contents.any(
          (c) => (c.productId ?? '').toLowerCase() == pId,
        )) {
          return true;
        }
      }
      if (pCode.isNotEmpty) {
        if (item.code.toLowerCase() == pCode) return true;
        if (issue?.productCode.toLowerCase() == pCode) return true;
        if (item.contents.any((c) => c.code.toLowerCase() == pCode)) {
          return true;
        }
      }

      // 4. Product name match
      if (pName.isNotEmpty && item.name.toLowerCase() == pName) return true;

      return false;
    }

    for (final v in issueVerdicts) {
      if (matchesVerdict(v)) return v;
    }
    for (final v in verdicts) {
      if (matchesVerdict(v)) return v;
    }

    return null;
  }

  // ── Scan Logic (Resolves backend payload like Rental Load-Out) ──────────────
  final RxBool isScanning = false.obs;
  ScanResultModel? lastScanResult;

  Future<ItemVerdict?> handleScan(String rawPayload) async {
    final clean = rawPayload.trim();
    if (clean.isEmpty || isScanning.value) return null;

    // 1. Direct local code check first (for standard barcodes or typed codes)
    final directMatch = findItemByCode(clean);
    if (directMatch != null) {
      lastScanResult = null;
      highlightedItemId.value = directMatch.sanitizedId;
      vibrateFnSound();
      return directMatch;
    }

    // 2. Call backend scan/resolve API (identical to Rental Load-Out)
    isScanning.value = true;
    try {
      final response = await _api.call(
        endPoint: scanResolveUrl,
        method: Method.post,
        body: {'payload': clean},
        isShowToast: false,
      );

      if (response.success && response.data != null) {
        log('📦 Verification Scan Response: ${response.data}');
        final result = ScanResultModel.fromJson(response.data);
        if (result.isValid) {
          lastScanResult = result;
          final resolvedMatch = findItemByScanResult(result);
          if (resolvedMatch != null) {
            highlightedItemId.value = resolvedMatch.sanitizedId;
            vibrateFnSound();
            return resolvedMatch;
          } else {
            // Item exists in catalog/tenant, but is not part of this site's rental
            final itemName =
                result.product?.name ??
                result.unit?.unitCode ??
                result.product?.productCode ??
                'Item';
            final itemCode =
                result.unit?.unitCode ??
                result.product?.productCode ??
                '';
            final displayItem = (itemCode.isNotEmpty && !itemName.contains(itemCode))
                ? '$itemName ($itemCode)'
                : itemName;
            showToast(
              'Scanned item "$displayItem" is not in this site\'s rental list.',
              isError: true,
            );
            return null;
          }
        }
      }

      showToast('Unrecognized code: $clean', isError: true);
      return null;
    } catch (e) {
      log('Verification scan resolve error: $e');
      showToast('Error resolving scanned item: $e', isError: true);
      return null;
    } finally {
      isScanning.value = false;
    }
  }

  void clearSearch() {
    searchCtrl.clear();
    searchQuery.value = '';
    highlightedItemId.value = '';
  }

  // ── State ──────────────────────────────────────────────────────────────────
  final RxBool isLoading = true.obs;
  final RxBool isSubmitting = false.obs;
  final RxBool isUploadingPhoto = false.obs;

  @override
  void onInit() {
    super.onInit();
    statusFilter.value = 'pending';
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

        final itemsToVerify = verificationType == 'warehouse'
            ? (ws.inTransit.isNotEmpty ? ws.inTransit : ws.atSite)
            : ws.atSite;

        final issuesToVerify = ws.issuesList;

        _buildVerdicts(itemsToVerify, issuesToVerify, ws.rentalItems);
      }
    } catch (e) {
      log('Error fetching workspace: $e');
      showToast('Failed to load workspace', isError: true);
    } finally {
      isLoading.value = false;
    }
  }

  void _buildVerdicts(
    List<RentalAtSiteItem> items,
    List<RentalIssueItem> issues,
    List<RentalAtSiteItem> allRentalItems,
  ) {
    issueVerdicts.assignAll(
      issues.map((issue) {
        final isMissing = issue.issueKind.toLowerCase() == 'missing';
        final initialVerdict =
            isMissing ? VerdictResult.missing : VerdictResult.damaged;
        return ItemVerdict(
          item: issue.toAtSiteItem(),
          isIssue: true,
          issue: issue,
          isAlreadyVerified: true,
          initialResult: initialVerdict,
        );
      }).toList(),
    );

    final adjustedItems = <RentalAtSiteItem>[];
    for (final item in items) {
      int issueQtyForItem = 0;
      for (final issue in issues) {
        final isSameProduct =
            (issue.productId.isNotEmpty && issue.productId == item.productId) ||
            (issue.unitId != null &&
                issue.unitId!.isNotEmpty &&
                issue.unitId == item.unitId);
        if (isSameProduct) {
          issueQtyForItem += issue.quantity;
        }
      }

      final remainingQty = item.quantity - issueQtyForItem;
      if (remainingQty > 0) {
        adjustedItems.add(item.copyWithQuantity(remainingQty));
      }
    }

    final newVerdicts = <ItemVerdict>[];

    // 1. Pending items (from active items at site / in transit)
    for (final item in adjustedItems) {
      newVerdicts.add(ItemVerdict(item: item));
    }

    // 2. Already verified OK items (from allRentalItems minus active items minus issues)
    bool itemMatches(RentalAtSiteItem r, dynamic other) {
      final String oProductId;
      final String? oUnitId;
      final String? oBoxUnitId;
      final String? oUnitCode;
      final String oCode;

      if (other is RentalAtSiteItem) {
        oProductId = other.productId;
        oUnitId = other.unitId;
        oBoxUnitId = other.boxUnitId;
        oUnitCode = other.effectiveUnitCode;
        oCode = other.code;
      } else if (other is RentalIssueItem) {
        oProductId = other.productId;
        oUnitId = other.unitId;
        oBoxUnitId = null;
        oUnitCode = other.unitCode;
        oCode = other.productCode;
      } else {
        return false;
      }

      if (r.unitId != null &&
          r.unitId!.isNotEmpty &&
          oUnitId != null &&
          oUnitId.isNotEmpty) {
        return r.unitId == oUnitId;
      }
      final rUCode = r.effectiveUnitCode;
      if (rUCode != null &&
          rUCode.isNotEmpty &&
          oUnitCode != null &&
          oUnitCode.isNotEmpty) {
        return rUCode.toLowerCase() == oUnitCode.toLowerCase();
      }
      if (r.boxUnitId != null &&
          r.boxUnitId!.isNotEmpty &&
          oBoxUnitId != null &&
          oBoxUnitId.isNotEmpty) {
        return r.boxUnitId == oBoxUnitId;
      }
      if (r.productId.isNotEmpty && oProductId.isNotEmpty) {
        return r.productId == oProductId;
      }
      if (r.code.isNotEmpty && oCode.isNotEmpty) {
        return r.code.toLowerCase() == oCode.toLowerCase();
      }
      return false;
    }

    if (allRentalItems.isNotEmpty) {
      for (final r in allRentalItems) {
        int activeQty = 0;
        for (final a in items) {
          if (itemMatches(r, a)) {
            activeQty += a.quantity;
          }
        }
        int issueQty = 0;
        for (final i in issues) {
          if (itemMatches(r, i)) {
            issueQty += i.quantity;
          }
        }
        final alreadyOkQty = r.quantity - (activeQty + issueQty);
        if (alreadyOkQty > 0) {
          newVerdicts.add(
            ItemVerdict(
              item: r.copyWithQuantity(alreadyOkQty),
              isAlreadyVerified: true,
            ),
          );
        }
      }
    }

    verdicts.assignAll(newVerdicts);
  }

  // ── Set Verdict ──────────────────────────────────────────────────────────
  void setVerdict(
    dynamic target,
    VerdictResult result, {
    bool isIssue = false,
  }) {
    ItemVerdict? v;
    if (target is ItemVerdict) {
      v = target;
    } else if (target is int) {
      final list = isIssue ? issueVerdicts : verdicts;
      if (target >= 0 && target < list.length) {
        v = list[target];
      }
    }
    if (v == null) return;

    if (v.serverResult.value != null && v.serverResult.value == result) {
      // It is already committed as this result on the server
      if (v.result.value != result) {
        v.result.value = result;
        v.isExpanded.value = false;
        v.isModifiedByUser.value = false;
      }
      return;
    }

    if (v.result.value == result) {
      // Toggle off / back to server committed state
      v.result.value = v.serverResult.value;
      v.okQty.value = v.serverResult.value == VerdictResult.ok ? v.totalQty : 0;
      v.damagedQty.value = v.serverResult.value == VerdictResult.damaged ? v.totalQty : 0;
      v.missingQty.value = v.serverResult.value == VerdictResult.missing ? v.totalQty : 0;
      v.damageDescription.value = '';
      v.missingNotes.value = '';
      v.isExpanded.value = false;
      v.isModifiedByUser.value = false;
    } else {
      v.result.value = result;
      v.isModifiedByUser.value = (result != v.serverResult.value);

      if (result == VerdictResult.ok) {
        v.okQty.value = v.totalQty;
        v.damagedQty.value = 0;
        v.damageDescription.value = '';
        v.missingQty.value = 0;
        v.missingNotes.value = '';
        v.isExpanded.value = v.totalQty > 1 && v.serverResult.value != VerdictResult.ok;
      } else {
        v.isExpanded.value = true;
        if (result == VerdictResult.damaged) {
          v.damagedQty.value = v.totalQty;
          v.okQty.value = 0;
          v.missingQty.value = 0;
        } else if (result == VerdictResult.missing) {
          v.missingQty.value = v.totalQty;
          v.okQty.value = 0;
          v.damagedQty.value = 0;
        }
      }
    }
    verdicts.refresh();
    issueVerdicts.refresh();
    vibrateFn();
  }

  // ── Photo Management ─────────────────────────────────────────────────────
  void addPhotoPath(int index, String path, {bool isIssue = false}) {
    final list = isIssue ? issueVerdicts : verdicts;
    if (index >= 0 && index < list.length) {
      final v = list[index];
      if (v.photoLocalPaths.length < 5) {
        v.photoLocalPaths.add(path);
      } else {
        showToast('Maximum 5 photos per item', isError: true);
      }
    }
  }

  void removePhoto(int index, int photoIdx, {bool isIssue = false}) {
    final list = isIssue ? issueVerdicts : verdicts;
    if (index >= 0 && index < list.length) {
      list[index].photoLocalPaths.removeAt(photoIdx);
    }
  }

  // ── Upload a Single Photo in Background ──────────────────────────────────
  Future<String?> uploadDamagePhoto({
    required String damageRecordId,
    required String filePath,
  }) async {
    final clientEvidenceId = const Uuid().v4();
    final response = await _api.uploadMultipart(
      endPoint: damageRecordPhotosUrl(siteId, damageRecordId),
      filePath: filePath,
      clientEvidenceId: clientEvidenceId,
    );

    if (response.success && response.data != null) {
      final data = response.data;
      if (data is Map) {
        return (data['evidenceId'] ?? data['photoId'] ?? data['id'])
            ?.toString();
      }
    }
    return null;
  }

  // ── Summary Counts ───────────────────────────────────────────────────────
  int get okCount =>
      verdicts.where((v) => v.serverResult.value == VerdictResult.ok).length +
      issueVerdicts.where((v) => v.serverResult.value == VerdictResult.ok).length;
  int get damagedCount =>
      verdicts.where((v) => v.serverResult.value == VerdictResult.damaged).length +
      issueVerdicts
          .where((v) => v.serverResult.value == VerdictResult.damaged)
          .length;
  int get missingCount =>
      verdicts.where((v) => v.serverResult.value == VerdictResult.missing).length +
      issueVerdicts
          .where((v) => v.serverResult.value == VerdictResult.missing)
          .length;
  int get pendingCount =>
      verdicts.where((v) => v.serverResult.value == null).length +
      issueVerdicts.where((v) => v.serverResult.value == null).length;
  int get totalItemCount => verdicts.length + issueVerdicts.length;
  bool get isAllVerified => pendingCount == 0 && totalItemCount > 0;
  int get verifiedCount => okCount + damagedCount + missingCount;

  int get newlyVerifiedCount =>
      verdicts.where((v) => v.result.value != v.serverResult.value).length +
      issueVerdicts.where((v) => v.result.value != v.serverResult.value).length;

  int get sessionOkCount =>
      verdicts
          .where((v) => v.result.value == VerdictResult.ok && v.serverResult.value != VerdictResult.ok)
          .length +
      issueVerdicts
          .where((v) => v.result.value == VerdictResult.ok && v.serverResult.value != VerdictResult.ok)
          .length;

  int get sessionDamagedCount =>
      verdicts
          .where((v) => v.result.value == VerdictResult.damaged && v.serverResult.value != VerdictResult.damaged)
          .length +
      issueVerdicts
          .where((v) => v.result.value == VerdictResult.damaged && v.serverResult.value != VerdictResult.damaged)
          .length;

  int get sessionMissingCount =>
      verdicts
          .where((v) => v.result.value == VerdictResult.missing && v.serverResult.value != VerdictResult.missing)
          .length +
      issueVerdicts
          .where((v) => v.result.value == VerdictResult.missing && v.serverResult.value != VerdictResult.missing)
          .length;

  bool get hasUnsavedProgress => newlyVerifiedCount > 0;

  int get totalPiecesCount {
    int total = 0;
    for (final v in filteredVerdicts) {
      final item = v.item;
      if (item.kind == 'box') {
        int contentsCount = 0;
        for (final c in item.contents) {
          contentsCount += c.quantity > 0 ? c.quantity : 1;
        }
        total += (item.quantity > 0 ? item.quantity : 1) + contentsCount;
      } else if (item.kind == 'unit' || item.kind == 'unit_product') {
        total += item.units.isNotEmpty ? item.units.length : item.quantity;
      } else {
        total += item.quantity;
      }
    }
    return total;
  }

  // ── Helper to build lines payload matching OpenAPI return-verification spec ──
  List<Map<String, dynamic>> buildSingleVerdictLinesPayload(ItemVerdict v) {
    final lines = <Map<String, dynamic>>[];
    if (v.result.value == null) return lines;

    final totalQty = v.totalQty;
    final rawKind = v.item.kind;
    final String kindStr = rawKind == 'unit_product' ? 'unit' : rawKind;

    final String targetId;
    final String idKey;
    if (kindStr == 'unit') {
      final uId = (v.item.unitId != null && v.item.unitId!.isNotEmpty)
          ? v.item.unitId!
          : (v.item.units.isNotEmpty ? v.item.units.first.id : '');
      targetId = uId.isNotEmpty ? uId : v.item.productId;
      idKey = 'unitId';
    } else if (kindStr == 'box') {
      final bId = (v.item.boxUnitId != null && v.item.boxUnitId!.isNotEmpty)
          ? v.item.boxUnitId!
          : (v.item.boxes.isNotEmpty
                ? v.item.boxes.first.id
                : v.item.productId);
      targetId = bId;
      idKey = 'boxUnitId';
    } else {
      targetId = v.item.productId;
      idKey = 'productId';
    }

    final String sanitizedId =
        targetId.isNotEmpty ? targetId : const Uuid().v4();

    final contentExceptions = <Map<String, dynamic>>[];
    if (kindStr == 'box' && v.boxContentVerdicts.isNotEmpty) {
      for (final cv in v.boxContentVerdicts) {
        if (cv.result.value != null) {
          final String cvVerdictStr;
          switch (cv.result.value!) {
            case VerdictResult.ok:
              cvVerdictStr = 'okay';
              break;
            case VerdictResult.damaged:
              cvVerdictStr = 'damaged';
              break;
            case VerdictResult.missing:
              cvVerdictStr = 'missing';
              break;
          }
          final exceptionMap = <String, dynamic>{
            'boxContentId': cv.content.boxContentId,
            'verdict': cvVerdictStr,
            'quantity': cv.content.quantity,
          };
          if (cv.result.value == VerdictResult.damaged &&
              cv.damageDescription.value.trim().isNotEmpty) {
            exceptionMap['damage'] = {
              'description': cv.damageDescription.value.trim(),
            };
          }
          contentExceptions.add(exceptionMap);
        }
      }
    }

    final currentRes = v.result.value!;
    final uniqueClientLineId = 'vfy-${const Uuid().v4().substring(0, 8)}';

    if (currentRes == VerdictResult.ok) {
      final okQuantity = v.okQty.value > 0 ? v.okQty.value : totalQty;
      final lineMap = <String, dynamic>{
        'kind': kindStr,
        'clientLineId': uniqueClientLineId,
        idKey: sanitizedId,
        'quantity': okQuantity,
        'verdict': 'okay',
      };
      if (v.isIssue && v.issue != null && v.issue!.issueId.isNotEmpty) {
        lineMap['issueId'] = v.issue!.issueId;
      }
      if (kindStr == 'box') {
        lineMap['contentExceptions'] = contentExceptions;
      }
      lines.add(lineMap);
    } else if (currentRes == VerdictResult.damaged) {
      final dmgQty = v.damagedQty.value > 0 ? v.damagedQty.value : 1;
      final okQty = (totalQty - dmgQty).clamp(0, totalQty);
      final description = v.damageDescription.value.trim().isNotEmpty
          ? v.damageDescription.value.trim()
          : 'Damaged item reported during verification';

      if (okQty > 0) {
        final okLineMap = <String, dynamic>{
          'kind': kindStr,
          'clientLineId': 'vfy-${const Uuid().v4().substring(0, 8)}',
          idKey: sanitizedId,
          'quantity': okQty,
          'verdict': 'okay',
        };
        if (v.isIssue && v.issue != null && v.issue!.issueId.isNotEmpty) {
          okLineMap['issueId'] = v.issue!.issueId;
        }
        if (kindStr == 'box') {
          okLineMap['contentExceptions'] = contentExceptions;
        }
        lines.add(okLineMap);
      }

      final dmgLineMap = <String, dynamic>{
        'kind': kindStr,
        'clientLineId': 'vfy-${const Uuid().v4().substring(0, 8)}',
        idKey: sanitizedId,
        'quantity': dmgQty,
        'verdict': 'damaged',
        'damage': {'description': description},
      };
      if (v.isIssue && v.issue != null && v.issue!.issueId.isNotEmpty) {
        dmgLineMap['issueId'] = v.issue!.issueId;
      }
      if (kindStr == 'box') {
        dmgLineMap['contentExceptions'] = contentExceptions;
      }
      lines.add(dmgLineMap);
    } else if (currentRes == VerdictResult.missing) {
      final missQty = v.missingQty.value > 0 ? v.missingQty.value : 1;
      final okQty = (totalQty - missQty).clamp(0, totalQty);

      if (okQty > 0) {
        final okLineMap = <String, dynamic>{
          'kind': kindStr,
          'clientLineId': 'vfy-${const Uuid().v4().substring(0, 8)}',
          idKey: sanitizedId,
          'quantity': okQty,
          'verdict': 'okay',
        };
        if (v.isIssue && v.issue != null && v.issue!.issueId.isNotEmpty) {
          okLineMap['issueId'] = v.issue!.issueId;
        }
        if (kindStr == 'box') {
          okLineMap['contentExceptions'] = contentExceptions;
        }
        lines.add(okLineMap);
      }

      final missLineMap = <String, dynamic>{
        'kind': kindStr,
        'clientLineId': 'vfy-${const Uuid().v4().substring(0, 8)}',
        idKey: sanitizedId,
        'quantity': missQty,
        'verdict': 'missing',
      };
      if (v.isIssue && v.issue != null && v.issue!.issueId.isNotEmpty) {
        missLineMap['issueId'] = v.issue!.issueId;
      }
      if (kindStr == 'box') {
        missLineMap['contentExceptions'] = contentExceptions;
      }
      lines.add(missLineMap);
    }

    return lines;
  }

  List<Map<String, dynamic>> _buildVerdictsLinesPayload() {
    final lines = <Map<String, dynamic>>[];
    final allVerdicts = [...issueVerdicts, ...verdicts];

    for (final v in allVerdicts) {
      if (v.isAlreadyVerified && !v.isModifiedByUser.value) continue;
      lines.addAll(buildSingleVerdictLinesPayload(v));
    }

    return lines;
  }

  // ── Immediate Single Item Verification ───────────────────────────────────
  Future<bool> verifySingleItem({
    required ItemVerdict verdict,
    required VerdictResult result,
    int? okQty,
    int? damagedQty,
    String? damageDescription,
    int? missingQty,
    List<String>? photoPaths,
  }) async {
    if (isSubmitting.value) return false;

    // Validate damage description for damaged items
    if (result == VerdictResult.damaged) {
      final desc = (damageDescription ?? verdict.damageDescription.value).trim();
      if (desc.isEmpty) {
        showToast(
          'Please enter a damage description for ${verdict.displayNameWithCode}.',
          isError: true,
        );
        return false;
      }
    }

    // Save previous state for rollback on error
    final prevResult = verdict.result.value;
    final prevServerResult = verdict.serverResult.value;
    final prevOkQty = verdict.okQty.value;
    final prevDamagedQty = verdict.damagedQty.value;
    final prevMissingQty = verdict.missingQty.value;
    final prevDesc = verdict.damageDescription.value;
    final prevIsAlreadyVerified = verdict.isAlreadyVerified;
    final prevIsModified = verdict.isModifiedByUser.value;

    // Apply new verdict values
    verdict.result.value = result;
    if (result == VerdictResult.ok) {
      verdict.okQty.value = okQty ?? verdict.totalQty;
      verdict.damagedQty.value = 0;
      verdict.missingQty.value = 0;
      verdict.damageDescription.value = '';
    } else if (result == VerdictResult.damaged) {
      verdict.damagedQty.value = damagedQty ?? verdict.totalQty;
      verdict.okQty.value = (verdict.totalQty - verdict.damagedQty.value).clamp(0, verdict.totalQty);
      verdict.damageDescription.value = damageDescription ?? verdict.damageDescription.value;
      if (photoPaths != null && photoPaths.isNotEmpty) {
        verdict.photoLocalPaths.assignAll(photoPaths);
      }
    } else if (result == VerdictResult.missing) {
      verdict.missingQty.value = missingQty ?? verdict.totalQty;
      verdict.okQty.value = (verdict.totalQty - verdict.missingQty.value).clamp(0, verdict.totalQty);
      verdict.damageDescription.value = '';
    }

    final linesPayload = buildSingleVerdictLinesPayload(verdict);
    if (linesPayload.isEmpty) {
      showToast('Could not build verification line.', isError: true);
      return false;
    }

    isSubmitting.value = true;
    try {
      final body = {
        'idempotencyKey': const Uuid().v4(),
        'lines': linesPayload,
      };

      final endPoint = verificationType == 'warehouse'
          ? siteWarehouseVerificationUrl(siteId)
          : siteReturnVerificationUrl(siteId);

      log('📤 Submitting immediate item verification: $body to $endPoint');

      final response = await _api.call(
        endPoint: endPoint,
        method: Method.post,
        body: body,
        isShowToast: false,
      );

      if (response.success) {
        await _uploadPendingPhotosForResults(response.data);

        final itemName = verdict.displayNameWithCode;
        final statusStr = result == VerdictResult.ok
            ? 'OK'
            : (result == VerdictResult.damaged ? 'Damaged' : 'Missing');

        if (response.data is Map && response.data['workspace'] != null) {
          final wsData = response.data['workspace'];
          final ws = RentalWorkspaceModel.fromJson(
            wsData is Map<String, dynamic>
                ? wsData
                : Map<String, dynamic>.from(wsData as Map),
          );
          workspace.value = ws;

          final itemsToVerify = verificationType == 'warehouse'
              ? (ws.inTransit.isNotEmpty ? ws.inTransit : ws.atSite)
              : ws.atSite;

          final issuesToVerify = ws.issuesList;

          _buildVerdicts(itemsToVerify, issuesToVerify, ws.rentalItems);
        } else {
          await fetchWorkspace();
        }

        verdicts.refresh();
        issueVerdicts.refresh();
        vibrateFn();

        showToast('Verified $itemName as $statusStr');

        if (verificationType == 'warehouse' &&
            response.data is Map &&
            response.data['siteCompleted'] == true) {
          showToast('Warehouse verification complete — site closed!');
        }

        if (Get.isRegistered<RentalsController>()) {
          Get.find<RentalsController>().fetchRentals(isRefresh: true);
        }
        if (Get.isRegistered<SitesController>()) {
          Get.find<SitesController>().fetchSites(isRefresh: true);
        }

        return true;
      } else if (response.data is Map &&
          response.data['error'] == 'ConflictException') {
        _showConflictDialog();
        // Rollback
        verdict.result.value = prevResult;
        verdict.serverResult.value = prevServerResult;
        verdict.okQty.value = prevOkQty;
        verdict.damagedQty.value = prevDamagedQty;
        verdict.missingQty.value = prevMissingQty;
        verdict.damageDescription.value = prevDesc;
        verdict.isAlreadyVerified = prevIsAlreadyVerified;
        verdict.isModifiedByUser.value = prevIsModified;
        verdicts.refresh();
        issueVerdicts.refresh();
        return false;
      } else {
        String msg = 'Failed to verify item.';
        if (response.data is Map && response.data['results'] is List) {
          final resultsList = response.data['results'] as List;
          if (resultsList.isNotEmpty && resultsList.first is Map) {
            final firstErr = resultsList.first['error'];
            if (firstErr is Map && firstErr['message'] != null) {
              msg = firstErr['message'].toString();
            }
          }
        } else if (response.message.isNotEmpty) {
          msg = response.message;
        }
        showToast(msg, isError: true);

        // If the API error response also returned updated workspace data, sync it so UI matches server reality
        if (response.data is Map && response.data['workspace'] != null) {
          try {
            final wsData = response.data['workspace'];
            final ws = RentalWorkspaceModel.fromJson(
              wsData is Map<String, dynamic>
                  ? wsData
                  : Map<String, dynamic>.from(wsData as Map),
            );
            workspace.value = ws;
            final itemsToVerify = verificationType == 'warehouse'
                ? (ws.inTransit.isNotEmpty ? ws.inTransit : ws.atSite)
                : ws.atSite;
            _buildVerdicts(itemsToVerify, ws.issuesList, ws.rentalItems);
            verdicts.refresh();
            issueVerdicts.refresh();
          } catch (e) {
            log('Error parsing workspace on error: $e');
          }
        } else {
          // Rollback
          verdict.result.value = prevResult;
          verdict.serverResult.value = prevServerResult;
          verdict.okQty.value = prevOkQty;
          verdict.damagedQty.value = prevDamagedQty;
          verdict.missingQty.value = prevMissingQty;
          verdict.damageDescription.value = prevDesc;
          verdict.isAlreadyVerified = prevIsAlreadyVerified;
          verdict.isModifiedByUser.value = prevIsModified;
          verdicts.refresh();
          issueVerdicts.refresh();
        }
        return false;
      }
    } catch (e) {
      log('Error submitting single item verification: $e');
      showToast('Error: $e', isError: true);
      // Rollback
      verdict.result.value = prevResult;
      verdict.serverResult.value = prevServerResult;
      verdict.okQty.value = prevOkQty;
      verdict.damagedQty.value = prevDamagedQty;
      verdict.missingQty.value = prevMissingQty;
      verdict.damageDescription.value = prevDesc;
      verdict.isAlreadyVerified = prevIsAlreadyVerified;
      verdict.isModifiedByUser.value = prevIsModified;
      verdicts.refresh();
      issueVerdicts.refresh();
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  // ── Helper to upload pending damage photos ──────────────────────────────
  Future<void> _uploadPendingPhotosForResults(dynamic responseData) async {
    if (responseData is! Map || responseData['results'] is! List) return;
    final results = responseData['results'] as List;

    final allVerdicts = [...verdicts, ...issueVerdicts];
    for (final res in results) {
      if (res is Map && res['kind'] == 'accepted') {
        final valMap = res['value'] is Map ? res['value'] as Map : null;
        final damageReportId =
            (res['damageReportId'] ??
                    valMap?['damageReportId'] ??
                    valMap?['damage']?['damageReportId'])
                ?.toString();

        if (damageReportId != null && damageReportId.isNotEmpty) {
          final clientLineId = res['clientLineId']?.toString() ?? '';

          ItemVerdict? matchingVerdict;
          if (clientLineId.isNotEmpty) {
            matchingVerdict = allVerdicts.firstWhereOrNull(
              (v) =>
                  clientLineId.contains(v.sanitizedId) &&
                  v.photoLocalPaths.isNotEmpty,
            );
          }
          matchingVerdict ??= allVerdicts.firstWhereOrNull(
            (v) => v.photoLocalPaths.isNotEmpty,
          );

          if (matchingVerdict != null &&
              matchingVerdict.photoLocalPaths.isNotEmpty) {
            final pathsToUpload = List<String>.from(
              matchingVerdict.photoLocalPaths,
            );
            matchingVerdict.photoLocalPaths.clear();

            for (final path in pathsToUpload) {
              log(
                '📸 Uploading damage photo ($path) for damageRecordId: $damageReportId',
              );
              final uploadedId = await uploadDamagePhoto(
                damageRecordId: damageReportId,
                filePath: path,
              );
              if (uploadedId != null) {
                matchingVerdict.uploadedPhotoIds.add(uploadedId);
                log('✅ Damage photo uploaded. Evidence ID: $uploadedId');
              } else {
                log('⚠️ Damage photo upload failed for path: $path');
              }
            }
          }
        }
      }
    }
  }

  // ── Submit Site Verification (return-verification) ───────────────────────
  Future<void> submitSiteVerification() async {
    if (isSubmitting.value) return;
    if (verdicts.isEmpty && issueVerdicts.isEmpty) {
      showToast('No items available for verification.');
      return;
    }

    final allVerdicts = [...issueVerdicts, ...verdicts];

    if (newlyVerifiedCount == 0) {
      showToast(
        'Please verify at least one item before submitting.',
        isError: true,
      );
      return;
    }


    // Validate damage description for damaged items
    for (final v in allVerdicts) {
      if (v.isAlreadyVerified && !v.isModifiedByUser.value) continue;
      if (v.result.value == VerdictResult.damaged) {
        if (v.damageDescription.value.trim().isEmpty) {
          showToast(
            'Please enter a damage description for ${v.displayNameWithCode}.',
            isError: true,
          );
          return;
        }
      }
    }

    final linesPayload = _buildVerdictsLinesPayload();
    if (linesPayload.isEmpty) {
      showToast(
        'Please select a verdict for all items before submitting.',
        isError: true,
      );
      return;
    }

    isSubmitting.value = true;

    try {
      final body = {'idempotencyKey': const Uuid().v4(), 'lines': linesPayload};

      log('📤 Submitting site verification body: $body');

      final response = await _api.call(
        endPoint: siteReturnVerificationUrl(siteId),
        method: Method.post,
        body: body,
        isShowToast: true,
      );

      if (response.success) {
        await _uploadPendingPhotosForResults(response.data);
        showToast('Site verification submitted successfully!');
        if (Get.isRegistered<RentalsController>()) {
          Get.find<RentalsController>().fetchRentals(isRefresh: true);
        }
        if (Get.isRegistered<SitesController>()) {
          Get.find<SitesController>().fetchSites(isRefresh: true);
        }
        Get.back(result: true);
      } else if (response.data is Map &&
          response.data['error'] == 'ConflictException') {
        _showConflictDialog();
      } else if (!response.success ||
          (response.data is Map &&
              (response.data['code'] == 'ReturnAllLinesRejected' ||
                  response.data['code'] == 'WarehouseAllLinesRejected'))) {
        String msg = 'No items could be saved. Fix marked items and retry.';
        if (response.data is Map && response.data['results'] is List) {
          final resultsList = response.data['results'] as List;
          if (resultsList.isNotEmpty && resultsList.first is Map) {
            final firstErr = resultsList.first['error'];
            if (firstErr is Map && firstErr['message'] != null) {
              msg = firstErr['message'].toString();
            }
          }
        }
        showToast(msg, isError: true);
      }
    } catch (e) {
      log('Error submitting site verification: $e');
      showToast('Failed to submit verification: $e', isError: true);
    } finally {
      isSubmitting.value = false;
    }
  }

  // ── Submit Warehouse Verification (warehouse-verification) ───────────────
  Future<void> submitWarehouseVerification() async {
    if (isSubmitting.value) return;
    if (verdicts.isEmpty && issueVerdicts.isEmpty) {
      showToast('No items available for verification.');
      return;
    }

    final allVerdicts = [...issueVerdicts, ...verdicts];

    if (newlyVerifiedCount == 0) {
      showToast(
        'Please verify at least one item before submitting.',
        isError: true,
      );
      return;
    }


    // Validate damage description for damaged items
    for (final v in allVerdicts) {
      if (v.isAlreadyVerified && !v.isModifiedByUser.value) continue;
      if (v.result.value == VerdictResult.damaged) {
        if (v.damageDescription.value.trim().isEmpty) {
          showToast(
            'Please enter a damage description for ${v.displayNameWithCode}.',
            isError: true,
          );
          return;
        }
      }
    }

    final linesPayload = _buildVerdictsLinesPayload();
    if (linesPayload.isEmpty) {
      showToast(
        'Please select a verdict for all items before submitting.',
        isError: true,
      );
      return;
    }

    isSubmitting.value = true;

    try {
      final body = {'idempotencyKey': const Uuid().v4(), 'lines': linesPayload};

      log('📤 Submitting warehouse verification body: $body');

      final response = await _api.call(
        endPoint: siteWarehouseVerificationUrl(siteId),
        method: Method.post,
        body: body,
        isShowToast: true,
      );

      if (response.success) {
        await _uploadPendingPhotosForResults(response.data);
        final data = response.data;
        if (data is Map && data['siteCompleted'] == true) {
          showToast('Warehouse verification complete — site closed!');
        } else {
          showToast('Warehouse verification submitted successfully!');
        }
        if (Get.isRegistered<RentalsController>()) {
          Get.find<RentalsController>().fetchRentals(isRefresh: true);
        }
        if (Get.isRegistered<SitesController>()) {
          Get.find<SitesController>().fetchSites(isRefresh: true);
        }
        Get.back(result: true);
      } else if (response.data is Map &&
          response.data['error'] == 'ConflictException') {
        _showConflictDialog();
      } else if (!response.success ||
          (response.data is Map &&
              (response.data['code'] == 'ReturnAllLinesRejected' ||
                  response.data['code'] == 'WarehouseAllLinesRejected'))) {
        String msg = 'No items could be saved. Fix marked items and retry.';
        if (response.data is Map && response.data['results'] is List) {
          final resultsList = response.data['results'] as List;
          if (resultsList.isNotEmpty && resultsList.first is Map) {
            final firstErr = resultsList.first['error'];
            if (firstErr is Map && firstErr['message'] != null) {
              msg = firstErr['message'].toString();
            }
          }
        }
        showToast(msg, isError: true);
      }
    } catch (e) {
      log('Error submitting warehouse verification: $e');
      showToast('Failed to submit warehouse verification: $e', isError: true);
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
