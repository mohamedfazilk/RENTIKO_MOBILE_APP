import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'package:rentiko/core/theme/colors.dart';

import '../../../../data/models/mixed_warehouse_model.dart';
import '../../../../data/models/rental_workspace_model.dart';
import '../../../controller/mixed_warehouse_controller.dart';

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
  final camera = MobileScannerController();
  final lastMessage = ''.obs;
  final lastIsError = false.obs;
  final lastCodes = <String, DateTime>{};
  ScanOutcome? pending;

  await Get.bottomSheet(
    Container(
      height: MediaQuery.of(context).size.height * 0.72,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
            child: Row(
              children: [
                const Icon(Icons.qr_code_scanner_rounded, color: Colors.white),
                8.wBox,
                Expanded(
                  child: Text(
                    'Scan gear from any Site',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15.sp,
                      fontFamily: context.fontBold,
                    ),
                  ),
                ),
                ValueListenableBuilder<MobileScannerState>(
                  valueListenable: camera,
                  builder: (context, state, _) {
                    final on = state.torchState == TorchState.on;
                    return IconButton(
                      tooltip: on ? 'Turn off the light' : 'Turn on the light',
                      onPressed: () => camera.toggleTorch(),
                      icon: Icon(
                        on ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                        color: on ? const Color(0xFFFBBF24) : Colors.white,
                      ),
                    );
                  },
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Get.back(),
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                ),
              ],
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                MobileScanner(
                  controller: camera,
                  onDetect: (capture) async {
                    final raw = capture.barcodes.firstOrNull?.rawValue?.trim();
                    if (raw == null || raw.isEmpty || ctrl.isScanning.value) {
                      return;
                    }
                    final now = DateTime.now();
                    final seen = lastCodes[raw];
                    if (seen != null &&
                        now.difference(seen) < const Duration(seconds: 3)) {
                      return;
                    }
                    lastCodes[raw] = now;

                    final outcome = await ctrl.handleScan(raw);
                    switch (outcome) {
                      case null:
                        return;
                      case ScanFailed(:final message):
                        lastIsError.value = true;
                        lastMessage.value = message;
                      case ScanAdded(:final line, :final alreadyScanned):
                        lastIsError.value = false;
                        final where = line.site.value?.siteName ?? 'no Site';
                        final code = (line.unitCode != null && line.unitCode!.isNotEmpty)
                            ? line.unitCode!
                            : line.code;
                        final nameWithCode = code.isNotEmpty ? '${line.name} ($code)' : line.name;
                        lastMessage.value = alreadyScanned
                            ? '$nameWithCode is already in the list ($where)'
                            : 'Added $nameWithCode → $where';
                        if (line.hasCount || (line.isBox && !alreadyScanned)) {
                          pending = outcome;
                          if (Get.isBottomSheetOpen == true) Get.back();
                        }
                      case ScanNeedsSite():
                        pending = outcome;
                        if (Get.isBottomSheetOpen == true) Get.back();
                    }
                  },
                ),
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
                  left: 16.w,
                  right: 16.w,
                  bottom: 20.h,
                  child: Obx(() {
                    final scanning = ctrl.isScanning.value;
                    final message = lastMessage.value;
                    final text = scanning
                        ? 'Looking up the item…'
                        : (message.isEmpty ? 'Scan an item sticker' : message);
                    final color = scanning || message.isEmpty
                        ? Colors.black.withValues(alpha: 0.7)
                        : (lastIsError.value
                              ? const Color(0xFFB91C1C)
                              : const Color(0xFF15803D));
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 10.h,
                      ),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                      child: Text(
                        text,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.5.sp,
                          fontFamily: context.fontMedium,
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    isScrollControlled: true,
  );
  await camera.dispose();
  final next = pending;
  if (next != null) await onNeedsInput(next);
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
                        if (line.isProduct) {
                          Get.back();
                        }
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
  if (picked != null && picked.isProduct) await onPicked(picked);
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
