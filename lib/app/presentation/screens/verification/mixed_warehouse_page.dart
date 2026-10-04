import 'dart:developer';
import 'dart:io';

import 'package:flutter/material.dart';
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
import 'widgets/mixed_warehouse_sheets.dart';

const _purple = Color(0xFF6B21A8);

/// Receive gear from many Sites on one screen, without choosing a Site first.
class MixedWarehousePage extends StatelessWidget {
  const MixedWarehousePage({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.put(MixedWarehouseController());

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
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1, color: AppColors.divider),
          ),
        ),
        body: Stack(
          children: [
            Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 24.h),
                    children: [
                      _InfoBanner(),
                      14.hBox,
                      _ActionRow(ctrl: ctrl),
                      10.hBox,
                      _CodeEntry(ctrl: ctrl),
                      14.hBox,
                      _SummaryRow(ctrl: ctrl),
                      _SiteStrip(ctrl: ctrl),
                      14.hBox,
                      Obx(() {
                        final open = ctrl.openLines;
                        if (open.isEmpty) return _EmptyState(ctrl: ctrl);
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
                          ],
                        );
                      }),
                      _ReceivedSection(ctrl: ctrl),
                    ],
                  ),
                ),
                _BottomBar(ctrl: ctrl),
              ],
            ),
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

Future<void> _confirmLeave(MixedWarehouseController ctrl) async {
  if (ctrl.isSubmitting.value) return;
  if (!ctrl.hasUnsavedProgress) {
    Get.back();
    return;
  }
  final leave = await Get.dialog<bool>(
    AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Leave without sending?'),
      content: Text(
        ctrl.openCount == 1
            ? '1 scanned item is not saved yet. If you leave, you must scan it again.'
            : '${ctrl.openCount} scanned items are not saved yet. If you leave, you must scan them again.',
      ),
      actions: [
        TextButton(
          onPressed: () => Get.back(result: false),
          child: const Text('Keep scanning'),
        ),
        TextButton(
          onPressed: () => Get.back(result: true),
          child: const Text(
            'Leave',
            style: TextStyle(color: Color(0xFFDC2626)),
          ),
        ),
      ],
    ),
  );
  if (leave == true) Get.back();
}

Future<void> _handleOutcome(
  MixedWarehouseController ctrl,
  ScanOutcome outcome,
) async {
  switch (outcome) {
    case ScanFailed(:final message):
      showToast(message, isError: true);
    case ScanNeedsSite(:final productName, :final rows, :final issues):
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
        choices: [...rowChoices, ...issueChoices],
      );
      if (choice == null) return;
      final rowIndex = rowChoices.indexOf(choice);
      final line = rowIndex >= 0
          ? ctrl.addOrMergeRow(rows[rowIndex])
          : ctrl.addIssue(issues[issueChoices.indexOf(choice)]);
      await _editQuantity(line);
    case ScanAdded(:final line, :final focusContent):
      if (line.hasCount) {
        await _editQuantity(line);
      } else if (line.isBox) {
        line.showContents.value = true;
        if (focusContent != null) {
          showToast(
            '${focusContent.content.name} is packed in ${line.name}. '
            'Check the box contents below.',
            isError: false,
          );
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
            Text(
              'How many ${line.name} came back?',
              style: TextStyle(
                fontSize: 17.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.textH1,
              ),
            ),
            if (line.site.value != null) ...[
              8.hBox,
              SiteLabel(
                site: line.site.value!,
                customer: line.customer.value,
                dense: true,
              ),
            ],
            if (max > 0) ...[
              6.hBox,
              Text(
                line.isFound
                    ? '$max reported missing on this Site'
                    : '$max out on this Site',
                style: TextStyle(fontSize: 12.sp, color: AppColors.textMuted),
              ),
            ],
            16.hBox,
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
                16.wBox,
                SizedBox(
                  width: 90.w,
                  child: TextField(
                    controller: input,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    style: TextStyle(
                      fontSize: 24.sp,
                      fontWeight: FontWeight.w700,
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
                    ),
                  ),
                ),
                16.wBox,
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
              10.hBox,
              Center(
                child: TextButton(
                  onPressed: () {
                    draft.value = max;
                    input.text = '$max';
                  },
                  child: Text('All $max came back'),
                ),
              ),
            ],
            12.hBox,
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
                onPressed: () => Get.back(result: true),
                child: const Text('Save count'),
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

class _InfoBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: const Color(0xFFF3E8FF),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: _purple.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.local_shipping_outlined, size: 20.w, color: _purple),
          10.wBox,
          Expanded(
            child: Text(
              'Scan everything that came off the trucks, from any Site. '
              'The app finds the Site for each item. You only pick a Site '
              'when counted stock, like chairs, is out on more than one Site.',
              style: TextStyle(
                fontSize: 12.sp,
                color: const Color(0xFF581C87),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final MixedWarehouseController ctrl;
  const _ActionRow({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Obx(() {
            final busy = ctrl.isScanning.value;
            return SizedBox(
              height: 52.h,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _purple,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
                onPressed: busy
                    ? null
                    : () => showMixedScannerSheet(
                        context,
                        ctrl,
                        onNeedsInput: (o) => _handleOutcome(ctrl, o),
                      ),
                icon: busy
                    ? SizedBox(
                        width: 18.w,
                        height: 18.w,
                        child: const CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.2,
                        ),
                      )
                    : const Icon(Icons.qr_code_scanner_rounded),
                label: Text(
                  'Scan',
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontFamily: context.fontBold,
                  ),
                ),
              ),
            );
          }),
        ),
        10.wBox,
        Expanded(
          flex: 2,
          child: SizedBox(
            height: 52.h,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: _purple,
                side: BorderSide(color: _purple.withValues(alpha: 0.4)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
              onPressed: () => showSearchPickSheet(
                context,
                ctrl,
                onPicked: _editQuantity,
              ),
              icon: const Icon(Icons.search_rounded),
              label: Text(
                'Find',
                style: TextStyle(
                  fontSize: 15.sp,
                  fontFamily: context.fontBold,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Typed codes and hardware barcode scanners, which type the code and
/// press Enter.
class _CodeEntry extends StatefulWidget {
  final MixedWarehouseController ctrl;
  const _CodeEntry({required this.ctrl});

  @override
  State<_CodeEntry> createState() => _CodeEntryState();
}

class _CodeEntryState extends State<_CodeEntry> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit(String value) async {
    final code = value.trim();
    if (code.isEmpty) return;
    _controller.clear();
    final outcome = await widget.ctrl.handleScan(code);
    if (outcome != null) await _handleOutcome(widget.ctrl, outcome);
    if (mounted) _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      focusNode: _focus,
      textInputAction: TextInputAction.done,
      onSubmitted: _submit,
      style: TextStyle(fontSize: 14.sp),
      decoration: InputDecoration(
        hintText: 'Type a code, for example RCF-12-03',
        prefixIcon: const Icon(Icons.keyboard_alt_outlined),
        suffixIcon: IconButton(
          tooltip: 'Add',
          icon: const Icon(Icons.arrow_forward_rounded, color: _purple),
          onPressed: () => _submit(_controller.text),
        ),
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: EdgeInsets.symmetric(vertical: 12.h),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final MixedWarehouseController ctrl;
  const _SummaryRow({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // Touch the list so counts rebuild on every change.
      ctrl.lines.length;
      return Row(
        children: [
          _Chip(
            icon: Icons.inventory_2_outlined,
            label: '${ctrl.openCount} To send',
            bg: const Color(0xFFF3E8FF),
            fg: _purple,
          ),
          6.wBox,
          _Chip(
            icon: Icons.warning_amber_rounded,
            label: '${ctrl.damagedCount} Damaged',
            bg: const Color(0xFFFEF3C7),
            fg: const Color(0xFFB45309),
          ),
          6.wBox,
          _Chip(
            icon: Icons.error_outline_rounded,
            label: '${ctrl.rejectedCount + ctrl.needsSiteCount} Fix',
            bg: const Color(0xFFFEE2E2),
            fg: const Color(0xFFB91C1C),
          ),
          6.wBox,
          _Chip(
            icon: Icons.check_circle_outline_rounded,
            label: '${ctrl.receivedCount} Saved',
            bg: const Color(0xFFDCFCE7),
            fg: const Color(0xFF15803D),
          ),
        ],
      );
    });
  }
}

class _SiteStrip extends StatelessWidget {
  final MixedWarehouseController ctrl;
  const _SiteStrip({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      ctrl.lines.length;
      final counts = ctrl.openCountBySite;
      if (counts.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: EdgeInsets.only(top: 12.h),
        child: SizedBox(
          height: 30.h,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final entry in counts.entries)
                Container(
                  margin: EdgeInsets.only(right: 6.w),
                  padding: EdgeInsets.symmetric(horizontal: 10.w),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: entry.key == 'Choose Site'
                        ? const Color(0xFFFFF7ED)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(15.r),
                    border: Border.all(
                      color: entry.key == 'Choose Site'
                          ? const Color(0xFFFDBA74)
                          : AppColors.divider,
                    ),
                  ),
                  child: Text(
                    '${entry.key} · ${entry.value}',
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textH2,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }
}

class _EmptyState extends StatelessWidget {
  final MixedWarehouseController ctrl;
  const _EmptyState({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 32.h, horizontal: 20.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          Icon(
            Icons.qr_code_2_rounded,
            size: 40.w,
            color: AppColors.textCaption,
          ),
          10.hBox,
          Text(
            ctrl.receivedCount > 0
                ? 'Everything you scanned is saved.'
                : 'Nothing scanned yet.',
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.textH2,
            ),
          ),
          4.hBox,
          Text(
            'Tap Scan to start. Use Find when a sticker is damaged.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.sp, color: AppColors.textMuted),
          ),
        ],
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
        border = const Color(0xFFD97706);
        bg = const Color(0xFFFFFBEB);
      }
      if (rejected || site == null) {
        border = const Color(0xFFDC2626);
        bg = const Color(0xFFFEF2F2);
      }
      if (highlighted && !rejected) border = AppColors.primary;

      final (icon, iconColor, kindLabel) = switch (line.kind) {
        'box' => (Icons.inventory_2_outlined, const Color(0xFF7C3AED), 'BOX'),
        'unit' => (Icons.sell_outlined, const Color(0xFF2563EB), 'UNIT'),
        'box_content' => (
          Icons.inventory_outlined,
          const Color(0xFF7C3AED),
          'BOX ITEM',
        ),
        _ => (Icons.category_outlined, const Color(0xFF475569), 'COUNTED'),
      };

      return AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: border, width: highlighted ? 2 : 1.3),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(14.w, 12.h, 6.w, 8.h),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40.w,
                    height: 40.w,
                    decoration: BoxDecoration(
                      color: iconColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Icon(icon, size: 20.w, color: iconColor),
                  ),
                  10.wBox,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          line.name,
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textH1,
                            fontFamily: context.fontBold,
                          ),
                        ),
                        3.hBox,
                        Wrap(
                          spacing: 6.w,
                          runSpacing: 4.h,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if ((line.unitCode ?? '').isNotEmpty)
                              _Tag(text: line.unitCode!),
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
                                child: _Tag(
                                  text: line.maxQuantity.value > 0
                                      ? 'Qty ${line.quantity.value} of ${line.maxQuantity.value}  ✎'
                                      : 'Qty ${line.quantity.value}  ✎',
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
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(10.r),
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
                          if (line.sourceCustody == 'at_site' ||
                              line.sourceCustody == 'missing')
                            CustodyBadge(sourceCustody: line.sourceCustody),
                        ],
                      ),
                    ),
            ),

            if (rejected && line.errorMessage.value.isNotEmpty)
              Container(
                margin: EdgeInsets.fromLTRB(14.w, 0, 14.w, 10.h),
                padding: EdgeInsets.all(10.w),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(10.r),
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

            Padding(
              padding: EdgeInsets.fromLTRB(14.w, 0, 14.w, 12.h),
              child: Row(
                children: [
                  _VerdictButton(
                    label: 'OK',
                    icon: Icons.check_circle_outline_rounded,
                    selected: verdict == VerdictResult.ok,
                    bg: const Color(0xFFDCFCE7),
                    fg: const Color(0xFF15803D),
                    onTap: () => ctrl.setVerdict(line, VerdictResult.ok),
                  ),
                  8.wBox,
                  _VerdictButton(
                    label: 'Damaged',
                    icon: Icons.warning_amber_rounded,
                    selected: verdict == VerdictResult.damaged,
                    bg: const Color(0xFFFEF3C7),
                    fg: const Color(0xFFB45309),
                    onTap: () => ctrl.setVerdict(line, VerdictResult.damaged),
                  ),
                ],
              ),
            ),

            if (verdict == VerdictResult.damaged)
              _DamageForm(line: line, ctrl: ctrl),

            if (line.isBox && line.contentVerdicts.isNotEmpty)
              _BoxContents(line: line),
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
      borderRadius: BorderRadius.circular(10.r),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(10.w),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7ED),
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(color: const Color(0xFFFDBA74)),
        ),
        child: Row(
          children: [
            Icon(
              Icons.add_location_alt_outlined,
              size: 16.w,
              color: const Color(0xFFC2410C),
            ),
            6.wBox,
            Expanded(
              child: Text(
                count > 0
                    ? 'Out on $count Sites. Tap to choose the Site.'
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
        border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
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
            hint: 'For example: cracked lens, torn cover',
          ),
          10.hBox,
          Text(
            'Photos (${line.photoLocalPaths.length}/5)',
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.textH2,
            ),
          ),
          6.hBox,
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
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8.r),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Icon(
                        Icons.add_a_photo_outlined,
                        size: 20.w,
                        color: AppColors.textCaption,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BoxContents extends StatelessWidget {
  final ReceiveLine line;
  const _BoxContents({required this.line});

  @override
  Widget build(BuildContext context) {
    return Obx(() => _build(context));
  }

  Widget _build(BuildContext context) {
    final overrides = line.overrideCount;
    final boxDamaged = line.verdict.value == VerdictResult.damaged;
    final following = line.contentVerdicts
        .where((c) => c.result.value == null)
        .length;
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
                  overrides > 0
                      ? '$overrides marked'
                      : (boxDamaged
                            ? 'All marked damaged'
                            : 'All follow the box'),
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
                if (boxDamaged && following > 0)
                  Container(
                    width: double.infinity,
                    margin: EdgeInsets.only(bottom: 8.h),
                    padding: EdgeInsets.all(10.w),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(8.r),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'The Box is damaged, so its contents are marked '
                            'damaged too. Mark the contents that are fine.',
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: const Color(0xFF92400E),
                            ),
                          ),
                        ),
                        8.wBox,
                        TextButton(
                          onPressed: () {
                            for (final cv in line.contentVerdicts) {
                              if (cv.result.value == null) {
                                cv.result.value = VerdictResult.ok;
                              }
                            }
                          },
                          child: const Text('All contents OK'),
                        ),
                      ],
                    ),
                  ),
                for (final cv in line.contentVerdicts)
                  _BoxContentRow(cv: cv, boxDamaged: boxDamaged),
              ],
            ),
          ),
      ],
    );
  }
}

class _BoxContentRow extends StatelessWidget {
  final BoxContentVerdict cv;
  final bool boxDamaged;
  const _BoxContentRow({required this.cv, required this.boxDamaged});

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
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(
            color: result != null
                ? const Color(0xFFC084FC)
                : AppColors.divider,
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
                if (boxDamaged || result == VerdictResult.ok) ...[
                  _MiniButton(
                    label: 'OK',
                    selected: result == VerdictResult.ok,
                    fg: const Color(0xFF15803D),
                    bg: const Color(0xFFDCFCE7),
                    onTap: () => cv.result.value = VerdictResult.ok,
                  ),
                  6.wBox,
                ],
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
                borderRadius: BorderRadius.circular(14.r),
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

class _BottomBar extends StatelessWidget {
  final MixedWarehouseController ctrl;
  const _BottomBar({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        padding: EdgeInsets.fromLTRB(20.w, 14.h, 20.w, 10.h),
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
                  onPressed: open == 0 || ctrl.isSubmitting.value
                      ? null
                      : () => _send(context, ctrl),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: problem == null
                        ? _purple
                        : _purple.withValues(alpha: 0.55),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    open == 0
                        ? 'Scan items to send'
                        : 'Send $open item${open == 1 ? '' : 's'}',
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontFamily: context.fontBold,
                    ),
                  ),
                ),
              ),
              if (problem != null) ...[
                6.hBox,
                Text(
                  problem,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: const Color(0xFFD97706),
                  ),
                ),
              ],
            ],
          );
        }),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;
  const _Chip({
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10.r),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: fg, size: 13.w),
            3.wBox,
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5.sp,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ),
          ],
        ),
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
              if (value.value < max) value.value++;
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
          color: AppColors.surface,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.divider),
        ),
        child: Icon(icon, size: small ? 16.w : 22.w, color: AppColors.textH1),
      ),
    );
  }
}

class _RxTextField extends StatefulWidget {
  final RxString value;
  final String hint;
  const _RxTextField({required this.value, required this.hint});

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
      ),
    );
  }
}
