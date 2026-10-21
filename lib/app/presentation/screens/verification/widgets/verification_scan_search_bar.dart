import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:rentiko/app/presentation/controller/verification_controller.dart';
import 'package:rentiko/core/dialog/app_snackbar.dart';
import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'package:rentiko/core/theme/colors.dart';
import 'package:rentiko/shared/utils/fan.dart';
import 'verification_item_confirm_dialog.dart';

// ── Search & Scan Bar for Verification Pages ──────────────────────────────────
class VerificationScanSearchBar extends StatelessWidget {
  const VerificationScanSearchBar({super.key, required this.ctrl});

  final VerificationController ctrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Search Input & Action Buttons ──────────────────────────────────
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 42.h,
                  child: TextField(
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    controller: ctrl.searchCtrl,
                    onChanged: (v) {
                      ctrl.searchQuery.value = v;
                      ctrl.highlightedItemId.value = '';
                    },
                    onSubmitted: (v) {
                      if (v.trim().isNotEmpty) {
                        _handleScannedResult(context, ctrl, v.trim());
                      }
                    },
                    style: TextStyle(
                      fontSize: 13.sp,
                      color: AppColors.textH1,
                      fontFamily: context.fontMedium,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search or scan product / code...',
                      hintStyle: TextStyle(
                        fontSize: 12.sp,
                        color: AppColors.textCaption,
                        fontFamily: context.fontRegular,
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: 20.w,
                        color: AppColors.textMuted,
                      ),
                      suffixIcon: Obx(() {
                        if (ctrl.searchQuery.value.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return IconButton(
                          icon: Icon(
                            Icons.close_rounded,
                            size: 18.w,
                            color: AppColors.textMuted,
                          ),
                          onPressed: () => ctrl.clearSearch(),
                        );
                      }),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 0,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10.r),
                        borderSide: const BorderSide(color: AppColors.divider),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10.r),
                        borderSide: const BorderSide(color: AppColors.divider),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10.r),
                        borderSide: const BorderSide(
                          color: AppColors.primary,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              8.wBox,

              // ── Scan Barcode / QR Button ────────────────────────────────────
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => showVerificationScannerSheet(context, ctrl),
                  borderRadius: BorderRadius.circular(10.r),
                  child: Container(
                    width: 42.w,
                    height: 42.h,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(10.r),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.28),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Obx(() {
                      if (ctrl.isScanning.value) {
                        return Center(
                          child: SizedBox(
                            width: 18.w,
                            height: 18.w,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          ),
                        );
                      }
                      return Icon(
                        Icons.qr_code_scanner_rounded,
                        color: Colors.white,
                        size: 20.w,
                      );
                    }),
                  ),
                ),
              ),
            ],
          ),

          // ── Status Filter Chips Row ───────────────────────────────────────
          10.hBox,
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Obx(() {
              final active = ctrl.statusFilter.value;
              final total = ctrl.verdicts.length + ctrl.issueVerdicts.length;
              final okCount = ctrl.okCount;
              final dmgCount = ctrl.damagedCount;
              final missCount = ctrl.missingCount;
              final pendingCount = (total - (okCount + dmgCount + missCount))
                  .clamp(0, total);

              return Row(
                children: [
                  _StatusFilterChip(
                    label: 'All ($total)',
                    isSelected: active == 'all',
                    onTap: () => ctrl.statusFilter.value = 'all',
                  ),
                  6.wBox,
                  _StatusFilterChip(
                    label: 'Pending ($pendingCount)',
                    isSelected: active == 'pending',
                    activeColor: const Color(0xFF64748B),
                    onTap: () => ctrl.statusFilter.value = 'pending',
                  ),
                  6.wBox,
                  _StatusFilterChip(
                    label: 'OK ($okCount)',
                    isSelected: active == 'ok',
                    activeColor: const Color(0xFF10B981),
                    onTap: () => ctrl.statusFilter.value = 'ok',
                  ),
                  6.wBox,
                  _StatusFilterChip(
                    label: 'Damaged ($dmgCount)',
                    isSelected: active == 'damaged',
                    activeColor: const Color(0xFFF59E0B),
                    onTap: () => ctrl.statusFilter.value = 'damaged',
                  ),
                  6.wBox,
                  _StatusFilterChip(
                    label: 'Missing ($missCount)',
                    isSelected: active == 'missing',
                    activeColor: const Color(0xFFEF4444),
                    onTap: () => ctrl.statusFilter.value = 'missing',
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}

// ── Filter Chip ───────────────────────────────────────────────────────────────
class _StatusFilterChip extends StatelessWidget {
  const _StatusFilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.activeColor,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Color? activeColor;

  @override
  Widget build(BuildContext context) {
    final col = activeColor ?? AppColors.primary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.5.h),
        decoration: BoxDecoration(
          color: isSelected ? col : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: isSelected ? col : AppColors.divider,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.sp,
            fontFamily: isSelected ? context.fontBold : context.fontRegular,
            color: isSelected ? Colors.white : AppColors.textH2,
          ),
        ),
      ),
    );
  }
}

// ── Barcode & QR Scanner Bottom Sheet ─────────────────────────────────────────
void showVerificationScannerSheet(
  BuildContext context,
  VerificationController ctrl,
) {
  bool isHandled = false;
  final MobileScannerController cameraController = MobileScannerController();
  Get.bottomSheet(
    Container(
      height: MediaQuery.of(context).size.height * 0.65,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            color: Colors.black.withValues(alpha: 0.85),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.qr_code_scanner_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    8.wBox,
                    Text(
                      'Scan Barcode / QR Code',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15.sp,
                        fontFamily: context.fontBold,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ValueListenableBuilder<MobileScannerState>(
                      valueListenable: cameraController,
                      builder: (context, state, child) {
                        final isTorchOn = state.torchState == TorchState.on;
                        return Container(
                          margin: EdgeInsets.only(right: 6.w),
                          decoration: BoxDecoration(
                            color: isTorchOn
                                ? const Color(
                                    0xFFFBBF24,
                                  ).withValues(alpha: 0.25)
                                : Colors.white.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            tooltip: isTorchOn
                                ? 'Turn Flashlight Off'
                                : 'Turn Flashlight On',
                            onPressed: () => cameraController.toggleTorch(),
                            icon: Icon(
                              isTorchOn
                                  ? Icons.flash_on_rounded
                                  : Icons.flash_off_rounded,
                              color: isTorchOn
                                  ? const Color(0xFFFBBF24)
                                  : Colors.white,
                              size: 20.w,
                            ),
                          ),
                        );
                      },
                    ),
                    IconButton(
                      onPressed: () {
                        if (Get.isBottomSheetOpen == true) Get.back();
                      },
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Scanner Camera View
          Expanded(
            child: Stack(
              children: [
                MobileScanner(
                  controller: cameraController,
                  onDetect: (capture) {
                    if (isHandled) return;
                    final barcodes = capture.barcodes;
                    if (barcodes.isNotEmpty &&
                        barcodes.first.rawValue != null) {
                      final rawCode = barcodes.first.rawValue!.trim();
                      if (rawCode.isNotEmpty) {
                        isHandled = true;
                        vibrateFnSound();
                        if (Get.isBottomSheetOpen == true) {
                          Get.back();
                        }
                        _handleScannedResult(context, ctrl, rawCode);
                      }
                    }
                  },
                ),
                // Reticle frame
                Center(
                  child: Container(
                    width: 230.w,
                    height: 230.w,
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.primary, width: 2.5),
                      borderRadius: BorderRadius.circular(16.r),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 20.h,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Text(
                        'Align barcode / QR within frame',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.sp,
                          fontFamily: context.fontMedium,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    isScrollControlled: true,
  ).then((_) {
    cameraController.dispose();
  });
}

// ── Match Handler ─────────────────────────────────────────────────────────────
Future<void> _handleScannedResult(
  BuildContext context,
  VerificationController ctrl,
  String rawCode,
) async {
  final match = await ctrl.handleScan(rawCode);
  if (match != null && context.mounted) {
    // Check if the scanned code corresponds to a specific item inside the box
    BoxContentVerdict? matchedContent;
    final clean = rawCode.trim().toLowerCase();
    final upperRaw = rawCode.trim().toUpperCase();

    // Extract potential unit code from raw payload (e.g. RTK:U:AM-SHARPY-02 -> am-sharpy-02)
    String rawUnitCode = '';
    if (upperRaw.startsWith('RTK:U:')) {
      rawUnitCode = rawCode.trim().substring(6).trim().toLowerCase();
    } else if (upperRaw.startsWith('RTK:UID:')) {
      rawUnitCode = rawCode.trim().substring(8).trim().toLowerCase();
    }

    final res = ctrl.lastScanResult;
    final resolvedUnitCode = (res?.unit?.unitCode ?? '').trim().toLowerCase();
    final resolvedUnitId = (res?.unit?.id ?? '').trim().toLowerCase();
    final isUnitScan = (res?.unit != null) || rawUnitCode.isNotEmpty;

    // ── Phase 1: EXACT UNIT MATCH (Unit code or Unit ID) ─────────────────────
    for (final cv in match.boxContentVerdicts) {
      final cvUnit = (cv.content.unitCode ?? '').trim().toLowerCase();
      final cvUnitId = (cv.content.boxUnitId ?? '').trim().toLowerCase();
      final cvContentId = cv.content.boxContentId.trim().toLowerCase();

      // 1. Backend resolved unitCode
      if (resolvedUnitCode.isNotEmpty &&
          cvUnit.isNotEmpty &&
          cvUnit == resolvedUnitCode) {
        matchedContent = cv;
        break;
      }

      // 2. Extracted raw unitCode
      if (rawUnitCode.isNotEmpty &&
          cvUnit.isNotEmpty &&
          cvUnit == rawUnitCode) {
        matchedContent = cv;
        break;
      }

      // 3. Direct clean code equality
      if (cvUnit.isNotEmpty && cvUnit == clean) {
        matchedContent = cv;
        break;
      }

      // 4. Unit ID equality
      if (resolvedUnitId.isNotEmpty) {
        if (cvUnitId.isNotEmpty && cvUnitId == resolvedUnitId) {
          matchedContent = cv;
          break;
        }
        if (cvContentId.isNotEmpty && cvContentId == resolvedUnitId) {
          matchedContent = cv;
          break;
        }
      }
    }

    // ── Phase 2: EXACT PRODUCT MATCH (Only if NOT a unit scan) ───────────────
    // For non-serialized items inside the box
    if (matchedContent == null && !isUnitScan) {
      final resolvedProdId = (res?.product?.id ?? '').trim().toLowerCase();
      final resolvedProdCode = (res?.product?.productCode ?? '')
          .trim()
          .toLowerCase();

      String rawProdCode = '';
      if (upperRaw.startsWith('RTK:P:')) {
        rawProdCode = rawCode.trim().substring(6).trim().toLowerCase();
      }

      for (final cv in match.boxContentVerdicts) {
        final cvProdId = (cv.content.productId ?? '').trim().toLowerCase();
        final cvCode = cv.content.code.trim().toLowerCase();
        final cvName = cv.content.name.trim().toLowerCase();

        if (resolvedProdId.isNotEmpty &&
            cvProdId.isNotEmpty &&
            cvProdId == resolvedProdId) {
          matchedContent = cv;
          break;
        }
        if (resolvedProdCode.isNotEmpty &&
            cvCode.isNotEmpty &&
            cvCode == resolvedProdCode) {
          matchedContent = cv;
          break;
        }
        if (rawProdCode.isNotEmpty &&
            cvCode.isNotEmpty &&
            cvCode == rawProdCode) {
          matchedContent = cv;
          break;
        }
        if (cvCode.isNotEmpty && cvCode == clean) {
          matchedContent = cv;
          break;
        }
        if (cvName.isNotEmpty && cvName == clean) {
          matchedContent = cv;
          break;
        }
      }
    }

    // Expand the box in the background list so contents are visible
    match.isExpanded.value = true;
    if (match.item.contents.isNotEmpty || match.boxContentVerdicts.isNotEmpty) {
      match.showContents.value = true;
    }

    showQuickVerdictSheet(context, ctrl, match, matchedContent: matchedContent);
  }
}

// ── Quantity Counter for Bottom Sheet ─────────────────────────────────────────
class _QtyCounterSheet extends StatelessWidget {
  final RxInt value;
  final int maxVal;

  const _QtyCounterSheet({required this.value, required this.maxVal});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: () {
              if (value.value > 1) value.value--;
            },
            borderRadius: BorderRadius.circular(8.r),
            child: Container(
              padding: EdgeInsets.all(6.w),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8.r),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Icon(
                Icons.remove_rounded,
                size: 16.w,
                color: AppColors.textH2,
              ),
            ),
          ),
          Container(
            width: 38.w,
            alignment: Alignment.center,
            child: Text(
              '${value.value}',
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.textH1,
              ),
            ),
          ),
          InkWell(
            onTap: () {
              if (value.value < maxVal) value.value++;
            },
            borderRadius: BorderRadius.circular(8.r),
            child: Container(
              padding: EdgeInsets.all(6.w),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8.r),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Icon(
                Icons.add_rounded,
                size: 16.w,
                color: AppColors.textH2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Quick Verdict Action Bottom Sheet ─────────────────────────────────────────
void showQuickVerdictSheet(
  BuildContext context,
  VerificationController ctrl,
  ItemVerdict verdict, {
  BoxContentVerdict? matchedContent,
}) {
  final isIssue = verdict.isIssue;
  final itemIndex = isIssue
      ? ctrl.issueVerdicts.indexOf(verdict)
      : ctrl.verdicts.indexOf(verdict);

  if (itemIndex == -1) return;

  final bool isContentScan = matchedContent != null;
  final String displayName = isContentScan
      ? matchedContent.content.name
      : verdict.item.name;
  final String displayCode = isContentScan
      ? (matchedContent.content.unitCode ?? matchedContent.content.code)
      : (verdict.item.effectiveUnitCode ?? verdict.item.code);
  final int displayQty = isContentScan
      ? matchedContent.content.quantity
      : verdict.totalQty;

  final Rx<VerdictResult?> currentVerdict =
      (isContentScan ? matchedContent.result.value : verdict.result.value).obs;

  final descCtrl = TextEditingController(
    text: isContentScan
        ? matchedContent.damageDescription.value
        : verdict.damageDescription.value,
  );

  final RxList<String> targetPhotoList = isContentScan
      ? matchedContent.photoLocalPaths
      : verdict.photoLocalPaths;

  void pickPhoto() {
    Get.bottomSheet(
      Container(
        padding: EdgeInsets.all(20.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Add Damage Photo',
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textH1,
                ),
              ),
              16.hBox,
              ListTile(
                leading: const Icon(
                  Icons.camera_alt_outlined,
                  color: AppColors.primary,
                ),
                title: const Text('Take Photo'),
                onTap: () async {
                  Get.back();
                  try {
                    final picker = ImagePicker();
                    final img = await picker.pickImage(
                      source: ImageSource.camera,
                      imageQuality: 80,
                    );
                    if (img != null) {
                      if (targetPhotoList.length < 5) {
                        targetPhotoList.add(img.path);
                        if (isContentScan &&
                            !verdict.photoLocalPaths.contains(img.path)) {
                          verdict.photoLocalPaths.add(img.path);
                        }
                      } else {
                        showToast('Maximum 5 photos per item', isError: true);
                      }
                    }
                  } catch (e) {
                    showToast('Failed to capture photo: $e', isError: true);
                  }
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: Color(0xFF2563EB),
                ),
                title: const Text('Choose from Gallery'),
                onTap: () async {
                  Get.back();
                  try {
                    final picker = ImagePicker();
                    final img = await picker.pickImage(
                      source: ImageSource.gallery,
                      imageQuality: 80,
                    );
                    if (img != null) {
                      if (targetPhotoList.length < 5) {
                        targetPhotoList.add(img.path);
                        if (isContentScan &&
                            !verdict.photoLocalPaths.contains(img.path)) {
                          verdict.photoLocalPaths.add(img.path);
                        }
                      } else {
                        showToast('Maximum 5 photos per item', isError: true);
                      }
                    }
                  } catch (e) {
                    showToast('Failed to pick photo: $e', isError: true);
                  }
                },
              ),
              8.hBox,
            ],
          ),
        ),
      ),
    );
  }

  Get.bottomSheet(
    Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20.w,
            12.h,
            20.w,
            MediaQuery.of(context).viewInsets.bottom + 20.h,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              ),
              16.hBox,

              // Item Information Card
              Row(
                children: [
                  Container(
                    width: 44.w,
                    height: 44.w,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Center(
                      child: Icon(
                        isContentScan
                            ? Icons.widgets_outlined
                            : (verdict.item.kind == 'box'
                                  ? Icons.inventory_2_outlined
                                  : Icons.sell_outlined),
                        color: AppColors.primary,
                        size: 22.w,
                      ),
                    ),
                  ),
                  12.wBox,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontFamily: context.fontBold,
                            color: AppColors.textH1,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        4.hBox,
                        Wrap(
                          spacing: 6.w,
                          runSpacing: 4.h,
                          children: [
                            if (displayCode.isNotEmpty)
                              Text(
                                displayCode,
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  color: AppColors.primary,
                                  fontFamily: context.fontBold,
                                ),
                              ),
                            if (isContentScan)
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 6.w,
                                  vertical: 1.5.h,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEFF6FF),
                                  borderRadius: BorderRadius.circular(4.r),
                                  border: Border.all(
                                    color: const Color(0xFFBFDBFE),
                                  ),
                                ),
                                child: Text(
                                  '📦 In Box: ${verdict.item.name}',
                                  style: TextStyle(
                                    fontSize: 10.sp,
                                    fontFamily: context.fontMedium,
                                    color: const Color(0xFF1D4ED8),
                                  ),
                                ),
                              )
                            else if (verdict.item.kind == 'box' &&
                                verdict.boxContentVerdicts.isNotEmpty)
                              Text(
                                'Box (${verdict.boxContentVerdicts.length} items)',
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  color: AppColors.textMuted,
                                  fontFamily: context.fontMedium,
                                ),
                              )
                            else if (verdict.item.code != displayCode)
                              Text(
                                verdict.item.code,
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  color: AppColors.textMuted,
                                  fontFamily: context.fontMedium,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 4.h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3E8FF),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Text(
                      'Qty: $displayQty',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontFamily: context.fontBold,
                        color: const Color(0xFF6B21A8),
                      ),
                    ),
                  ),
                ],
              ),
              18.hBox,

              // Verdict selection heading
              Text(
                isContentScan ? 'SET ITEM VERDICT' : 'SET VERDICT',
                style: TextStyle(
                  fontSize: 11.sp,
                  fontFamily: context.fontBold,
                  color: AppColors.textCaption,
                  letterSpacing: 0.8,
                ),
              ),
              12.hBox,

              // 3 Quick Action Buttons: OK, Damaged, Missing
              Obx(() {
                final cur = currentVerdict.value;
                return Row(
                  children: [
                    // OK
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          currentVerdict.value = VerdictResult.ok;
                          if (displayQty <= 1) {
                            final confirmed =
                                await showVerificationItemConfirmDialog(
                              context: context,
                              ctrl: ctrl,
                              verdict: verdict,
                              result: VerdictResult.ok,
                              quantity: 1,
                            );
                            if (confirmed == true &&
                                Get.isBottomSheetOpen == true) {
                              Get.back();
                            }
                          }
                        },
                        icon: const Icon(
                          Icons.check_circle_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                        label: Text(
                          'OK',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13.sp,
                            fontFamily: context.fontBold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: cur == VerdictResult.ok
                              ? const Color(0xFF10B981)
                              : const Color(0xFF10B981).withValues(alpha: 0.8),
                          padding: EdgeInsets.symmetric(vertical: 12.h),
                          elevation: cur == VerdictResult.ok ? 3 : 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                            side: cur == VerdictResult.ok
                                ? const BorderSide(
                                    color: Colors.white,
                                    width: 2,
                                  )
                                : BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    8.wBox,

                    // Damaged
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          currentVerdict.value = VerdictResult.damaged;
                          if (isContentScan) {
                            matchedContent.result.value = VerdictResult.damaged;
                            if (matchedContent.damagedQty.value <= 0) {
                              matchedContent.damagedQty.value =
                                  matchedContent.content.quantity > 0
                                  ? matchedContent.content.quantity
                                  : 1;
                            }
                            matchedContent.missingQty.value = 0;
                          } else {
                            ctrl.setVerdict(
                              itemIndex,
                              VerdictResult.damaged,
                              isIssue: isIssue,
                            );
                          }
                        },
                        icon: const Icon(
                          Icons.warning_amber_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                        label: Text(
                          'Dmg',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13.sp,
                            fontFamily: context.fontBold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: cur == VerdictResult.damaged
                              ? const Color(0xFFF59E0B)
                              : const Color(0xFFF59E0B).withValues(alpha: 0.8),
                          padding: EdgeInsets.symmetric(vertical: 12.h),
                          elevation: cur == VerdictResult.damaged ? 3 : 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                            side: cur == VerdictResult.damaged
                                ? const BorderSide(
                                    color: Color(0xFF78350F),
                                    width: 2,
                                  )
                                : BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    8.wBox,

                    // Missing
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          currentVerdict.value = VerdictResult.missing;
                          if (isContentScan) {
                            matchedContent.result.value = VerdictResult.missing;
                            if (matchedContent.missingQty.value <= 0) {
                              matchedContent.missingQty.value =
                                  matchedContent.content.quantity > 0
                                  ? matchedContent.content.quantity
                                  : 1;
                            }
                            matchedContent.damagedQty.value = 0;
                          } else {
                            ctrl.setVerdict(
                              itemIndex,
                              VerdictResult.missing,
                              isIssue: isIssue,
                            );
                          }
                        },
                        icon: const Icon(
                          Icons.cancel_outlined,
                          color: Colors.white,
                          size: 18,
                        ),
                        label: Text(
                          'Miss',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13.sp,
                            fontFamily: context.fontBold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: cur == VerdictResult.missing
                              ? const Color(0xFFEF4444)
                              : const Color(0xFFEF4444).withValues(alpha: 0.8),
                          padding: EdgeInsets.symmetric(vertical: 12.h),
                          elevation: cur == VerdictResult.missing ? 3 : 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                            side: cur == VerdictResult.missing
                                ? const BorderSide(
                                    color: Color(0xFF7F1D1D),
                                    width: 2,
                                  )
                                : BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }),

              // ── Inline OK Details Section ─────────────────────────────────
              Obx(() {
                if (currentVerdict.value != VerdictResult.ok) {
                  return const SizedBox.shrink();
                }
                if (displayQty <= 1) {
                  return const SizedBox.shrink();
                }

                final okQtyRx = isContentScan
                    ? matchedContent.okQty
                    : verdict.okQty;

                if (okQtyRx.value <= 0) {
                  okQtyRx.value = displayQty;
                }

                return Container(
                  margin: EdgeInsets.only(top: 14.h),
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(color: const Color(0xFFBBF7D0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline_rounded,
                            color: const Color(0xFF16A34A),
                            size: 18.w,
                          ),
                          6.wBox,
                          Text(
                            'OK Details',
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF166534),
                              fontFamily: context.fontBold,
                            ),
                          ),
                        ],
                      ),
                      12.hBox,
                      Row(
                        children: [
                          Text(
                            'OK Quantity',
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textH2,
                              fontFamily: context.fontSemiBold,
                            ),
                          ),
                          const Spacer(),
                          _QtyCounterSheet(
                            value: okQtyRx,
                            maxVal: displayQty,
                          ),
                        ],
                      ),
                      12.hBox,

                      // Save OK details button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () async {
                            if (isContentScan) {
                              matchedContent.result.value = VerdictResult.ok;
                              matchedContent.okQty.value = okQtyRx.value;
                            } else {
                              verdict.result.value = VerdictResult.ok;
                              verdict.okQty.value = okQtyRx.value;
                            }
                            final confirmed =
                                await showVerificationItemConfirmDialog(
                              context: context,
                              ctrl: ctrl,
                              verdict: verdict,
                              result: VerdictResult.ok,
                              quantity: okQtyRx.value,
                            );
                            if (confirmed == true &&
                                Get.isBottomSheetOpen == true) {
                              Get.back();
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF10B981),
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(vertical: 10.h),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                          ),
                          child: Text(
                            'Confirm OK',
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontFamily: context.fontBold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),

              // ── Inline Damaged Details Section ─────────────────────────────
              Obx(() {
                if (currentVerdict.value != VerdictResult.damaged) {
                  return const SizedBox.shrink();
                }

                final dmgQtyRx = isContentScan
                    ? matchedContent.damagedQty
                    : verdict.damagedQty;

                return Container(
                  margin: EdgeInsets.only(top: 14.h),
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: const Color(0xFFB45309),
                            size: 18.w,
                          ),
                          6.wBox,
                          Text(
                            'Damage Details',
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF92400E),
                              fontFamily: context.fontBold,
                            ),
                          ),
                        ],
                      ),
                      12.hBox,
                      Row(
                        children: [
                          Text(
                            'Damaged Quantity',
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textH2,
                              fontFamily: context.fontSemiBold,
                            ),
                          ),
                          const Spacer(),
                          _QtyCounterSheet(value: dmgQtyRx, maxVal: displayQty),
                        ],
                      ),
                      10.hBox,
                      Row(
                        children: [
                          Text(
                            'Damage Description',
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textH2,
                              fontFamily: context.fontSemiBold,
                            ),
                          ),
                          Text(
                            ' *',
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFFDC2626),
                            ),
                          ),
                        ],
                      ),
                      6.hBox,
                      TextField(
                        controller: descCtrl,
                        onChanged: (val) {
                          if (isContentScan) {
                            matchedContent.damageDescription.value = val;
                          } else {
                            verdict.damageDescription.value = val;
                          }
                        },
                        maxLines: 2,
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: AppColors.textH1,
                        ),
                        onTapOutside: (_) =>
                            FocusManager.instance.primaryFocus?.unfocus(),
                        decoration: InputDecoration(
                          hintText: 'Describe the damage...',
                          hintStyle: TextStyle(
                            fontSize: 12.sp,
                            color: AppColors.textCaption,
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 8.h,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8.r),
                            borderSide: const BorderSide(
                              color: Color(0xFFE2E8F0),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8.r),
                            borderSide: const BorderSide(
                              color: Color(0xFFE2E8F0),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8.r),
                            borderSide: const BorderSide(
                              color: Color(0xFFF59E0B),
                            ),
                          ),
                        ),
                      ),
                      12.hBox,

                      // Photos Section
                      Row(
                        children: [
                          Obx(
                            () => Text(
                              'Damage Photos (${targetPhotoList.length}/5)',
                              style: TextStyle(
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textH2,
                                fontFamily: context.fontSemiBold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      8.hBox,
                      Obx(
                        () => SizedBox(
                          height: 64.h,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              ...List.generate(targetPhotoList.length, (pIdx) {
                                final path = targetPhotoList[pIdx];
                                return Padding(
                                  padding: EdgeInsets.only(right: 8.w),
                                  child: Stack(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(
                                          8.r,
                                        ),
                                        child: Image.file(
                                          File(path),
                                          width: 64.w,
                                          height: 64.h,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              Container(
                                                width: 64.w,
                                                height: 64.h,
                                                color: const Color(0xFFF1F5F9),
                                                child: const Icon(
                                                  Icons.broken_image_outlined,
                                                ),
                                              ),
                                        ),
                                      ),
                                      Positioned(
                                        top: 2.h,
                                        right: 2.w,
                                        child: InkWell(
                                          onTap: () {
                                            final removed = targetPhotoList
                                                .removeAt(pIdx);
                                            if (isContentScan) {
                                              verdict.photoLocalPaths.remove(
                                                removed,
                                              );
                                            }
                                          },
                                          child: Container(
                                            padding: EdgeInsets.all(2.w),
                                            decoration: const BoxDecoration(
                                              color: Colors.white,
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                              Icons.close_rounded,
                                              size: 12.w,
                                              color: Colors.red,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                              if (targetPhotoList.length < 5)
                                InkWell(
                                  onTap: pickPhoto,
                                  borderRadius: BorderRadius.circular(8.r),
                                  child: Container(
                                    width: 64.w,
                                    height: 64.h,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(8.r),
                                      border: Border.all(
                                        color: const Color(0xFFCBD5E1),
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.add_a_photo_outlined,
                                          size: 18.w,
                                          color: AppColors.textCaption,
                                        ),
                                        2.hBox,
                                        Text(
                                          'Add Photo',
                                          style: TextStyle(
                                            fontSize: 9.sp,
                                            color: AppColors.textCaption,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      12.hBox,

                      // Save damage details button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () async {
                            final desc = descCtrl.text.trim();
                            if (desc.isEmpty) {
                              showToast('Please enter a damage description', isError: true);
                              return;
                            }
                            if (isContentScan) {
                              matchedContent.damageDescription.value = desc;
                            } else {
                              verdict.damageDescription.value = desc;
                            }
                            final confirmed = await showVerificationItemConfirmDialog(
                              context: context,
                              ctrl: ctrl,
                              verdict: verdict,
                              result: VerdictResult.damaged,
                              quantity: dmgQtyRx.value,
                              damageDescription: desc,
                              photoPaths: targetPhotoList,
                            );
                            if (confirmed == true && Get.isBottomSheetOpen == true) {
                              Get.back();
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFF59E0B),
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(vertical: 10.h),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                          ),
                          child: Text(
                            'Confirm Damaged',
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontFamily: context.fontBold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),

              // ── Inline Missing Details Section ─────────────────────────────
              Obx(() {
                if (currentVerdict.value != VerdictResult.missing) {
                  return const SizedBox.shrink();
                }

                final missQtyRx = isContentScan
                    ? matchedContent.missingQty
                    : verdict.missingQty;

                return Container(
                  margin: EdgeInsets.only(top: 14.h),
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.cancel_outlined,
                            color: const Color(0xFFDC2626),
                            size: 18.w,
                          ),
                          6.wBox,
                          Text(
                            'Missing Details',
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF991B1B),
                              fontFamily: context.fontBold,
                            ),
                          ),
                        ],
                      ),
                      12.hBox,
                      Row(
                        children: [
                          Text(
                            'Missing Quantity',
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textH2,
                              fontFamily: context.fontSemiBold,
                            ),
                          ),
                          const Spacer(),
                          _QtyCounterSheet(
                            value: missQtyRx,
                            maxVal: displayQty,
                          ),
                        ],
                      ),
                      12.hBox,

                      // Save missing details button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () async {
                            final confirmed = await showVerificationItemConfirmDialog(
                              context: context,
                              ctrl: ctrl,
                              verdict: verdict,
                              result: VerdictResult.missing,
                              quantity: missQtyRx.value,
                            );
                            if (confirmed == true && Get.isBottomSheetOpen == true) {
                              Get.back();
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFEF4444),
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(vertical: 10.h),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                          ),
                          child: Text(
                            'Confirm Missing',
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontFamily: context.fontBold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),

              14.hBox,

              // Scan Next Item
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    if (Get.isBottomSheetOpen == true) Get.back();
                    showVerificationScannerSheet(context, ctrl);
                  },
                  icon: Icon(
                    Icons.qr_code_scanner_rounded,
                    size: 18.w,
                    color: AppColors.primary,
                  ),
                  label: Text(
                    'Scan Next Item',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 13.sp,
                      fontFamily: context.fontSemiBold,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primary),
                    padding: EdgeInsets.symmetric(vertical: 11.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    isScrollControlled: true,
  );
}
