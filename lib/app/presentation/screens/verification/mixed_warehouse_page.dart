import 'dart:developer';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'package:rentiko/core/theme/colors.dart';
import 'package:rentiko/shared/widgets/app_text.dart';

import '../../../../core/dialog/app_snackbar.dart';
import '../../../data/models/mixed_warehouse_model.dart';
import '../../controller/mixed_warehouse_controller.dart';
import '../../controller/verification_controller.dart'
    show BoxContentVerdict, VerdictResult;
import 'widgets/mixed_warehouse_item_confirm_dialog.dart';
import 'widgets/mixed_warehouse_sheets.dart';

const _purple = Color(0xFF6B21A8);

/// Receive gear from many Sites on one screen, with a clean unified workflow.
class MixedWarehousePage extends StatelessWidget {
  const MixedWarehousePage({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.put(MixedWarehouseController());
    final selectedSiteFilter = ''.obs;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _confirmLeave(ctrl);
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20.w),
            color: AppColors.textH1,
            onPressed: () => _confirmLeave(ctrl),
          ),
          title: AppText(
            'Receive at Warehouse',
            size: 18,
            color: AppColors.textH1,
            weight: FontWeight.w700,
            family: context.fontBold,
          ),
          actions: [
            IconButton(
              tooltip: 'Browse Active Items',
              icon: Container(
                padding: EdgeInsets.all(7.w),
                decoration: const BoxDecoration(
                  color: Color(0xFFF1F5F9),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.search_rounded,
                  size: 19.w,
                  color: AppColors.textH1,
                ),
              ),
              onPressed: () => showSearchPickSheet(
                context,
                ctrl,
                onPicked: (line) => _editQuantity(line),
              ),
            ),
            IconButton(
              tooltip: 'Add / Scan Product',
              icon: Container(
                padding: EdgeInsets.all(7.w),
                decoration: BoxDecoration(
                  color: _purple.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.qr_code_scanner_rounded,
                  size: 19.w,
                  color: _purple,
                ),
              ),
              onPressed: () => _showScanOptionsSheet(context, ctrl),
            ),
            8.wBox,
          ],
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1, color: AppColors.divider),
          ),
        ),
        floatingActionButton: Obx(() {
          if (ctrl.isSubmitting.value || ctrl.openLines.isEmpty) {
            return const SizedBox.shrink();
          }
          return FloatingActionButton.extended(
            onPressed: () => _showScanOptionsSheet(context, ctrl),
            backgroundColor: _purple,
            elevation: 4,
            highlightElevation: 6,
            icon: const Icon(
              Icons.qr_code_scanner_rounded,
              color: Colors.white,
              size: 20,
            ),
            label: Text(
              'Scan / Add Items',
              style: TextStyle(
                color: Colors.white,
                fontFamily: context.fontBold,
                fontSize: 13.sp,
                letterSpacing: 0.2,
              ),
            ),
          );
        }),
        body: Stack(
          children: [
            Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 24.h),
                    children: [
                      // ── Summary Status Badges ──────────────────────────────
                      _SummaryRow(ctrl: ctrl),

                      // ── Site Filter Strip ──────────────────────────────────
                      _SiteStrip(
                        ctrl: ctrl,
                        selectedSite: selectedSiteFilter,
                      ),
                      14.hBox,

                      // ── Items To Send Section ──────────────────────────────
                      Obx(() {
                        final allOpen = ctrl.openLines;
                        if (allOpen.isEmpty) return _EmptyState(ctrl: ctrl);

                        final filterSite = selectedSiteFilter.value;
                        final open = filterSite.isEmpty
                            ? allOpen
                            : allOpen.where((l) {
                                final sName =
                                    l.site.value?.siteName ?? 'Choose Site';
                                return sName == filterSite;
                              }).toList();

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _SectionLabel(
                              label: 'TO SEND',
                              count: open.length,
                              color: _purple,
                            ),
                            10.hBox,
                            for (final line in open) ...[
                              _ReceiveLineCard(
                                key: ValueKey('line-${line.seq}'),
                                line: line,
                                ctrl: ctrl,
                              ),
                              10.hBox,
                            ],
                            10.hBox,
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () =>
                                    _showScanOptionsSheet(context, ctrl),
                                icon: const Icon(
                                  Icons.add_circle_outline_rounded,
                                  size: 18,
                                  color: _purple,
                                ),
                                label: Text(
                                  'Scan / Add More Items',
                                  style: TextStyle(
                                    color: _purple,
                                    fontFamily: context.fontBold,
                                    fontSize: 13.sp,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(
                                    color: Color(0xFFE9D5FF),
                                  ),
                                  padding:
                                      EdgeInsets.symmetric(vertical: 11.h),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12.r),
                                  ),
                                  backgroundColor: const Color(0xFFFAF5FF),
                                ),
                              ),
                            ),
                            14.hBox,
                          ],
                        );
                      }),

                      // ── Saved / Received Section ───────────────────────────
                      _ReceivedSection(ctrl: ctrl),
                    ],
                  ),
                ),
              ],
            ),
            // ── Loading Overlay during item lookup ─────────────────
            Obx(() {
              if (!ctrl.isScanning.value) return const SizedBox.shrink();
              return Positioned.fill(
                child: Container(
                  color: Colors.black.withValues(alpha: 0.35),
                  child: Center(
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 22.w,
                        vertical: 16.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16.r),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 18,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 22.w,
                            height: 22.w,
                            child: const CircularProgressIndicator(
                              color: _purple,
                              strokeWidth: 2.5,
                            ),
                          ),
                          14.wBox,
                          Text(
                            'Looking up item details…',
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textH1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),

            // ── Submitting Overlay ───────────────────────────────────
            Obx(() {
              if (!ctrl.isSubmitting.value) return const SizedBox.shrink();
              return Positioned.fill(
                child: Container(
                  color: Colors.black.withValues(alpha: 0.5),
                  child: Center(
                    child: Container(
                      padding: EdgeInsets.all(20.w),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(color: _purple),
                          16.hBox,
                          Text(
                            'Saving for each Site…',
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textH1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

Widget _buildDialogBadge({
  required String label,
  required Color bgColor,
  required Color textColor,
}) {
  return Container(
    padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 2.5.h),
    decoration: BoxDecoration(
      color: bgColor,
      borderRadius: BorderRadius.circular(6.r),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 10.5.sp,
        fontWeight: FontWeight.w700,
        color: textColor,
      ),
    ),
  );
}

// ── Leave / Discard Confirmation Dialog ──────────────────────────────────────
Future<void> _confirmLeave(MixedWarehouseController ctrl) async {
  if (ctrl.isSubmitting.value) return;
  if (!ctrl.hasUnsavedProgress) {
    Get.back();
    return;
  }
  HapticFeedback.lightImpact();

  final open = ctrl.openCount;
  final damaged = ctrl.damagedCount;
  final okCount = open - damaged;
  final sitesCount = ctrl.openCountBySite.keys
      .where((s) => s != 'Choose Site')
      .length;

  final leave = await Get.dialog<bool>(
    Dialog(
      backgroundColor: Colors.white,
      elevation: 10,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20.r),
      ),
      insetPadding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 24.h),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 20.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top Warning Avatar
            Container(
              width: 58.w,
              height: 58.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFFEF3C7),
                border: Border.all(
                  color: const Color(0xFFFDE68A),
                  width: 1.5,
                ),
              ),
              child: Center(
                child: Icon(
                  Icons.warning_amber_rounded,
                  size: 32.w,
                  color: const Color(0xFFD97706),
                ),
              ),
            ),
            16.hBox,

            // Title
            Text(
              'Leave without saving?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.textH1,
              ),
            ),
            8.hBox,

            // Description
            Text(
              open == 1
                  ? '1 scanned item has not been confirmed yet. Leaving now will discard your intake progress.'
                  : '$open scanned items have not been confirmed yet. Leaving now will discard your intake progress.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.sp,
                color: AppColors.textMuted,
                height: 1.4,
              ),
            ),
            16.hBox,

            // Info Summary Card
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(8.r),
                    decoration: BoxDecoration(
                      color: _purple.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Icon(
                      Icons.warehouse_rounded,
                      size: 20.w,
                      color: _purple,
                    ),
                  ),
                  10.wBox,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$open Unsaved Scanned Item${open == 1 ? '' : 's'}',
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textH1,
                          ),
                        ),
                        4.hBox,
                        Wrap(
                          spacing: 6.w,
                          runSpacing: 4.h,
                          children: [
                            if (okCount > 0)
                              _buildDialogBadge(
                                label: '$okCount OK',
                                bgColor: const Color(0xFFDCFCE7),
                                textColor: const Color(0xFF15803D),
                              ),
                            if (damaged > 0)
                              _buildDialogBadge(
                                label: '$damaged Damaged',
                                bgColor: const Color(0xFFFEF3C7),
                                textColor: const Color(0xFFB45309),
                              ),
                            if (sitesCount > 0)
                              _buildDialogBadge(
                                label:
                                    '$sitesCount Site${sitesCount == 1 ? '' : 's'}',
                                bgColor: const Color(0xFFEFF6FF),
                                textColor: const Color(0xFF1D4ED8),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            20.hBox,

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Get.back(result: false),
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                    ),
                    child: Text(
                      'Keep Scanning',
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textH1,
                      ),
                    ),
                  ),
                ),
                12.wBox,
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Get.back(result: true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626),
                      elevation: 0,
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    child: Text(
                      'Discard & Leave',
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  if (leave == true) Get.back();
}

// ── Submit / Receive Confirmation Dialog ─────────────────────────────────────
void _showReceiveConfirmDialog(
  BuildContext context,
  MixedWarehouseController ctrl,
) {
  final problem = ctrl.validateBeforeSubmit();
  if (problem != null) {
    showToast(problem, isError: true);
    return;
  }

  HapticFeedback.lightImpact();

  final open = ctrl.openCount;
  final damaged = ctrl.damagedCount;
  final okCount = open - damaged;
  final sitesCount = ctrl.openCountBySite.keys
      .where((s) => s != 'Choose Site')
      .length;

  Get.dialog(
    Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22.r)),
      backgroundColor: Colors.white,
      elevation: 10,
      insetPadding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 24.h),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 20.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top Warehouse Icon Avatar
            Container(
              width: 62.w,
              height: 62.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _purple.withValues(alpha: 0.1),
                border: Border.all(
                  color: _purple.withValues(alpha: 0.25),
                  width: 2,
                ),
              ),
              child: Center(
                child: Icon(
                  Icons.warehouse_rounded,
                  size: 30.w,
                  color: _purple,
                ),
              ),
            ),
            16.hBox,

            // Title
            Text(
              'Confirm Warehouse Receipt',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.w800,
                color: AppColors.textH1,
              ),
            ),
            8.hBox,

            Text(
              open == 1
                  ? 'Confirm receiving 1 item back into the warehouse?'
                  : 'Confirm receiving $open items back into the warehouse?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.sp,
                color: AppColors.textMuted,
              ),
            ),
            16.hBox,

            // Summary Breakdown Card
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(14.w),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total Items to Receive',
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: AppColors.textMuted,
                        ),
                      ),
                      Text(
                        '$open',
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textH1,
                        ),
                      ),
                    ],
                  ),
                  10.hBox,
                  Row(
                    children: [
                      if (okCount > 0)
                        _buildDialogBadge(
                          label: '$okCount Good / OK',
                          bgColor: const Color(0xFFDCFCE7),
                          textColor: const Color(0xFF15803D),
                        ),
                      if (okCount > 0 && damaged > 0) 6.wBox,
                      if (damaged > 0)
                        _buildDialogBadge(
                          label: '$damaged Damaged',
                          bgColor: const Color(0xFFFEF3C7),
                          textColor: const Color(0xFFB45309),
                        ),
                      const Spacer(),
                      if (sitesCount > 0)
                        Text(
                          '$sitesCount Site${sitesCount == 1 ? '' : 's'}',
                          style: TextStyle(
                            fontSize: 11.5.sp,
                            color: AppColors.textCaption,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            20.hBox,

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Get.back(),
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                    ),
                    child: Text(
                      'Keep Editing',
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textH1,
                      ),
                    ),
                  ),
                ),
                12.wBox,
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Get.back();
                      _send(context, ctrl);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _purple,
                      elevation: 0,
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    child: Text(
                      'Confirm & Save',
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> _handleOutcome(
  MixedWarehouseController ctrl,
  ScanOutcome outcome,
) async {
  switch (outcome) {
    case ScanFailed(:final message):
      showToast(message, isError: true);
    case ScanNeedsSite(
        :final productName,
        :final productCode,
        :final rows,
        :final issues,
      ):
      final rowChoices = rows.map(WarehouseSiteChoice.fromRow).toList();
      final issueChoices = issues
          .map(
            (i) => WarehouseSiteChoice(
              site: i.site,
              customer: i.customer,
              sourceCustody: 'missing',
              quantity: i.quantity,
            ),
          )
          .toList();
      final choice = await showSiteChoiceSheet(
        productName: productName,
        productCode: productCode,
        choices: [...rowChoices, ...issueChoices],
      );
      if (choice == null) return;
      final rowIndex = rowChoices.indexOf(choice);
      final line = rowIndex >= 0
          ? ctrl.addOrMergeRow(rows[rowIndex])
          : ctrl.addIssue(issues[issueChoices.indexOf(choice)]);
      await _editQuantity(line);
    case ScanAdded(:final line, :final alreadyScanned, :final focusContent):
      final where = line.site.value?.siteName ?? '';
      final code = (line.unitCode != null && line.unitCode!.isNotEmpty)
          ? line.unitCode!
          : line.code;
      final nameWithCode = code.isNotEmpty ? '${line.name} ($code)' : line.name;
      final locationStr = where.isNotEmpty ? ' ($where)' : '';

      if (alreadyScanned) {
        showToast(
          '$nameWithCode is already in the list$locationStr',
          isError: false,
        );
      } else if (!line.hasCount && !line.isBox) {
        showToast('Added $nameWithCode$locationStr', isError: false);
      }

      if (line.hasCount) {
        await _editQuantity(line);
      } else if (line.isBox) {
        line.showContents.value = true;
        if (focusContent != null) {
          final cCode = (focusContent.content.unitCode != null &&
                  focusContent.content.unitCode!.isNotEmpty)
              ? focusContent.content.unitCode!
              : focusContent.content.code;
          final cName = cCode.isNotEmpty
              ? '${focusContent.content.name} ($cCode)'
              : focusContent.content.name;
          final bCode = (line.unitCode != null && line.unitCode!.isNotEmpty)
              ? line.unitCode!
              : line.code;
          final bName = bCode.isNotEmpty ? '${line.name} ($bCode)' : line.name;
          showToast(
            '$cName is packed in $bName. '
            'Check the box contents below.',
            isError: false,
          );
        } else if (!alreadyScanned) {
          showToast('Added $nameWithCode$locationStr', isError: false);
        }
      }
  }
}

Future<void> _chooseSite(
  MixedWarehouseController ctrl,
  ReceiveLine line,
) async {
  final choice = await showSiteChoiceSheet(
    productName: line.name,
    productCode: (line.unitCode != null && line.unitCode!.isNotEmpty)
        ? line.unitCode
        : line.code,
    choices: line.siteChoices,
  );
  if (choice == null) return;
  ctrl.assignSite(line, choice);
  await _editQuantity(line);
}

Future<void> _editQuantity(ReceiveLine line) async {
  final draft = line.quantity.value.obs;
  final max = line.maxQuantity.value;
  final input = TextEditingController(text: '${draft.value}');

  final saved = await Get.bottomSheet<bool>(
    Container(
      constraints: BoxConstraints(maxHeight: Get.height * 0.75),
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
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            sheetHandle(),
            Container(
              width: 48.w,
              height: 48.w,
              decoration: BoxDecoration(
                color: const Color(0xFFF3E8FF),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE9D5FF), width: 1.5),
              ),
              child: Center(
                child: Icon(
                  Icons.calculate_outlined,
                  color: _purple,
                  size: 24.w,
                ),
              ),
            ),
            12.hBox,
            Text(
              'How many came back?',
              style: TextStyle(
                fontSize: 17.sp,
                fontWeight: FontWeight.w800,
                color: AppColors.textH1,
              ),
            ),
            4.hBox,
            Text(
              [
                line.name,
                if ((line.unitCode ?? line.code).isNotEmpty)
                  '(${line.unitCode ?? line.code})',
              ].join(' '),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.sp, color: AppColors.textMuted),
            ),
            if (line.site.value != null) ...[
              10.hBox,
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.location_on_rounded, size: 13.w, color: _purple),
                    4.wBox,
                    Text(
                      line.site.value!.siteName,
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textH1,
                      ),
                    ),
                    if (max > 0) ...[
                      6.wBox,
                      Text(
                        '•  $max out',
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: AppColors.textCaption,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            20.hBox,
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _RoundIconButton(
                  icon: Icons.remove_rounded,
                  onTap: () {
                    if (draft.value > 1) draft.value--;
                    input.text = '${draft.value}';
                  },
                ),
                20.wBox,
                SizedBox(
                  width: 90.w,
                  child: TextField(
                    controller: input,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    style: TextStyle(
                      fontSize: 28.sp,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textH1,
                    ),
                    onChanged: (v) {
                      final n = int.tryParse(v) ?? 0;
                      if (max > 0 && n > max) {
                        draft.value = max;
                        input.text = '$max';
                        input.selection = TextSelection.collapsed(
                          offset: input.text.length,
                        );
                        showToast(
                          line.isFound
                              ? 'The Site reported only $max missing.'
                              : 'Only $max ${max == 1 ? 'is' : 'are'} out on this Site.',
                          isError: true,
                        );
                        return;
                      }
                      draft.value = n;
                    },
                    decoration: const InputDecoration(
                      border: UnderlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                20.wBox,
                _RoundIconButton(
                  icon: Icons.add_rounded,
                  onTap: () {
                    if (max == 0 || draft.value < max) draft.value++;
                    input.text = '${draft.value}';
                  },
                ),
              ],
            ),
            if (max > 0) ...[
              12.hBox,
              InkWell(
                onTap: () {
                  draft.value = max;
                  input.text = '$max';
                },
                borderRadius: BorderRadius.circular(20.r),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 4.h,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3E8FF),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Text(
                    'All $max came back',
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w700,
                      color: _purple,
                    ),
                  ),
                ),
              ),
            ],
            20.hBox,
            SizedBox(
              width: double.infinity,
              height: 50.h,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _purple,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
                onPressed: () => Get.back(result: true),
                child: Text(
                  'Save Quantity',
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    isScrollControlled: true,
  );
  if (saved == true && draft.value > 0) {
    if (draft.value != line.quantity.value &&
        Get.isRegistered<MixedWarehouseController>()) {
      Get.find<MixedWarehouseController>().markEdited(line);
    }
    line.quantity.value = draft.value;
    if (line.damagedQty.value > draft.value) {
      line.damagedQty.value = draft.value;
    }
  }
}

Future<void> _send(BuildContext context, MixedWarehouseController ctrl) async {
  final response = await ctrl.submit();
  if (response == null) return;
  await showMixedResultSheet(response, stillOpen: ctrl.openCount);
  if (ctrl.openCount == 0 && context.mounted) Get.back(result: true);
}

Future<void> _pickPhoto(MixedWarehouseController ctrl, ReceiveLine line) async {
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
    final image = await ImagePicker().pickImage(
      source: source,
      imageQuality: 80,
    );
    if (image != null) ctrl.addPhoto(line, image.path);
  } catch (e) {
    log('Mixed warehouse photo error: $e');
    showToast('Could not add the photo.', isError: true);
  }
}

// ── Scan Options Bottom Sheet ────────────────────────────────────────────────
void _showScanOptionsSheet(
  BuildContext context,
  MixedWarehouseController ctrl,
) {
  Get.bottomSheet(
    Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              margin: EdgeInsets.only(top: 12.h),
              width: 40.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 8.h),
              child: Row(
                children: [
                  AppText(
                    'Add Product',
                    size: 18,
                    weight: FontWeight.w700,
                    family: context.fontBold,
                    color: AppColors.textH1,
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: Container(
                      padding: EdgeInsets.all(6.w),
                      decoration: const BoxDecoration(
                        color: AppColors.surface,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 18.w,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: Align(
                alignment: Alignment.centerLeft,
                child: AppText(
                  'Choose how to add an item to receive at warehouse',
                  size: 13,
                  color: AppColors.textCaption,
                  family: context.fontRegular,
                ),
              ),
            ),
            20.hBox,

            // Option 1: QR/Barcode Scanner
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: InkWell(
                onTap: () {
                  if (Get.isBottomSheetOpen == true) {
                    Get.back();
                  }
                  showMixedScannerSheet(
                    context,
                    ctrl,
                    onNeedsInput: (outcome) => _handleOutcome(ctrl, outcome),
                  );
                },
                borderRadius: BorderRadius.circular(16.r),
                child: Container(
                  padding: EdgeInsets.all(16.w),
                  decoration: BoxDecoration(
                    color: _purple.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(16.r),
                    border: Border.all(
                      color: _purple.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(12.w),
                        decoration: BoxDecoration(
                          color: _purple.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Icon(
                          Icons.qr_code_scanner_rounded,
                          color: _purple,
                          size: 24.w,
                        ),
                      ),
                      14.wBox,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              'Scan QR / Barcode',
                              size: 15,
                              weight: FontWeight.w700,
                              family: context.fontBold,
                              color: AppColors.textH1,
                            ),
                            3.hBox,
                            AppText(
                              'Use camera to scan product or unit sticker',
                              size: 12,
                              color: AppColors.textMuted,
                              family: context.fontRegular,
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 16.w,
                        color: _purple,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            12.hBox,

            // Option 2: Manual Code Entry
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: InkWell(
                onTap: () {
                  if (Get.isBottomSheetOpen == true) {
                    Get.back();
                  }
                  _showManualEntrySheet(context, ctrl);
                },
                borderRadius: BorderRadius.circular(16.r),
                child: Container(
                  padding: EdgeInsets.all(16.w),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(16.r),
                    border: Border.all(
                      color: const Color(0xFF10B981).withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(12.w),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Icon(
                          Icons.keyboard_alt_outlined,
                          color: const Color(0xFF10B981),
                          size: 24.w,
                        ),
                      ),
                      14.wBox,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              'Enter Code Manually',
                              size: 15,
                              weight: FontWeight.w700,
                              family: context.fontBold,
                              color: AppColors.textH1,
                            ),
                            3.hBox,
                            AppText(
                              'Type item code e.g. RTK:P:LIGHT or RTK:U:CAM-01',
                              size: 12,
                              color: AppColors.textMuted,
                              family: context.fontRegular,
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 16.w,
                        color: const Color(0xFF10B981),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            12.hBox,

            // Option 3: Browse Active Items
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: InkWell(
                onTap: () {
                  if (Get.isBottomSheetOpen == true) {
                    Get.back();
                  }
                  showSearchPickSheet(
                    context,
                    ctrl,
                    onPicked: (line) => _editQuantity(line),
                  );
                },
                borderRadius: BorderRadius.circular(16.r),
                child: Container(
                  padding: EdgeInsets.all(16.w),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(16.r),
                    border: Border.all(
                      color: const Color(0xFF3B82F6).withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(12.w),
                        decoration: BoxDecoration(
                          color: const Color(0xFF3B82F6).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Icon(
                          Icons.manage_search_rounded,
                          color: const Color(0xFF2563EB),
                          size: 24.w,
                        ),
                      ),
                      14.wBox,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              'Search Active Items',
                              size: 15,
                              weight: FontWeight.w700,
                              family: context.fontBold,
                              color: AppColors.textH1,
                            ),
                            3.hBox,
                            AppText(
                              'Pick from items currently on rent across sites',
                              size: 12,
                              color: AppColors.textMuted,
                              family: context.fontRegular,
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 16.w,
                        color: const Color(0xFF2563EB),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            24.hBox,
          ],
        ),
      ),
    ),
    isScrollControlled: true,
  );
}

// ── Manual Code Entry Bottom Sheet ───────────────────────────────────────────
void _showManualEntrySheet(
  BuildContext context,
  MixedWarehouseController ctrl,
) {
  final textController = TextEditingController();
  final isSearching = false.obs;

  Future<void> submit() async {
    if (isSearching.value) return;
    final val = textController.text.trim();
    if (val.isEmpty) return;
    isSearching.value = true;
    try {
      final outcome = await ctrl.handleScan(val);
      if (Get.isBottomSheetOpen == true) {
        Get.back();
      }
      if (outcome != null) {
        await _handleOutcome(ctrl, outcome);
      }
    } finally {
      isSearching.value = false;
    }
  }

  Get.bottomSheet(
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: SafeArea(
          top: false,
          bottom: MediaQuery.of(context).viewInsets.bottom == 0,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 16.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    margin: EdgeInsets.only(top: 12.h),
                    width: 40.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2.r),
                    ),
                  ),
                ),
                16.hBox,
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(10.w),
                      decoration: BoxDecoration(
                        color: _purple.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Icon(
                        Icons.keyboard_alt_outlined,
                        color: _purple,
                        size: 20.w,
                      ),
                    ),
                    12.wBox,
                    AppText(
                      'Enter Item Code',
                      size: 18,
                      weight: FontWeight.w700,
                      family: context.fontBold,
                      color: AppColors.textH1,
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Get.back(),
                      child: Container(
                        padding: EdgeInsets.all(6.w),
                        decoration: const BoxDecoration(
                          color: AppColors.surface,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.close_rounded,
                          size: 18.w,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                8.hBox,
                AppText(
                  'Enter the product or unit code to add it to warehouse intake',
                  size: 13,
                  color: AppColors.textCaption,
                  family: context.fontRegular,
                ),
                20.hBox,
                Obx(() => TextField(
                  controller: textController,
                  autofocus: true,
                  enabled: !isSearching.value,
                  onTapOutside: (_) =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [
                    TextInputFormatter.withFunction(
                      (oldValue, newValue) =>
                          newValue.copyWith(text: newValue.text.toUpperCase()),
                    ),
                  ],
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontFamily: context.fontSemiBold,
                    color: AppColors.textH1,
                  ),
                  decoration: InputDecoration(
                    hintText: 'e.g. RTK:P:LIGHT or RTK:U:CAM-01',
                    hintStyle: TextStyle(
                      fontSize: 14.sp,
                      fontFamily: context.fontRegular,
                      color: AppColors.textCaption,
                    ),
                    filled: true,
                    fillColor: AppColors.surface,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 14.h,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide: const BorderSide(color: AppColors.divider),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide: const BorderSide(color: AppColors.divider),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide: const BorderSide(
                        color: _purple,
                        width: 1.5,
                      ),
                    ),
                    prefixIcon: Icon(
                      Icons.tag_rounded,
                      color: AppColors.textCaption,
                      size: 20.w,
                    ),
                  ),
                  onSubmitted: (_) => submit(),
                )),
                16.hBox,
                Obx(() {
                  final loading = isSearching.value;
                  return SizedBox(
                    width: double.infinity,
                    height: 48.h,
                    child: ElevatedButton(
                      onPressed: loading ? null : submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _purple,
                        disabledBackgroundColor:
                            _purple.withValues(alpha: 0.6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        elevation: 0,
                      ),
                      child: loading
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: 18.w,
                                  height: 18.w,
                                  child: const CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                ),
                                10.wBox,
                                Text(
                                  'Looking up code…',
                                  style: TextStyle(
                                    fontSize: 14.sp,
                                    fontFamily: context.fontBold,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            )
                          : Text(
                              'Add Item',
                              style: TextStyle(
                                fontSize: 15.sp,
                                fontFamily: context.fontBold,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

// ── Summary Status Badges Row ────────────────────────────────────────────────
class _SummaryRow extends StatelessWidget {
  final MixedWarehouseController ctrl;
  const _SummaryRow({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      ctrl.lines.length;
      final fixCount = ctrl.rejectedCount + ctrl.needsSiteCount;

      return Row(
        children: [
          Expanded(
            child: _SummaryBadgeCard(
              label: 'To Send',
              count: ctrl.openCount,
              icon: Icons.outbox_rounded,
              bgColor: const Color(0xFFF3E8FF),
              textColor: _purple,
              borderColor: const Color(0xFFE9D5FF),
            ),
          ),
          6.wBox,
          Expanded(
            child: _SummaryBadgeCard(
              label: 'Damaged',
              count: ctrl.damagedCount,
              icon: Icons.warning_amber_rounded,
              bgColor: const Color(0xFFFEF3C7),
              textColor: const Color(0xFFB45309),
              borderColor: const Color(0xFFFDE68A),
            ),
          ),
          if (fixCount > 0) ...[
            6.wBox,
            Expanded(
              child: _SummaryBadgeCard(
                label: 'Fix',
                count: fixCount,
                icon: Icons.error_outline_rounded,
                bgColor: const Color(0xFFFEE2E2),
                textColor: const Color(0xFFB91C1C),
                borderColor: const Color(0xFFFECACA),
              ),
            ),
          ],
          6.wBox,
          Expanded(
            child: _SummaryBadgeCard(
              label: 'Saved',
              count: ctrl.receivedCount,
              icon: Icons.check_circle_outline_rounded,
              bgColor: const Color(0xFFDCFCE7),
              textColor: const Color(0xFF15803D),
              borderColor: const Color(0xFFBBF7D0),
            ),
          ),
        ],
      );
    });
  }
}

class _SummaryBadgeCard extends StatelessWidget {
  final String label;
  final int count;
  final IconData icon;
  final Color bgColor;
  final Color textColor;
  final Color borderColor;

  const _SummaryBadgeCard({
    required this.label,
    required this.count,
    required this.icon,
    required this.bgColor,
    required this.textColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 7.h),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 13.w, color: textColor),
              3.wBox,
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w800,
                  fontFamily: context.fontBold,
                  color: textColor,
                ),
              ),
            ],
          ),
          2.hBox,
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.sp,
              fontWeight: FontWeight.w600,
              fontFamily: context.fontMedium,
              color: textColor.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Site Filter Strip ────────────────────────────────────────────────────────
class _SiteStrip extends StatelessWidget {
  final MixedWarehouseController ctrl;
  final RxString selectedSite;
  const _SiteStrip({required this.ctrl, required this.selectedSite});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      ctrl.lines.length;
      final counts = ctrl.openCountBySite;
      if (counts.isEmpty || counts.length <= 1) return const SizedBox.shrink();
      final total = ctrl.openCount;
      final active = selectedSite.value;

      return Padding(
        padding: EdgeInsets.only(top: 10.h),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              _SiteFilterChip(
                label: 'All Sites ($total)',
                isSelected: active.isEmpty,
                onTap: () => selectedSite.value = '',
              ),
              6.wBox,
              for (final entry in counts.entries) ...[
                _SiteFilterChip(
                  label: '${entry.key} (${entry.value})',
                  isWarning: entry.key == 'Choose Site',
                  isSelected: active == entry.key,
                  onTap: () {
                    if (selectedSite.value == entry.key) {
                      selectedSite.value = '';
                    } else {
                      selectedSite.value = entry.key;
                    }
                  },
                ),
                6.wBox,
              ],
            ],
          ),
        ),
      );
    });
  }
}

class _SiteFilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final bool isWarning;
  final VoidCallback onTap;

  const _SiteFilterChip({
    required this.label,
    required this.isSelected,
    this.isWarning = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    Color border;

    if (isSelected) {
      bg = _purple;
      fg = Colors.white;
      border = _purple;
    } else if (isWarning) {
      bg = const Color(0xFFFFF7ED);
      fg = const Color(0xFFC2410C);
      border = const Color(0xFFFDBA74);
    } else {
      bg = Colors.white;
      fg = AppColors.textH2;
      border = AppColors.divider;
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.sp,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: fg,
          ),
        ),
      ),
    );
  }
}

// ── Empty State ──────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final MixedWarehouseController ctrl;
  const _EmptyState({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _showScanOptionsSheet(context, ctrl),
      borderRadius: BorderRadius.circular(16.r),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(vertical: 36.h, horizontal: 20.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: AppColors.divider),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              width: 58.w,
              height: 58.w,
              decoration: const BoxDecoration(
                color: Color(0xFFF3E8FF),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.qr_code_scanner_rounded,
                size: 28.w,
                color: _purple,
              ),
            ),
            14.hBox,
            Text(
              ctrl.receivedCount > 0
                  ? 'All scanned items are saved!'
                  : 'Ready to receive items',
              style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.w700,
                fontFamily: context.fontBold,
                color: AppColors.textH1,
              ),
            ),
            6.hBox,
            Text(
              'Tap to scan QR or enter item code manually.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.sp, color: AppColors.textMuted),
            ),
            16.hBox,
            ElevatedButton.icon(
              onPressed: () => _showScanOptionsSheet(context, ctrl),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add Product to Receive'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _purple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.r),
                ),
                padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 10.h),
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  const _SectionLabel({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AppText(
          label,
          size: 11,
          color: AppColors.textCaption,
          weight: FontWeight.w700,
          family: context.fontBold,
          letterSpacing: 1.2,
        ),
        8.wBox,
        Container(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: AppText(
            '$count',
            size: 10,
            color: Colors.white,
            weight: FontWeight.w700,
            family: context.fontBold,
          ),
        ),
      ],
    );
  }
}

// ── Receive Line Item Card ───────────────────────────────────────────────────
class _ReceiveLineCard extends StatelessWidget {
  final ReceiveLine line;
  final MixedWarehouseController ctrl;
  const _ReceiveLineCard({super.key, required this.line, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final verdict = line.verdict.value;
      final rejected = line.status.value == ReceiveLineStatus.rejected;
      final highlighted = ctrl.highlightedSeq.value == '${line.seq}';
      final site = line.site.value;

      var border = const Color(0xFFE2E8F0);
      var bg = Colors.white;
      if (verdict == VerdictResult.damaged) {
        border = const Color(0xFFFDE68A);
      }
      if (rejected || site == null) {
        border = const Color(0xFFFDBA74);
      }
      if (highlighted && !rejected) {
        border = _purple;
      }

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

      return Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: border, width: highlighted ? 1.8 : 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Item Header Row
            Padding(
              padding: EdgeInsets.fromLTRB(14.w, 14.h, 8.w, 10.h),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44.w,
                    height: 44.w,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Icon(icon, size: 22.w, color: iconColor),
                  ),
                  12.wBox,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          line.name,
                          style: TextStyle(
                            fontSize: 14.5.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textH1,
                            fontFamily: context.fontBold,
                          ),
                        ),
                        4.hBox,
                        Wrap(
                          spacing: 6.w,
                          runSpacing: 4.h,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if ((line.unitCode ?? '').isNotEmpty)
                              _Tag(
                                text: line.unitCode!,
                                color: const Color(0xFF2563EB),
                              ),
                            if (line.code.isNotEmpty &&
                                line.code != line.unitCode)
                              Text(
                                line.code,
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            _Tag(text: kindLabel, color: iconColor),
                            if (line.hasCount)
                              InkWell(
                                onTap: line.site.value == null
                                    ? null
                                    : () => _editQuantity(line),
                                borderRadius: BorderRadius.circular(6.r),
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 7.w,
                                    vertical: 2.5.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF3E8FF),
                                    borderRadius: BorderRadius.circular(6.r),
                                    border: Border.all(
                                      color: const Color(0xFFE9D5FF),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        line.maxQuantity.value > 0
                                            ? 'Qty ${line.quantity.value} of ${line.maxQuantity.value}'
                                            : 'Qty ${line.quantity.value}',
                                        style: TextStyle(
                                          fontSize: 10.5.sp,
                                          fontWeight: FontWeight.w700,
                                          color: _purple,
                                        ),
                                      ),
                                      3.wBox,
                                      Icon(
                                        Icons.edit_outlined,
                                        size: 11.w,
                                        color: _purple,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Remove from list',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => ctrl.removeLine(line),
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18.w,
                      color: AppColors.textCaption,
                    ),
                  ),
                ],
              ),
            ),

            // Site Card Box
            Padding(
              padding: EdgeInsets.fromLTRB(14.w, 0, 14.w, 10.h),
              child: site == null
                  ? _ChooseSiteButton(
                      count: line.siteChoices.length,
                      onTap: line.siteChoices.isEmpty
                          ? null
                          : () => _chooseSite(ctrl, line),
                    )
                  : Container(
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
                              site: site,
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
                              onTap: () => _chooseSite(ctrl, line),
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
                    ),
            ),

            // Error rejection notice if rejected by backend
            if (rejected && line.errorMessage.value.isNotEmpty)
              Container(
                margin: EdgeInsets.fromLTRB(14.w, 0, 14.w, 10.h),
                padding: EdgeInsets.all(10.w),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(10.r),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 16.w,
                      color: const Color(0xFFB91C1C),
                    ),
                    6.wBox,
                    Expanded(
                      child: Text(
                        line.errorMessage.value,
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          color: const Color(0xFF991B1B),
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Verdict Action Buttons
            Padding(
              padding: EdgeInsets.fromLTRB(14.w, 2.h, 14.w, 12.h),
              child: Row(
                children: [
                  _VerdictButton(
                    label: 'OK',
                    icon: Icons.check_circle_rounded,
                    selected: verdict == VerdictResult.ok,
                    bg: const Color(0xFFF0FDF4),
                    fg: const Color(0xFF15803D),
                    onTap: () async {
                      if (line.site.value == null) {
                        showToast('Please select a site before confirming receipt.', isError: true);
                        if (line.siteChoices.isNotEmpty) {
                          _chooseSite(ctrl, line);
                        }
                        return;
                      }
                      if (!line.countable || line.quantity.value <= 1) {
                        await showMixedWarehouseItemConfirmDialog(
                          context: context,
                          ctrl: ctrl,
                          line: line,
                          verdict: VerdictResult.ok,
                          quantity: line.quantity.value,
                        );
                      } else {
                        ctrl.setVerdict(line, VerdictResult.ok);
                      }
                    },
                  ),
                  8.wBox,
                  _VerdictButton(
                    label: 'Damaged',
                    icon: Icons.warning_amber_rounded,
                    selected: verdict == VerdictResult.damaged,
                    bg: const Color(0xFFFFFBEB),
                    fg: const Color(0xFFB45309),
                    onTap: () {
                      if (line.site.value == null) {
                        showToast('Please select a site before confirming damage.', isError: true);
                        if (line.siteChoices.isNotEmpty) {
                          _chooseSite(ctrl, line);
                        }
                        return;
                      }
                      ctrl.setVerdict(line, VerdictResult.damaged);
                    },
                  ),
                ],
              ),
            ),

            // Inline Confirmation for OK with multiple quantity
            if (verdict == VerdictResult.ok && line.countable && line.quantity.value > 1) ...[
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              Padding(
                padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 12.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Quantity to receive as OK:',
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textH2,
                          ),
                        ),
                        const Spacer(),
                        _Counter(
                          value: line.quantity,
                          max: line.maxQuantity.value > 0 ? line.maxQuantity.value : 0,
                        ),
                      ],
                    ),
                    12.hBox,
                    SizedBox(
                      width: double.infinity,
                      height: 40.h,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          if (line.site.value == null) {
                            showToast('Please select a site before confirming receipt.', isError: true);
                            if (line.siteChoices.isNotEmpty) {
                              _chooseSite(ctrl, line);
                            }
                            return;
                          }
                          await showMixedWarehouseItemConfirmDialog(
                            context: context,
                            ctrl: ctrl,
                            line: line,
                            verdict: VerdictResult.ok,
                            quantity: line.quantity.value,
                          );
                        },
                        icon: const Icon(
                          Icons.check_circle_outline_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                        label: Text(
                          'Confirm & Save OK',
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontFamily: context.fontBold,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF16A34A),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Expandable Damage Details
            if (verdict == VerdictResult.damaged)
              _DamageForm(line: line, ctrl: ctrl),

            // Expandable Box Contents
            if (line.isBox && line.contentVerdicts.isNotEmpty)
              _BoxContents(line: line, ctrl: ctrl),
          ],
        ),
      );
    });
  }
}

class _ChooseSiteButton extends StatelessWidget {
  final int count;
  final VoidCallback? onTap;
  const _ChooseSiteButton({required this.count, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.r),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7ED),
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: const Color(0xFFFDBA74), width: 1.2),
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
                count > 0
                    ? 'Out on $count Sites — Tap to choose Site'
                    : 'Site not known. Remove it and scan again.',
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFFC2410C),
                ),
              ),
            ),
            if (count > 0)
              Icon(
                Icons.chevron_right_rounded,
                color: const Color(0xFFC2410C),
                size: 20.w,
              ),
          ],
        ),
      ),
    );
  }
}

class _DamageForm extends StatelessWidget {
  final ReceiveLine line;
  final MixedWarehouseController ctrl;
  const _DamageForm({required this.line, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Obx(() => _build(context));
  }

  Widget _build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 14.h),
      decoration: const BoxDecoration(
        color: Color(0xFFFFFBEB),
        border: Border(top: BorderSide(color: Color(0xFFFEF3C7))),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (line.countable && line.quantity.value > 1) ...[
            Row(
              children: [
                Text(
                  'How many are damaged?',
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textH2,
                  ),
                ),
                const Spacer(),
                _Counter(value: line.damagedQty, max: line.quantity.value),
              ],
            ),
            10.hBox,
          ],
          Text(
            'What is damaged? *',
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.textH2,
            ),
          ),
          6.hBox,
          _RxTextField(
            value: line.damageDescription,
            hint: 'Describe the damage...',
          ),
          12.hBox,
          Text(
            'Photos (${line.photoLocalPaths.length}/5)',
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.textH2,
            ),
          ),
          8.hBox,
          SizedBox(
            height: 64.h,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final path in line.photoLocalPaths)
                  Padding(
                    padding: EdgeInsets.only(right: 8.w),
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8.r),
                          child: Image.file(
                            File(path),
                            width: 64.w,
                            height: 64.h,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 2,
                          right: 2,
                          child: InkWell(
                            onTap: () => line.photoLocalPaths.remove(path),
                            child: const CircleAvatar(
                              radius: 9,
                              backgroundColor: Colors.white,
                              child: Icon(
                                Icons.close_rounded,
                                size: 12,
                                color: Colors.red,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (line.photoLocalPaths.length < 5)
                  InkWell(
                    onTap: () => _pickPhoto(ctrl, line),
                    borderRadius: BorderRadius.circular(8.r),
                    child: Container(
                      width: 64.w,
                      height: 64.h,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8.r),
                        border: Border.all(
                          color: const Color(0xFFFDE68A),
                          width: 1.2,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_a_photo_outlined,
                            size: 18.w,
                            color: const Color(0xFFB45309),
                          ),
                          2.hBox,
                          Text(
                            'Add',
                            style: TextStyle(
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFFB45309),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          14.hBox,
          SizedBox(
            width: double.infinity,
            height: 40.h,
            child: ElevatedButton.icon(
              onPressed: () async {
                if (line.site.value == null) {
                  showToast('Please select a site before confirming damage.', isError: true);
                  if (line.siteChoices.isNotEmpty) {
                    _chooseSite(ctrl, line);
                  }
                  return;
                }
                if (line.damageDescription.value.trim().isEmpty) {
                  showToast('Please enter a damage description', isError: true);
                  return;
                }
                await showMixedWarehouseItemConfirmDialog(
                  context: context,
                  ctrl: ctrl,
                  line: line,
                  verdict: VerdictResult.damaged,
                  quantity: line.countable ? line.damagedQty.value : 1,
                  damageDescription: line.damageDescription.value,
                  photoPaths: line.photoLocalPaths,
                );
              },
              icon: const Icon(
                Icons.warning_amber_rounded,
                size: 16,
                color: Colors.white,
              ),
              label: Text(
                'Confirm & Save Damaged',
                style: TextStyle(
                  fontSize: 13.sp,
                  fontFamily: context.fontBold,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD97706),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.r),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BoxContents extends StatelessWidget {
  final ReceiveLine line;
  final MixedWarehouseController ctrl;
  const _BoxContents({required this.line, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Obx(() => _build(context));
  }

  Widget _build(BuildContext context) {
    final overrides = line.overrideCount;
    return Column(
      children: [
        const Divider(height: 1, color: Color(0xFFF1F5F9)),
        InkWell(
          onTap: () => line.showContents.toggle(),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
            child: Row(
              children: [
                Icon(
                  line.showContents.value
                      ? Icons.keyboard_arrow_down_rounded
                      : Icons.keyboard_arrow_right_rounded,
                  color: _purple,
                ),
                4.wBox,
                Text(
                  'Box contents (${line.contentVerdicts.length})',
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    color: _purple,
                  ),
                ),
                const Spacer(),
                Text(
                  overrides > 0 ? '$overrides marked' : 'All OK',
                  style: TextStyle(
                    fontSize: 10.5.sp,
                    color: overrides > 0
                        ? const Color(0xFFDC2626)
                        : AppColors.textCaption,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (line.showContents.value)
          Container(
            color: const Color(0xFFF8FAFC),
            padding: EdgeInsets.fromLTRB(12.w, 4.h, 12.w, 10.h),
            child: Column(
              children: [
                for (final cv in line.contentVerdicts) _BoxContentRow(cv: cv),
                10.hBox,
                SizedBox(
                  width: double.infinity,
                  height: 38.h,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      if (line.site.value == null) {
                        showToast('Please select a site before confirming receipt.', isError: true);
                        if (line.siteChoices.isNotEmpty) {
                          _chooseSite(ctrl, line);
                        }
                        return;
                      }
                      await showMixedWarehouseItemConfirmDialog(
                        context: context,
                        ctrl: ctrl,
                        line: line,
                        verdict: line.verdict.value,
                        quantity: 1,
                      );
                    },
                    icon: const Icon(
                      Icons.inventory_2_outlined,
                      size: 16,
                      color: Colors.white,
                    ),
                    label: Text(
                      'Confirm & Save Box Receipt',
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontFamily: context.fontBold,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _purple,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _BoxContentRow extends StatelessWidget {
  final BoxContentVerdict cv;
  const _BoxContentRow({required this.cv});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final result = cv.result.value;
      final qty = cv.content.quantity > 0 ? cv.content.quantity : 1;
      return Container(
        margin: EdgeInsets.only(bottom: 8.h),
        padding: EdgeInsets.all(10.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(
            color: result != null ? const Color(0xFFC084FC) : AppColors.divider,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    [
                      cv.content.name,
                      if ((cv.content.unitCode ?? '').isNotEmpty)
                        cv.content.unitCode!,
                      if (qty > 1) '×$qty',
                    ].join('  ·  '),
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textH1,
                    ),
                  ),
                ),
                if (result != null)
                  InkWell(
                    onTap: () => cv.result.value = null,
                    child: Text(
                      'Undo',
                      style: TextStyle(
                        fontSize: 10.5.sp,
                        fontWeight: FontWeight.w700,
                        color: _purple,
                      ),
                    ),
                  ),
              ],
            ),
            8.hBox,
            Row(
              children: [
                _MiniButton(
                  label: 'OK',
                  selected: result == null || result == VerdictResult.ok,
                  fg: const Color(0xFF15803D),
                  bg: const Color(0xFFDCFCE7),
                  onTap: () => cv.result.value = VerdictResult.ok,
                ),
                6.wBox,
                _MiniButton(
                  label: 'Damaged',
                  selected: result == VerdictResult.damaged,
                  fg: const Color(0xFFB45309),
                  bg: const Color(0xFFFEF3C7),
                  onTap: () {
                    cv.result.value = VerdictResult.damaged;
                    cv.damagedQty.value = qty;
                  },
                ),
                6.wBox,
                _MiniButton(
                  label: 'Missing from box',
                  selected: result == VerdictResult.missing,
                  fg: const Color(0xFFB91C1C),
                  bg: const Color(0xFFFEE2E2),
                  onTap: () {
                    cv.result.value = VerdictResult.missing;
                    cv.missingQty.value = qty;
                  },
                ),
              ],
            ),
            if (result != null && result != VerdictResult.ok && qty > 1) ...[
              8.hBox,
              Row(
                children: [
                  Text(
                    'How many?',
                    style: TextStyle(fontSize: 11.sp, color: AppColors.textH2),
                  ),
                  const Spacer(),
                  _Counter(
                    value: result == VerdictResult.damaged
                        ? cv.damagedQty
                        : cv.missingQty,
                    max: qty,
                  ),
                ],
              ),
            ],
            if (result == VerdictResult.damaged) ...[
              8.hBox,
              _RxTextField(
                value: cv.damageDescription,
                hint: 'What is damaged?',
              ),
            ],
          ],
        ),
      );
    });
  }
}

// ── Saved / Received Section ─────────────────────────────────────────────────
class _ReceivedSection extends StatelessWidget {
  final MixedWarehouseController ctrl;
  const _ReceivedSection({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final received = ctrl.receivedLines;
      if (received.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: EdgeInsets.only(top: 14.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionLabel(
              label: 'SAVED',
              count: received.length,
              color: const Color(0xFF16A34A),
            ),
            10.hBox,
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: AppColors.divider),
              ),
              child: Column(
                children: [
                  for (final line in received)
                    ListTile(
                      dense: true,
                      leading: const Icon(
                        Icons.check_circle_rounded,
                        color: Color(0xFF16A34A),
                      ),
                      title: Text(
                        line.countable
                            ? '${line.name} ×${line.receivedQty.value}'
                            : '${line.name}${(line.unitCode ?? '').isNotEmpty ? ' · ${line.unitCode}' : ''}',
                        style: TextStyle(
                          fontSize: 12.5.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        line.site.value?.siteName ?? '',
                        style: TextStyle(fontSize: 11.sp),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }
}

// ── Bottom Action Bar ────────────────────────────────────────────────────────
// ignore: unused_element
class _BottomBar extends StatelessWidget {
  final MixedWarehouseController ctrl;
  const _BottomBar({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        padding: EdgeInsets.fromLTRB(20.w, 14.h, 20.w, 12.h),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: Obx(() {
          ctrl.lines.length;
          final open = ctrl.openCount;
          final problem = open == 0 ? null : ctrl.validateBeforeSubmit();
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                height: 52.h,
                child: ElevatedButton(
                  onPressed: ctrl.isSubmitting.value
                      ? null
                      : (open == 0
                          ? () => _showScanOptionsSheet(context, ctrl)
                          : () => _showReceiveConfirmDialog(context, ctrl)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: open == 0
                        ? _purple
                        : (problem == null
                            ? _purple
                            : _purple.withValues(alpha: 0.55)),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: ctrl.isSubmitting.value
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 20.w,
                              height: 20.w,
                              child: const CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.5,
                              ),
                            ),
                            10.wBox,
                            Text(
                              'Receiving Items...',
                              style: TextStyle(
                                fontSize: 15.sp,
                                fontFamily: context.fontBold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        )
                      : Text(
                          open == 0
                              ? 'Add items to receive'
                              : 'Confirm Warehouse Receipt ($open item${open == 1 ? '' : 's'})',
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontFamily: context.fontBold,
                          ),
                        ),
                ),
              ),
              8.hBox,
              if (problem != null)
                Text(
                  problem,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: const Color(0xFFD97706),
                    fontWeight: FontWeight.w600,
                  ),
                )
              else if (open > 0)
                Text(
                  '$open item${open > 1 ? "s" : ""} ready to confirm into warehouse',
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: const Color(0xFF15803D),
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          );
        }),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;
  final Color? color;
  const _Tag({required this.text, this.color});

  @override
  Widget build(BuildContext context) {
    final fg = color ?? AppColors.textH1;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
      decoration: BoxDecoration(
        color: color == null
            ? const Color(0xFFF1F5F9)
            : color!.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(5.r),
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

class _VerdictButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;
  const _VerdictButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10.r),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: EdgeInsets.symmetric(vertical: 10.h),
          decoration: BoxDecoration(
            color: selected ? fg : bg,
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(
              color: selected ? fg : fg.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16.w, color: selected ? Colors.white : fg),
              6.wBox,
              Text(
                label,
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniButton extends StatelessWidget {
  final String label;
  final bool selected;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;
  const _MiniButton({
    required this.label,
    required this.selected,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8.r),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 7.h),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? fg : bg,
            borderRadius: BorderRadius.circular(8.r),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.sp,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : fg,
            ),
          ),
        ),
      ),
    );
  }
}

class _Counter extends StatelessWidget {
  final RxInt value;
  final int max;
  const _Counter({required this.value, required this.max});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _RoundIconButton(
            icon: Icons.remove_rounded,
            small: true,
            onTap: () {
              if (value.value > 1) value.value--;
            },
          ),
          SizedBox(
            width: 36.w,
            child: Text(
              '${value.value}',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
            ),
          ),
          _RoundIconButton(
            icon: Icons.add_rounded,
            small: true,
            onTap: () {
              if (max == 0 || value.value < max) value.value++;
            },
          ),
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool small;
  const _RoundIconButton({
    required this.icon,
    required this.onTap,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    final size = small ? 28.w : 44.w;
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.divider),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, size: small ? 16.w : 22.w, color: AppColors.textH1),
      ),
    );
  }
}

class _RxTextField extends StatefulWidget {
  final RxString value;
  final String? hint;
  const _RxTextField({required this.value, this.hint});

  @override
  State<_RxTextField> createState() => _RxTextFieldState();
}

class _RxTextFieldState extends State<_RxTextField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value.value,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      minLines: 1,
      maxLines: 3,
      onChanged: (v) => widget.value.value = v,
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      style: TextStyle(fontSize: 13.sp),
      decoration: InputDecoration(
        hintText: widget.hint,
        isDense: true,
        filled: true,
        fillColor: Colors.white,
        contentPadding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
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
          borderSide: const BorderSide(color: _purple, width: 1.5),
        ),
      ),
    );
  }
}
