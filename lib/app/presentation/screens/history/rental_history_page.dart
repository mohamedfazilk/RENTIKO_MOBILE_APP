import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'package:rentiko/core/theme/colors.dart';
import 'package:rentiko/shared/widgets/app_text.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../controller/rental_history_controller.dart';
import '../../../data/models/rental_history_model.dart';

class RentalHistoryPage extends StatelessWidget {
  const RentalHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.put(RentalHistoryController());

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20.w),
          color: AppColors.textH1,
          onPressed: () => Get.back(),
        ),
        centerTitle: true,
        title: Text(
          'History',
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.w800,
            color: AppColors.textH1,
            fontFamily: context.fontBold,
          ),
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => ctrl.refresh(),
        child: Obx(() {
          if (ctrl.isLoading.value) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          if (ctrl.operations.isEmpty) {
            return _buildEmptyState(context);
          }

          return ListView.builder(
            controller: ctrl.scrollController,
            padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 80.h),
            itemCount: ctrl.operations.length + (ctrl.hasMore.value ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == ctrl.operations.length) {
                return Padding(
                  padding: EdgeInsets.symmetric(vertical: 20.h),
                  child: const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primary,
                      strokeWidth: 2.5,
                    ),
                  ),
                );
              }

              final op = ctrl.operations[index];
              final isFirst = index == 0;
              final isLast =
                  index == ctrl.operations.length - 1 && !ctrl.hasMore.value;

              return _HistoryTimelineCard(
                operation: op,
                isFirst: isFirst,
                isLast: isLast,
              );
            },
          );
        }),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80.w,
              height: 80.w,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(20.r),
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.history_rounded,
                size: 40.w,
                color: const Color(0xFFCBD5E1),
              ),
            ),
            16.hBox,
            AppText(
              'No history yet',
              size: 16,
              weight: FontWeight.w700,
              color: AppColors.textH2,
              family: context.fontBold,
            ),
            6.hBox,
            AppText(
              'Operations will appear here once\nsubmissions are accepted.',
              size: 13,
              color: AppColors.textCaption,
              family: context.fontRegular,
              align: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Timeline Card Widget ──────────────────────────────────────────────────────
class _HistoryTimelineCard extends StatelessWidget {
  final RentalHistoryOperation operation;
  final bool isFirst;
  final bool isLast;

  const _HistoryTimelineCard({
    required this.operation,
    required this.isFirst,
    required this.isLast,
  });

  Color get _kindColor {
    switch (operation.kind) {
      case 'rental_items':
        return const Color(0xFF2563EB);
      case 'return':
        return const Color(0xFFEA580C);
      case 'warehouse':
        return const Color(0xFF7C3AED);
      default:
        return const Color(0xFF64748B);
    }
  }

  IconData get _kindIcon {
    switch (operation.kind) {
      case 'rental_items':
        return Icons.local_shipping_outlined;
      case 'return':
        return Icons.verified_user_outlined;
      case 'warehouse':
        return Icons.warehouse_outlined;
      default:
        return Icons.history_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat(
      'MMM dd, yyyy',
    ).format(operation.committedAt.toLocal());
    final timeStr = DateFormat(
      'hh:mm a',
    ).format(operation.committedAt.toLocal());

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Timeline Rail ──
          SizedBox(
            width: 36.w,
            child: Column(
              children: [
                // Top line
                if (!isFirst)
                  Expanded(
                    child: Container(width: 2, color: const Color(0xFFE2E8F0)),
                  )
                else
                  Expanded(child: Container()),

                // Dot
                Container(
                  width: 14.w,
                  height: 14.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _kindColor.withValues(alpha: 0.15),
                    border: Border.all(color: _kindColor, width: 2.5),
                  ),
                ),

                // Bottom line
                if (!isLast)
                  Expanded(
                    child: Container(width: 2, color: const Color(0xFFE2E8F0)),
                  )
                else
                  Expanded(child: Container()),
              ],
            ),
          ),
          8.wBox,

          // ── Card ──
          Expanded(
            child: Container(
              margin: EdgeInsets.only(bottom: 12.h),
              padding: EdgeInsets.all(14.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: const Color(0xFFF1F5F9)),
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
                  // ── Header Row ──
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(8.w),
                        decoration: BoxDecoration(
                          color: _kindColor.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Icon(_kindIcon, color: _kindColor, size: 18.w),
                      ),
                      10.wBox,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              operation.kindLabel,
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textH1,
                                fontFamily: context.fontBold,
                              ),
                            ),
                            2.hBox,
                            Text(
                              '$dateStr · $timeStr',
                              style: TextStyle(
                                fontSize: 11.sp,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Line count badge
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 3.h,
                        ),
                        decoration: BoxDecoration(
                          color: _kindColor.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Text(
                          '${operation.lines.length} item${operation.lines.length != 1 ? 's' : ''}',
                          style: TextStyle(
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w700,
                            color: _kindColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  10.hBox,

                  // ── Actor ──
                  Row(
                    children: [
                      Icon(
                        Icons.person_outline_rounded,
                        size: 14.w,
                        color: AppColors.textCaption,
                      ),
                      4.wBox,
                      Expanded(
                        child: Text(
                          operation.actor.name,
                          style: TextStyle(
                            fontSize: 11.sp,
                            color: AppColors.textCaption,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  10.hBox,

                  // ── Divider ──
                  Container(height: 1, color: const Color(0xFFF1F5F9)),
                  10.hBox,

                  // ── Line Items ──
                  ...operation.lines.map(
                    (line) => _buildLineItem(context, line),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLineItem(BuildContext context, RentalHistoryLine line) {
    final verdictColor = _verdictColor(line.verdict);
    final verdictLabel = _verdictLabel(line.verdict);
    final hasDamage = line.damageRecords.isNotEmpty;

    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Product icon
              Container(
                width: 32.w,
                height: 32.w,
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                alignment: Alignment.center,
                child: Icon(
                  line.kind == 'unit' || line.kind == 'unit_product'
                      ? Icons.sell_outlined
                      : Icons.inventory_2_outlined,
                  size: 16.w,
                  color: AppColors.textCaption,
                ),
              ),
              8.wBox,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      line.productName,
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textH1,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    2.hBox,
                    Row(
                      children: [
                        if (line.unitCode != null &&
                            line.unitCode!.isNotEmpty) ...[
                          Flexible(
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 4.w,
                                vertical: 1.h,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(4.r),
                                border: Border.all(
                                  color: const Color(0xFFE2E8F0),
                                ),
                              ),
                              child: Text(
                                line.unitCode!,
                                style: TextStyle(
                                  fontSize: 9.sp,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textH2,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          4.wBox,
                        ],
                        Flexible(
                          child: Text(
                            line.productCode,
                            style: TextStyle(
                              fontSize: 10.sp,
                              color: AppColors.textMuted,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              6.wBox,
              // Quantity badge
              Container(
                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(6.r),
                ),
                child: Text(
                  '×${line.quantity}',
                  style: TextStyle(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textH2,
                  ),
                ),
              ),
              6.wBox,
              // Verdict chip
              if (verdictLabel.isNotEmpty)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                  decoration: BoxDecoration(
                    color: verdictColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6.r),
                  ),
                  child: Text(
                    verdictLabel,
                    style: TextStyle(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w700,
                      color: verdictColor,
                    ),
                  ),
                ),
            ],
          ),

          // ── Damage Records ──
          if (hasDamage)
            ...line.damageRecords.map(
              (dmg) => Padding(
                padding: EdgeInsets.only(left: 40.w, top: 4.h),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 6.h,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(8.r),
                    border: Border.all(
                      color: const Color(0xFFFED7AA),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 14.w,
                        color: const Color(0xFFEA580C),
                      ),
                      6.wBox,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Damage Report',
                              style: TextStyle(
                                fontSize: 10.sp,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFFEA580C),
                              ),
                            ),
                            if (dmg.description.isNotEmpty) ...[
                              2.hBox,
                              Text(
                                dmg.description,
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  color: const Color(0xFF9A3412),
                                  height: 1.3,
                                ),
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                            if (dmg.evidence.isNotEmpty) ...[
                              4.hBox,
                              Row(
                                children: [
                                  Icon(
                                    Icons.photo_camera_outlined,
                                    size: 12.w,
                                    color: const Color(
                                      0xFFEA580C,
                                    ).withValues(alpha: 0.6),
                                  ),
                                  3.wBox,
                                  Text(
                                    '${dmg.evidence.length} photo${dmg.evidence.length != 1 ? 's' : ''} attached',
                                    style: TextStyle(
                                      fontSize: 9.sp,
                                      color: const Color(
                                        0xFFEA580C,
                                      ).withValues(alpha: 0.7),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            6.hBox,
                            Obx(() {
                              final isUploadingThis =
                                  Get.find<RentalHistoryController>()
                                      .uploadingDamageReportId
                                      .value ==
                                  dmg.damageReportId;
                              final deletingId =
                                  Get.find<RentalHistoryController>()
                                      .deletingPhotoId
                                      .value;

                              return Wrap(
                                spacing: 6.w,
                                runSpacing: 6.h,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  ...List.generate(dmg.evidenceItems.length, (
                                    imgIndex,
                                  ) {
                                    final ev = dmg.evidenceItems[imgIndex];
                                    final imgUrl = ev.imageUrl;
                                    final isDeletingThis =
                                        deletingId == ev.evidenceId;

                                    return Stack(
                                      children: [
                                        GestureDetector(
                                          onTap: () => _openImageViewer(
                                            context,
                                            dmg.evidence,
                                            imgIndex,
                                          ),
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              6.r,
                                            ),
                                            child: CachedNetworkImage(
                                              imageUrl: imgUrl,
                                              width: 48.w,
                                              height: 48.w,
                                              fit: BoxFit.cover,
                                              placeholder: (context, url) =>
                                                  Container(
                                                    width: 48.w,
                                                    height: 48.w,
                                                    color: const Color(
                                                      0xFFFED7AA,
                                                    ).withValues(alpha: 0.3),
                                                    child: const Center(
                                                      child: SizedBox(
                                                        width: 14,
                                                        height: 14,
                                                        child:
                                                            CircularProgressIndicator(
                                                              strokeWidth: 2,
                                                              color: Color(
                                                                0xFFEA580C,
                                                              ),
                                                            ),
                                                      ),
                                                    ),
                                                  ),
                                              errorWidget:
                                                  (
                                                    context,
                                                    url,
                                                    error,
                                                  ) => Container(
                                                    width: 48.w,
                                                    height: 48.w,
                                                    color: const Color(
                                                      0xFFFED7AA,
                                                    ).withValues(alpha: 0.5),
                                                    child: Icon(
                                                      Icons
                                                          .broken_image_outlined,
                                                      size: 18.w,
                                                      color: const Color(
                                                        0xFFEA580C,
                                                      ),
                                                    ),
                                                  ),
                                            ),
                                          ),
                                        ),
                                        if (ev.evidenceId.isNotEmpty)
                                          Positioned(
                                            top: 2.w,
                                            right: 2.w,
                                            child: InkWell(
                                              onTap: isDeletingThis
                                                  ? null
                                                  : () => _confirmDeletePhoto(
                                                      context,
                                                      dmg.damageReportId,
                                                      ev.evidenceId,
                                                    ),
                                              child: Container(
                                                padding: EdgeInsets.all(2.w),
                                                decoration: const BoxDecoration(
                                                  color: Color(0xCCDC2626),
                                                  shape: BoxShape.circle,
                                                ),
                                                child: isDeletingThis
                                                    ? SizedBox(
                                                        width: 10.w,
                                                        height: 10.w,
                                                        child:
                                                            const CircularProgressIndicator(
                                                              strokeWidth: 1.5,
                                                              color:
                                                                  Colors.white,
                                                            ),
                                                      )
                                                    : Icon(
                                                        Icons.close_rounded,
                                                        size: 10.w,
                                                        color: Colors.white,
                                                      ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    );
                                  }),
                                  InkWell(
                                    onTap: isUploadingThis
                                        ? null
                                        : () => _showAddPhotoModal(
                                            context,
                                            dmg.damageReportId,
                                          ),
                                    child: Container(
                                      width: 48.w,
                                      height: 48.w,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(
                                          6.r,
                                        ),
                                        border: Border.all(
                                          color: const Color(
                                            0xFFEA580C,
                                          ).withValues(alpha: 0.4),
                                          style: BorderStyle.solid,
                                        ),
                                      ),
                                      child: isUploadingThis
                                          ? const Center(
                                              child: SizedBox(
                                                width: 16,
                                                height: 16,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      color: Color(0xFFEA580C),
                                                    ),
                                              ),
                                            )
                                          : Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Icon(
                                                  Icons.add_a_photo_outlined,
                                                  size: 14.w,
                                                  color: const Color(
                                                    0xFFEA580C,
                                                  ),
                                                ),
                                                2.hBox,
                                                Text(
                                                  'Add photo',
                                                  style: TextStyle(
                                                    fontSize: 7.5.sp,
                                                    fontWeight: FontWeight.w700,
                                                    color: const Color(
                                                      0xFFEA580C,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                    ),
                                  ),
                                ],
                              );
                            }),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showAddPhotoModal(BuildContext context, String damageReportId) {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 16.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Add Damage Photo',
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textH1,
                  ),
                ),
                12.hBox,
                ListTile(
                  leading: const Icon(
                    Icons.camera_alt_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text('Take Photo (Camera)'),
                  onTap: () {
                    Get.back();
                    if (Get.isRegistered<RentalHistoryController>()) {
                      Get.find<RentalHistoryController>()
                          .addPhotoToDamageRecord(
                            damageReportId,
                            source: ImageSource.camera,
                          );
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.photo_library_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text('Choose from Gallery'),
                  onTap: () {
                    Get.back();
                    if (Get.isRegistered<RentalHistoryController>()) {
                      Get.find<RentalHistoryController>()
                          .addPhotoToDamageRecord(
                            damageReportId,
                            source: ImageSource.gallery,
                          );
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _confirmDeletePhoto(
    BuildContext context,
    String damageReportId,
    String photoId,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Delete Photo',
          style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w700),
        ),
        content: const Text(
          'Are you sure you want to remove this damage photo?',
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Get.back();
              if (Get.isRegistered<RentalHistoryController>()) {
                Get.find<RentalHistoryController>().deleteDamagePhoto(
                  damageReportId,
                  photoId,
                );
              }
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _openImageViewer(
    BuildContext context,
    List<String> images,
    int initialIndex,
  ) {
    showDialog(
      context: context,
      builder: (ctx) {
        final pageController = PageController(initialPage: initialIndex);
        final currentIdx = initialIndex.obs;

        return Dialog(
          backgroundColor: Colors.black.withValues(alpha: 0.95),
          insetPadding: EdgeInsets.zero,
          child: Stack(
            children: [
              PageView.builder(
                controller: pageController,
                itemCount: images.length,
                onPageChanged: (idx) => currentIdx.value = idx,
                itemBuilder: (context, index) {
                  return InteractiveViewer(
                    minScale: 0.5,
                    maxScale: 4.0,
                    child: Center(
                      child: CachedNetworkImage(
                        imageUrl: images[index],
                        fit: BoxFit.contain,
                        placeholder: (context, url) => const Center(
                          child: CircularProgressIndicator(color: Colors.white),
                        ),
                        errorWidget: (context, url, error) => const Center(
                          child: Icon(
                            Icons.broken_image_rounded,
                            color: Colors.white70,
                            size: 48,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              Positioned(
                top: 40.h,
                right: 16.w,
                child: IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ),
              if (images.length > 1)
                Positioned(
                  top: 45.h,
                  left: 20.w,
                  child: Obx(
                    () => Text(
                      '${currentIdx.value + 1} / ${images.length}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Color _verdictColor(String? verdict) {
    switch (verdict) {
      case 'okay':
        return const Color(0xFF16A34A);
      case 'damaged':
        return const Color(0xFFEA580C);
      case 'missing':
        return const Color(0xFFDC2626);
      default:
        return const Color(0xFF64748B);
    }
  }

  String _verdictLabel(String? verdict) {
    switch (verdict) {
      case 'okay':
        return 'OK';
      case 'damaged':
        return 'Damaged';
      case 'missing':
        return 'Missing';
      default:
        return '';
    }
  }
}
