import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:rentiko/core/dialog/app_snackbar.dart';
import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'package:rentiko/core/theme/colors.dart';

import '../../../../data/models/mixed_warehouse_model.dart';
import '../../../../data/models/rental_workspace_model.dart';
import 'package:rentiko/shared/utils/fan.dart';
import '../../../controller/mixed_warehouse_controller.dart';
import '../../../controller/verification_controller.dart' show VerdictResult;

const _purple = Color(0xFF6B21A8);

Widget sheetHandle() => Center(
  child: Container(
    width: 40.w,
    height: 4.h,
    margin: EdgeInsets.only(bottom: 12.h),
    decoration: BoxDecoration(
      color: AppColors.divider,
      borderRadius: BorderRadius.circular(2.r),
    ),
  ),
);

String custodyLabel(String sourceCustody) => switch (sourceCustody) {
  'at_site' => 'still at Site',
  'missing' => 'reported missing',
  _ => 'on the way back',
};

class CustodyBadge extends StatelessWidget {
  final String sourceCustody;
  final int? quantity;
  const CustodyBadge({super.key, required this.sourceCustody, this.quantity});

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = switch (sourceCustody) {
      'at_site' => (const Color(0xFFB45309), const Color(0xFFFEF3C7)),
      'missing' => (const Color(0xFFB91C1C), const Color(0xFFFEE2E2)),
      _ => (const Color(0xFF1D4ED8), const Color(0xFFDBEAFE)),
    };
    final text = quantity == null
        ? custodyLabel(sourceCustody)
        : '$quantity ${custodyLabel(sourceCustody)}';
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 2.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6.r),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.sp,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

class SiteLabel extends StatelessWidget {
  final WarehouseSiteHeader site;
  final WarehouseCustomerHeader? customer;
  final bool dense;
  const SiteLabel({
    super.key,
    required this.site,
    this.customer,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final details = [
      if (customer != null && customer!.displayName.isNotEmpty)
        customer!.displayName,
      if (site.displayDates.isNotEmpty) site.displayDates,
    ].join(' • ');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 1.h),
          child: Icon(
            Icons.location_on_outlined,
            size: dense ? 13.w : 15.w,
            color: AppColors.primary,
          ),
        ),
        4.wBox,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                site.siteName,
                style: TextStyle(
                  fontSize: dense ? 11.5.sp : 13.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textH1,
                  fontFamily: context.fontBold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (details.isNotEmpty)
                Text(
                  details,
                  style: TextStyle(
                    fontSize: dense ? 10.sp : 11.sp,
                    color: AppColors.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

Future<WarehouseSiteChoice?> showSiteChoiceSheet({
  required String productName,
  String? productCode,
  required List<WarehouseSiteChoice> choices,
}) {
  return Get.bottomSheet<WarehouseSiteChoice>(
    Container(
      constraints: BoxConstraints(maxHeight: Get.height * 0.8),
      padding: EdgeInsets.fromLTRB(20.w, 14.h, 20.w, 20.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            sheetHandle(),
            Row(
              children: [
                Container(
                  width: 44.w,
                  height: 44.w,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3E8FF),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: const Color(0xFFE9D5FF),
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.add_location_alt_rounded,
                      color: _purple,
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
                        'Select Source Site',
                        style: TextStyle(
                          fontSize: 17.sp,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textH1,
                        ),
                      ),
                      3.hBox,
                      Text(
                        'Item found on ${choices.length} active sites',
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Get.back(),
                  icon: Icon(
                    Icons.close_rounded,
                    color: AppColors.textCaption,
                    size: 20.w,
                  ),
                ),
              ],
            ),
            14.hBox,
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(7.w),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Icon(
                      Icons.inventory_2_outlined,
                      size: 16.w,
                      color: AppColors.primary,
                    ),
                  ),
                  10.wBox,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          productName,
                          style: TextStyle(
                            fontSize: 13.5.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textH1,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (productCode != null && productCode.isNotEmpty) ...[
                          4.hBox,
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 6.w,
                              vertical: 2.h,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(5.r),
                              border: Border.all(
                                color: const Color(0xFFBFDBFE),
                                width: 0.8,
                              ),
                            ),
                            child: Text(
                              productCode,
                              style: TextStyle(
                                fontSize: 10.5.sp,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF1D4ED8),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            14.hBox,
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: choices.length,
                separatorBuilder: (_, __) => 10.hBox,
                itemBuilder: (ctx, i) {
                  final choice = choices[i];
                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14.r),
                      onTap: () => Get.back(result: choice),
                      child: Container(
                        padding: EdgeInsets.all(14.w),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14.r),
                          border: Border.all(
                            color: const Color(0xFFE2E8F0),
                            width: 1.3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.02),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38.w,
                              height: 38.w,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3E8FF),
                                borderRadius: BorderRadius.circular(10.r),
                              ),
                              child: Icon(
                                Icons.business_rounded,
                                size: 18.w,
                                color: _purple,
                              ),
                            ),
                            12.wBox,
                            Expanded(
                              child: SiteLabel(
                                site: choice.site,
                                customer: choice.customer,
                              ),
                            ),
                            8.wBox,
                            CustodyBadge(
                              sourceCustody: choice.sourceCustody,
                              quantity: choice.quantity,
                            ),
                            8.wBox,
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 13.w,
                              color: const Color(0xFF94A3B8),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
    isScrollControlled: true,
  );
}

/// Keeps the camera open so the worker can scan item after item. A Product
/// that more than one Site has out closes the camera and asks for the Site.
Future<void> showMixedScannerSheet(
  BuildContext context,
  MixedWarehouseController ctrl, {
  required Future<void> Function(ScanOutcome outcome) onNeedsInput,
}) async {
  bool isHandled = false;
  final MobileScannerController cameraController = MobileScannerController();

  await Get.bottomSheet(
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
                                ? const Color(0xFFFBBF24).withValues(alpha: 0.25)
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
                  onDetect: (capture) async {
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
                        final outcome = await ctrl.handleScan(rawCode);
                        if (outcome != null) {
                          await onNeedsInput(outcome);
                        }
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
                      border: Border.all(
                        color: AppColors.primary,
                        width: 2.5,
                      ),
                      borderRadius: BorderRadius.circular(16.r),
                    ),
                  ),
                ),
                // Instruction hint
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
  );
  await cameraController.dispose();
}

Future<void> showSearchPickSheet(
  BuildContext context,
  MixedWarehouseController ctrl, {
  required Future<void> Function(ReceiveLine line) onPicked,
}) async {
  Timer? debounce;
  final scroll = ScrollController();
  scroll.addListener(() {
    if (scroll.position.pixels >= scroll.position.maxScrollExtent - 200) {
      ctrl.loadMorePickRows();
    }
  });
  ctrl.pickSearchCtrl.clear();
  ctrl.searchPickRows('');
  ReceiveLine? lastPicked;

  await Get.bottomSheet(
    Container(
      height: MediaQuery.of(context).size.height * 0.88,
      padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sheetHandle(),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Find an item',
                  style: TextStyle(
                    fontSize: 17.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textH1,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Get.back(),
                child: const Text('Done'),
              ),
            ],
          ),
          12.hBox,
          TextField(
            controller: ctrl.pickSearchCtrl,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: (value) {
              debounce?.cancel();
              debounce = Timer(
                const Duration(milliseconds: 350),
                () => ctrl.searchPickRows(value),
              );
            },
            decoration: InputDecoration(
              hintText: 'Name, code, Site or customer',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: AppColors.surface,
              contentPadding: EdgeInsets.symmetric(vertical: 10.h),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          8.hBox,
          Obx(
            () => Text(
              ctrl.isPickLoading.value
                  ? 'Searching…'
                  : '${ctrl.pickTotal.value} item${ctrl.pickTotal.value == 1 ? '' : 's'} can be received',
              style: TextStyle(fontSize: 11.sp, color: AppColors.textCaption),
            ),
          ),
          8.hBox,
          Expanded(
            child: Obx(() {
              if (ctrl.isPickLoading.value && ctrl.pickRows.isEmpty) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                );
              }
              if (ctrl.pickRows.isEmpty) {
                return Center(
                  child: Text(
                    'No matching items.',
                    style: TextStyle(
                      fontSize: 13.sp,
                      color: AppColors.textMuted,
                    ),
                  ),
                );
              }
              final rows = ctrl.pickRows;
              return ListView.separated(
                controller: scroll,
                padding: EdgeInsets.only(bottom: 24.h),
                itemCount: rows.length + (ctrl.hasMorePickRows ? 1 : 0),
                separatorBuilder: (_, __) => 8.hBox,
                itemBuilder: (ctx, i) {
                  if (i == rows.length) {
                    return Padding(
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      child: const Center(
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      ),
                    );
                  }
                  final row = rows[i];
                  return Obx(() {
                    final inBatch =
                        ctrl.lines.isNotEmpty && ctrl.isRowInBatch(row);
                    return _PickRowTile(
                      row: row,
                      query: ctrl.pickSearchCtrl.text,
                      inBatch: inBatch,
                      onTap: () async {
                        final line = ctrl.addOrMergeRow(row);
                        lastPicked = line;
                        Get.back();
                      },
                    );
                  });
                },
              );
            }),
          ),
        ],
      ),
    ),
    isScrollControlled: true,
  );
  debounce?.cancel();
  scroll.dispose();
  final picked = lastPicked;
  if (picked != null) await onPicked(picked);
}

class _PickRowTile extends StatelessWidget {
  final WarehouseCandidateRow row;
  final bool inBatch;
  final String query;
  final VoidCallback onTap;
  const _PickRowTile({
    required this.row,
    required this.query,
    required this.inBatch,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final icon = switch (row.subjectKind) {
      'box' => Icons.inventory_2_outlined,
      'unit' => Icons.sell_outlined,
      _ => Icons.category_outlined,
    };
    final code = {
      if ((row.unitCode ?? '').isNotEmpty) row.unitCode!,
      if (row.productCode.isNotEmpty) row.productCode,
    }.join(' • ');
    // Contents that match the search come first, so the worker sees why
    // this Box is in the results.
    final needle = query.trim().toLowerCase();
    bool matches(RentalBoxContent c) =>
        needle.isNotEmpty &&
        [
          c.name,
          c.code,
          c.unitCode ?? '',
        ].any((v) => v.toLowerCase().contains(needle));
    final contents = [
      ...row.contents.where(matches),
      ...row.contents.where((c) => !matches(c)),
    ];
    return InkWell(
      borderRadius: BorderRadius.circular(12.r),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          color: inBatch ? const Color(0xFFF0FDF4) : Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: inBatch ? const Color(0xFF86EFAC) : AppColors.divider,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18.w, color: _purple),
                8.wBox,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        row.productName,
                        style: TextStyle(
                          fontSize: 13.5.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textH1,
                        ),
                      ),
                      if (code.isNotEmpty)
                        Text(
                          code,
                          style: TextStyle(
                            fontSize: 11.sp,
                            color: AppColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                if (inBatch)
                  Icon(
                    Icons.check_circle_rounded,
                    color: const Color(0xFF16A34A),
                    size: 20.w,
                  )
                else
                  Icon(
                    Icons.add_circle_outline_rounded,
                    color: AppColors.primary,
                    size: 20.w,
                  ),
              ],
            ),
            8.hBox,
            Row(
              children: [
                Expanded(
                  child: SiteLabel(
                    site: row.site,
                    customer: row.customer,
                    dense: true,
                  ),
                ),
                6.wBox,
                CustodyBadge(
                  sourceCustody: row.sourceCustody,
                  quantity: row.subjectKind == 'product' ? row.quantity : null,
                ),
              ],
            ),
            if (row.subjectKind == 'box' && row.contents.isNotEmpty) ...[
              6.hBox,
              Text(
                'Contains: ${contents.map((c) => [c.name, if ((c.unitCode ?? '').isNotEmpty) c.unitCode!].join(' ')).take(4).join(', ')}'
                '${contents.length > 4 ? ' +${contents.length - 4}' : ''}',
                style: TextStyle(fontSize: 10.5.sp, color: AppColors.textMuted),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Future<void> showMixedResultSheet(
  MixedWarehouseResponse response, {
  required int stillOpen,
}) {
  final accepted = response.results.where((r) => r.accepted).length;
  final rejected = response.results.length - accepted;
  final allSaved = rejected == 0;

  String stageText(MixedSiteOutcome site) {
    if (site.stage == 'closed' || site.stage == 'completed') {
      return 'Closed';
    }
    if (site.warehouseCandidateCount == 0) return 'All gear is back';
    final n = site.warehouseCandidateCount;
    return '$n item${n == 1 ? '' : 's'} still to come back';
  }

  return Get.bottomSheet(
    Container(
      constraints: BoxConstraints(maxHeight: Get.height * 0.8),
      padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 16.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            sheetHandle(),
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8.w),
                  decoration: BoxDecoration(
                    color: allSaved
                        ? const Color(0xFFDCFCE7)
                        : const Color(0xFFFEF3C7),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    allSaved
                        ? Icons.check_rounded
                        : Icons.warning_amber_rounded,
                    color: allSaved
                        ? const Color(0xFF15803D)
                        : const Color(0xFFB45309),
                  ),
                ),
                10.wBox,
                Expanded(
                  child: Text(
                    accepted == 0
                        ? 'Nothing was saved'
                        : 'Saved for ${response.sites.length} Site${response.sites.length == 1 ? '' : 's'}',
                    style: TextStyle(
                      fontSize: 17.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textH1,
                    ),
                  ),
                ),
              ],
            ),
            8.hBox,
            if (!allSaved)
              Text(
                '$rejected item${rejected == 1 ? '' : 's'} could not be received.',
                style: TextStyle(fontSize: 12.sp, color: AppColors.textMuted),
              ),
            if (response.sites.isNotEmpty) ...[
              12.hBox,
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: response.sites.length,
                  separatorBuilder: (_, __) => 8.hBox,
                  itemBuilder: (ctx, i) {
                    final site = response.sites[i];
                    return Container(
                      padding: EdgeInsets.all(12.w),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: SiteLabel(
                              site: site.site,
                              customer: site.customer,
                            ),
                          ),
                          8.wBox,
                          Text(
                            stageText(site),
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w700,
                              color: site.warehouseCandidateCount == 0
                                  ? const Color(0xFF15803D)
                                  : AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
            16.hBox,
            SizedBox(
              width: double.infinity,
              height: 48.h,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _purple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
                onPressed: () => Get.back(),
                child: Text(stillOpen > 0 ? 'Fix the marked items' : 'Done'),
              ),
            ),
          ],
        ),
      ),
    ),
    isScrollControlled: true,
  );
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

Future<void> _pickDamagePhoto(RxList<String> photos) async {
  final picker = ImagePicker();
  final source = await Get.bottomSheet<ImageSource>(
    Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined, color: _purple),
              title: const Text('Take photo'),
              onTap: () => Get.back(result: ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(
                Icons.photo_library_outlined,
                color: AppColors.primary,
              ),
              title: const Text('Choose from gallery'),
              onTap: () => Get.back(result: ImageSource.gallery),
            ),
          ],
        ),
      ),
    ),
  );
  if (source == null) return;
  try {
    final image = await picker.pickImage(
      source: source,
      imageQuality: 80,
    );
    if (image != null) {
      if (photos.length < 5) {
        photos.add(image.path);
      } else {
        showToast('Maximum 5 photos allowed', isError: true);
      }
    }
  } catch (e) {
    showToast('Failed to capture photo: $e', isError: true);
  }
}

// ── Warehouse Quick Verdict Action Bottom Sheet ─────────────────────────────
Future<void> showWarehouseQuickVerdictSheet(
  BuildContext context,
  MixedWarehouseController ctrl,
  ReceiveLine line, {
  VerdictResult? initialVerdict,
}) async {
  final isDamagedMode = (initialVerdict == VerdictResult.damaged || line.verdict.value == VerdictResult.damaged).obs;
  final selectedQty = (line.quantity.value > 0 ? line.quantity.value : 1).obs;
  final maxQty = line.maxQuantity.value > 0 ? line.maxQuantity.value : 999999;
  final damagedQty = (line.damagedQty.value > 0
          ? line.damagedQty.value
          : (line.countable ? selectedQty.value : 1))
      .obs;
  final descCtrl = TextEditingController(text: line.damageDescription.value);
  final isSubmitting = false.obs;

  final (icon, iconColor, iconBg, kindLabel) = switch (line.kind) {
    'box' => (
      Icons.inventory_2_outlined,
      const Color(0xFF7C3AED),
      const Color(0xFFF5F3FF),
      'BOX',
    ),
    'unit' => (
      Icons.sell_outlined,
      const Color(0xFF2563EB),
      const Color(0xFFEFF6FF),
      'UNIT',
    ),
    'box_content' => (
      Icons.inventory_outlined,
      const Color(0xFF7C3AED),
      const Color(0xFFF5F3FF),
      'BOX ITEM',
    ),
    _ => (
      Icons.category_outlined,
      const Color(0xFF475569),
      const Color(0xFFF1F5F9),
      'COUNTED',
    ),
  };

  final displayCode = (line.unitCode != null && line.unitCode!.isNotEmpty)
      ? line.unitCode!
      : line.code;

  await Get.bottomSheet(
    Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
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
              sheetHandle(),
              10.hBox,

              // Item Information Card
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44.w,
                    height: 44.w,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Center(
                      child: Icon(
                        icon,
                        color: iconColor,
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
                          line.name,
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontFamily: context.fontBold,
                            color: AppColors.textH1,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        4.hBox,
                        Wrap(
                          spacing: 6.w,
                          runSpacing: 4.h,
                          crossAxisAlignment: WrapCrossAlignment.center,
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
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 6.w,
                                vertical: 1.5.h,
                              ),
                              decoration: BoxDecoration(
                                color: iconBg,
                                borderRadius: BorderRadius.circular(4.r),
                              ),
                              child: Text(
                                kindLabel,
                                style: TextStyle(
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.w700,
                                  color: iconColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              12.hBox,

              // Site Information / Selector
              Obx(() {
                final currentSite = line.site.value;
                if (currentSite == null) {
                  return InkWell(
                    onTap: () async {
                      final choice = await showSiteChoiceSheet(
                        productName: line.name,
                        productCode: displayCode,
                        choices: line.siteChoices,
                      );
                      if (choice != null) {
                        ctrl.assignSite(line, choice);
                      }
                    },
                    borderRadius: BorderRadius.circular(12.r),
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 10.h,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF7ED),
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(color: const Color(0xFFFDBA74)),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.add_location_alt_rounded,
                            size: 18.w,
                            color: const Color(0xFFC2410C),
                          ),
                          8.wBox,
                          Expanded(
                            child: Text(
                              line.siteChoices.isNotEmpty
                                  ? 'Out on ${line.siteChoices.length} Sites — Tap to choose Site'
                                  : 'No Site assigned. Tap to select.',
                              style: TextStyle(
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFFC2410C),
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: Color(0xFFC2410C),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return Container(
                  padding: EdgeInsets.all(10.w),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: SiteLabel(
                          site: currentSite,
                          customer: line.customer.value,
                          dense: true,
                        ),
                      ),
                      8.wBox,
                      if (line.sourceCustody == 'at_site' ||
                          line.sourceCustody == 'missing')
                        CustodyBadge(sourceCustody: line.sourceCustody),
                      if (line.siteChoices.length > 1) ...[
                        4.wBox,
                        InkWell(
                          onTap: () async {
                            final choice = await showSiteChoiceSheet(
                              productName: line.name,
                              productCode: displayCode,
                              choices: line.siteChoices,
                            );
                            if (choice != null) {
                              ctrl.assignSite(line, choice);
                            }
                          },
                          borderRadius: BorderRadius.circular(6.r),
                          child: Padding(
                            padding: EdgeInsets.all(4.w),
                            child: Icon(
                              Icons.swap_horiz_rounded,
                              size: 18.w,
                              color: _purple,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }),
              16.hBox,

              // Quantity Selector (if countable)
              if (line.countable) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Quantity to Receive:',
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontFamily: context.fontBold,
                        color: AppColors.textH1,
                      ),
                    ),
                    _QtyCounterSheet(
                      value: selectedQty,
                      maxVal: maxQty,
                    ),
                  ],
                ),
                16.hBox,
              ],

              // Verdict Selection Section
              Text(
                'SET VERDICT',
                style: TextStyle(
                  fontSize: 11.sp,
                  fontFamily: context.fontBold,
                  color: AppColors.textCaption,
                  letterSpacing: 0.8,
                ),
              ),
              10.hBox,

              // Two Big Verdict Buttons: OK & Damaged
              Obx(() {
                final damagedActive = isDamagedMode.value;
                final submitting = isSubmitting.value;

                return Row(
                  children: [
                    // OK Button
                    Expanded(
                      child: SizedBox(
                        height: 48.h,
                        child: ElevatedButton.icon(
                          onPressed: submitting
                              ? null
                              : () async {
                                  if (line.site.value == null) {
                                    showToast(
                                      'Please select a site before confirming receipt.',
                                      isError: true,
                                    );
                                    if (line.siteChoices.isNotEmpty) {
                                      final choice = await showSiteChoiceSheet(
                                        productName: line.name,
                                        productCode: displayCode,
                                        choices: line.siteChoices,
                                      );
                                      if (choice != null) {
                                        ctrl.assignSite(line, choice);
                                      }
                                    }
                                    return;
                                  }

                                  isSubmitting.value = true;
                                  final success = await ctrl.receiveSingleLine(
                                    line: line,
                                    verdict: VerdictResult.ok,
                                    quantity: line.countable ? selectedQty.value : 1,
                                  );
                                  isSubmitting.value = false;
                                  if (success && Get.isBottomSheetOpen == true) {
                                    Get.back();
                                  }
                                },
                          icon: submitting && !damagedActive
                              ? SizedBox(
                                  width: 16.w,
                                  height: 16.w,
                                  child: const CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.check_circle_outline_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                          label: Text(
                            'OK',
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w700,
                              fontFamily: context.fontBold,
                              color: Colors.white,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF16A34A),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                          ),
                        ),
                      ),
                    ),
                    12.wBox,

                    // Damaged Button
                    Expanded(
                      child: SizedBox(
                        height: 48.h,
                        child: OutlinedButton.icon(
                          onPressed: submitting
                              ? null
                              : () {
                                  isDamagedMode.value = true;
                                  if (line.countable &&
                                      damagedQty.value > selectedQty.value) {
                                    damagedQty.value = selectedQty.value;
                                  }
                                },
                          icon: Icon(
                            Icons.warning_amber_rounded,
                            color: damagedActive
                                ? const Color(0xFFB45309)
                                : const Color(0xFFD97706),
                            size: 18,
                          ),
                          label: Text(
                            'Damaged',
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w700,
                              fontFamily: context.fontBold,
                              color: damagedActive
                                  ? const Color(0xFFB45309)
                                  : const Color(0xFFD97706),
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: damagedActive
                                ? const Color(0xFFFEF3C7)
                                : const Color(0xFFFFFBEB),
                            side: BorderSide(
                              color: damagedActive
                                  ? const Color(0xFFF59E0B)
                                  : const Color(0xFFFDE68A),
                              width: damagedActive ? 2 : 1,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }),

              // Damaged Form (Expanded if Damaged is active)
              Obx(() {
                if (!isDamagedMode.value) return const SizedBox.shrink();
                final submitting = isSubmitting.value;

                return Container(
                  margin: EdgeInsets.only(top: 16.h),
                  padding: EdgeInsets.all(14.w),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(16.r),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.build_circle_outlined,
                            size: 18.w,
                            color: const Color(0xFFB45309),
                          ),
                          6.wBox,
                          Text(
                            'Damage Details',
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w700,
                              fontFamily: context.fontBold,
                              color: const Color(0xFF92400E),
                            ),
                          ),
                        ],
                      ),
                      12.hBox,

                      // Damaged quantity counter (if countable)
                      if (line.countable) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Damaged Quantity:',
                              style: TextStyle(
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textH2,
                              ),
                            ),
                            _QtyCounterSheet(
                              value: damagedQty,
                              maxVal: selectedQty.value,
                            ),
                          ],
                        ),
                        10.hBox,
                      ],

                      // Description
                      Text(
                        'What is damaged? *',
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textH2,
                        ),
                      ),
                      6.hBox,
                      TextField(
                        controller: descCtrl,
                        maxLines: 2,
                        style: TextStyle(fontSize: 13.sp),
                        decoration: InputDecoration(
                          hintText: 'e.g. Broken casing, cracked lens...',
                          hintStyle: TextStyle(
                            fontSize: 12.sp,
                            color: AppColors.textCaption,
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: EdgeInsets.all(10.w),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10.r),
                            borderSide:
                                const BorderSide(color: Color(0xFFFDE68A)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10.r),
                            borderSide:
                                const BorderSide(color: Color(0xFFFDE68A)),
                          ),
                        ),
                      ),
                      12.hBox,

                      // Photos
                      Text(
                        'Damage Photos',
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textH2,
                        ),
                      ),
                      6.hBox,
                      Obx(() {
                        final photos = line.photoLocalPaths;
                        return Wrap(
                          spacing: 8.w,
                          runSpacing: 8.h,
                          children: [
                            for (final p in photos)
                              Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8.r),
                                    child: Image.file(
                                      File(p),
                                      width: 52.w,
                                      height: 52.w,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  Positioned(
                                    top: 2,
                                    right: 2,
                                    child: GestureDetector(
                                      onTap: () => photos.remove(p),
                                      child: Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: const BoxDecoration(
                                          color: Colors.black54,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.close,
                                          size: 12,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            if (photos.length < 5)
                              InkWell(
                                onTap: () => _pickDamagePhoto(photos),
                                borderRadius: BorderRadius.circular(8.r),
                                child: Container(
                                  width: 52.w,
                                  height: 52.w,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(8.r),
                                    border: Border.all(
                                      color: const Color(0xFFFDE68A),
                                      style: BorderStyle.solid,
                                    ),
                                  ),
                                  child: const Center(
                                    child: Icon(
                                      Icons.camera_alt_outlined,
                                      color: Color(0xFFD97706),
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        );
                      }),
                      16.hBox,

                      // Confirm & Save Damaged button
                      SizedBox(
                        width: double.infinity,
                        height: 44.h,
                        child: ElevatedButton.icon(
                          onPressed: submitting
                              ? null
                              : () async {
                                  if (line.site.value == null) {
                                    showToast(
                                      'Please select a site before confirming damage.',
                                      isError: true,
                                    );
                                    if (line.siteChoices.isNotEmpty) {
                                      final choice = await showSiteChoiceSheet(
                                        productName: line.name,
                                        productCode: displayCode,
                                        choices: line.siteChoices,
                                      );
                                      if (choice != null) {
                                        ctrl.assignSite(line, choice);
                                      }
                                    }
                                    return;
                                  }

                                  if (descCtrl.text.trim().isEmpty) {
                                    showToast(
                                      'Please enter a damage description',
                                      isError: true,
                                    );
                                    return;
                                  }

                                  isSubmitting.value = true;
                                  final success = await ctrl.receiveSingleLine(
                                    line: line,
                                    verdict: VerdictResult.damaged,
                                    damagedQuantity:
                                        line.countable ? damagedQty.value : 1,
                                    damageDescription: descCtrl.text.trim(),
                                    photoPaths: line.photoLocalPaths.toList(),
                                  );
                                  isSubmitting.value = false;
                                  if (success && Get.isBottomSheetOpen == true) {
                                    Get.back();
                                  }
                                },
                          icon: submitting
                              ? SizedBox(
                                  width: 16.w,
                                  height: 16.w,
                                  child: const CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.warning_amber_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                          label: Text(
                            'Confirm & Save Damaged',
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w700,
                              fontFamily: context.fontBold,
                              color: Colors.white,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFD97706),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    ),
    isScrollControlled: true,
  );
}
