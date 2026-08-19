import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'package:rentiko/core/theme/colors.dart';
import 'package:rentiko/shared/widgets/app_text.dart';
import 'package:rentiko/app/data/models/expense_model.dart';
import 'package:rentiko/app/presentation/controller/expenses_controller.dart';

void showExpenseDetailSheet(BuildContext context, ExpenseModel expense) {
  Get.bottomSheet(
    ExpenseDetailSheet(expense: expense),
    isScrollControlled: true,
    isDismissible: true,
    backgroundColor: Colors.transparent,
  );
}

class ExpenseDetailSheet extends StatefulWidget {
  const ExpenseDetailSheet({super.key, required this.expense});
  final ExpenseModel expense;

  @override
  State<ExpenseDetailSheet> createState() => _ExpenseDetailSheetState();
}

class _ExpenseDetailSheetState extends State<ExpenseDetailSheet> {
  final ExpensesController ctrl = Get.find<ExpensesController>();
  late ExpenseModel _expense;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _expense = widget.expense;
  }

  Future<void> _pickAndUploadBill(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (picked != null) {
        final success = await ctrl.uploadBill(_expense.id, picked.path);
        if (success) {
          final updated = ctrl.allExpenses.firstWhereOrNull((e) => e.id == _expense.id);
          if (updated != null) {
            setState(() {
              _expense = updated;
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Error uploading bill: $e');
    }
  }

  void _showImageSourcePicker() {
    Get.bottomSheet(
      Container(
        padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 20.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
            ),
            16.hBox,
            AppText(
              'Upload Bill Photo',
              size: 16,
              weight: FontWeight.w700,
              family: context.fontBold,
              color: AppColors.textH1,
            ),
            16.hBox,
            _sourceOption(
              icon: Icons.camera_alt_rounded,
              iconColor: AppColors.primary,
              iconBg: AppColors.primary.withValues(alpha: 0.08),
              title: 'Take Photo',
              subtitle: 'Use your camera',
              onTap: () {
                Get.back();
                _pickAndUploadBill(ImageSource.camera);
              },
            ),
            8.hBox,
            _sourceOption(
              icon: Icons.photo_library_rounded,
              iconColor: const Color(0xFF10B981),
              iconBg: const Color(0xFF10B981).withValues(alpha: 0.08),
              title: 'Choose from Gallery',
              subtitle: 'Select from your photos',
              onTap: () {
                Get.back();
                _pickAndUploadBill(ImageSource.gallery);
              },
            ),
            12.hBox,
          ],
        ),
      ),
    );
  }

  Widget _sourceOption({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(10.r),
              decoration: BoxDecoration(
                color: iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 20.w),
            ),
            14.wBox,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(title, size: 14, weight: FontWeight.w600, family: context.fontBold, color: AppColors.textH1),
                  2.hBox,
                  AppText(subtitle, size: 12, color: AppColors.textMuted, family: context.fontRegular),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: AppColors.textCaption, size: 20.w),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDeleteBill() async {
    final confirm = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
        title: AppText('Remove Bill Photo', size: 17, weight: FontWeight.w700, family: context.fontBold),
        content: AppText('Are you sure you want to remove the bill image from this expense?', size: 14),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: AppText('Cancel', size: 14, color: AppColors.textMuted),
          ),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
            ),
            child: AppText('Remove', size: 14, color: Colors.white, weight: FontWeight.w700),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final success = await ctrl.deleteBill(_expense.id);
      if (success) {
        setState(() {
          _expense = _expense.copyWith(billImageUrl: null);
        });
      }
    }
  }

  void _viewFullScreenImage(String imageUrl) {
    Get.to(
      () => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          iconTheme: const IconThemeData(color: Colors.white),
          title: const Text('Bill Photo', style: TextStyle(color: Colors.white)),
        ),
        body: Center(
          child: InteractiveViewer(
            panEnabled: true,
            boundaryMargin: const EdgeInsets.all(20),
            minScale: 0.5,
            maxScale: 4.0,
            child: CachedNetworkImage(
              imageUrl: imageUrl,
              fit: BoxFit.contain,
              placeholder: (context, url) => const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
              errorWidget: (context, url, error) => const Center(
                child: Icon(Icons.broken_image_rounded, size: 64, color: Colors.white54),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categoryName = ctrl.getCategoryName(_expense.categoryId);
    final siteName = ctrl.getSiteName(_expense.siteId);
    final subjectName = ctrl.getSubjectName(_expense.subjectId);
    final counterpartyName = ctrl.getCounterpartyName(_expense.counterparty);
    final kindColor = _getKindColor(_expense.kind);
    final kindIcon = _getKindIcon(_expense.kind);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            // ── Drag Handle ──────────────────────────────
            Padding(
              padding: EdgeInsets.only(top: 12.h, bottom: 4.h),
              child: Center(
                child: Container(
                  width: 36.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              ),
            ),

            // ── Header: Kind + Close ─────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 8.h, 8.w, 8.h),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                    decoration: BoxDecoration(
                      color: kindColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(kindIcon, size: 14.w, color: kindColor),
                        6.wBox,
                        AppText(
                          ctrl.getKindLabel(_expense.kind),
                          size: 12,
                          weight: FontWeight.w700,
                          family: context.fontBold,
                          color: kindColor,
                        ),
                      ],
                    ),
                  ),
                  8.wBox,
                  AppText(
                    _expense.formattedIncurredDate,
                    size: 12,
                    color: AppColors.textCaption,
                    family: context.fontRegular,
                  ),
                  const Spacer(),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: AppColors.textMuted, size: 22.w),
                    onPressed: () => Get.back(),
                    splashRadius: 20,
                  ),
                ],
              ),
            ),

            // ── Scrollable Content ───────────────────────
            Expanded(
              child: ListView(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                physics: const BouncingScrollPhysics(),
                children: [
                  // ── Title ─────────────────────
                  AppText(
                    _expense.label.isNotEmpty ? _expense.label : 'Expense Record',
                    size: 20,
                    weight: FontWeight.w800,
                    family: context.fontBold,
                    color: AppColors.textH1,
                    letterSpacing: -0.3,
                  ),
                  16.hBox,

                  // ── Amount Section ────────────
                  Container(
                    padding: EdgeInsets.all(16.r),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16.r),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AppText(
                                    'Total Amount',
                                    size: 12,
                                    color: AppColors.textMuted,
                                    family: context.fontRegular,
                                  ),
                                  4.hBox,
                                  AppText(
                                    _expense.formattedAmount,
                                    size: 28,
                                    weight: FontWeight.w800,
                                    family: context.fontBold,
                                    color: AppColors.textH1,
                                    letterSpacing: -0.5,
                                  ),
                                ],
                              ),
                            ),
                            // Status badge
                            _buildPaymentStatus(),
                          ],
                        ),
                        if (_expense.isUnpaid) ...[
                          12.hBox,
                          // Progress bar
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4.r),
                            child: LinearProgressIndicator(
                              value: _expense.amountPaise > 0
                                  ? (_expense.amountPaise - _expense.unpaidPaise) / _expense.amountPaise
                                  : 0,
                              backgroundColor: const Color(0xFFFDE68A),
                              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF10B981)),
                              minHeight: 6.h,
                            ),
                          ),
                          8.hBox,
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              AppText(
                                'Paid: ${_expense.formattedAmount.replaceAll(_expense.formattedAmount, '₹${((_expense.amountPaise - _expense.unpaidPaise) / 100).toStringAsFixed(_expense.amountPaise - _expense.unpaidPaise == 0 ? 0 : 0)}')}',
                                size: 11,
                                color: const Color(0xFF059669),
                                family: context.fontMedium,
                              ),
                              AppText(
                                'Unpaid: ${_expense.formattedUnpaid}',
                                size: 11,
                                color: const Color(0xFFB45309),
                                weight: FontWeight.w600,
                                family: context.fontBold,
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  20.hBox,

                  // ── Details Grid ──────────────
                  _buildInfoTile(
                    icon: Icons.label_outline_rounded,
                    iconColor: const Color(0xFF8B5CF6),
                    title: 'Category',
                    value: categoryName,
                  ),
                  if (siteName.isNotEmpty)
                    _buildInfoTile(
                      icon: Icons.location_on_outlined,
                      iconColor: AppColors.primary,
                      title: 'Site',
                      value: siteName,
                    ),
                  if (subjectName.isNotEmpty)
                    _buildInfoTile(
                      icon: Icons.subject_rounded,
                      iconColor: const Color(0xFF6366F1),
                      title: 'Subject',
                      value: subjectName,
                    ),
                  if (counterpartyName.isNotEmpty)
                    _buildInfoTile(
                      icon: Icons.storefront_outlined,
                      iconColor: const Color(0xFFF59E0B),
                      title: 'Supplier / Party',
                      value: counterpartyName,
                    ),

                  20.hBox,

                  // ── Bill Section ──────────────
                  Row(
                    children: [
                      Icon(Icons.receipt_long_outlined, size: 18.w, color: AppColors.textMuted),
                      8.wBox,
                      AppText(
                        'Bill / Receipt',
                        size: 14,
                        weight: FontWeight.w700,
                        family: context.fontBold,
                        color: AppColors.textH1,
                      ),
                    ],
                  ),
                  12.hBox,

                  if (_expense.hasBill)
                    _buildBillPreview()
                  else
                    _buildUploadPrompt(),

                  24.hBox,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Payment Status Badge ──────────────────────────────────
  Widget _buildPaymentStatus() {
    if (_expense.isUnpaid) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF3C7),
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            AppText(
              'UNPAID',
              size: 10,
              weight: FontWeight.w700,
              family: context.fontBold,
              color: const Color(0xFFD97706),
              letterSpacing: 0.5,
            ),
            2.hBox,
            AppText(
              _expense.formattedUnpaid,
              size: 16,
              weight: FontWeight.w800,
              family: context.fontBold,
              color: const Color(0xFFB45309),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_rounded, size: 16.w, color: const Color(0xFF10B981)),
          6.wBox,
          AppText(
            'Fully Paid',
            size: 12,
            weight: FontWeight.w700,
            family: context.fontBold,
            color: const Color(0xFF059669),
          ),
        ],
      ),
    );
  }

  // ── Info Tile (single row) ────────────────────────────────
  Widget _buildInfoTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 2.h),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: AppColors.divider.withValues(alpha: 0.5), width: 0.5),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(8.r),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Icon(icon, size: 16.w, color: iconColor),
            ),
            14.wBox,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    title,
                    size: 11,
                    color: AppColors.textCaption,
                    family: context.fontRegular,
                  ),
                  3.hBox,
                  AppText(
                    value,
                    size: 14,
                    weight: FontWeight.w600,
                    family: context.fontSemiBold,
                    color: AppColors.textH1,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Bill Preview with actions ─────────────────────────────
  Widget _buildBillPreview() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Column(
        children: [
          // Image
          GestureDetector(
            onTap: () => _viewFullScreenImage(_expense.billImageUrl!),
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(top: Radius.circular(14.r)),
              child: Stack(
                alignment: Alignment.bottomRight,
                children: [
                  CachedNetworkImage(
                    imageUrl: _expense.billImageUrl!,
                    height: 180.h,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      height: 180.h,
                      color: AppColors.surface,
                      child: const Center(
                        child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2),
                      ),
                    ),
                    errorWidget: (context, url, error) => Container(
                      height: 180.h,
                      color: AppColors.surface,
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.broken_image_outlined, size: 36.w, color: AppColors.textCaption),
                            8.hBox,
                            AppText('Image unavailable', size: 12, color: AppColors.textCaption),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Container(
                    margin: EdgeInsets.all(10.r),
                    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.fullscreen_rounded, size: 14.w, color: Colors.white),
                        4.wBox,
                        AppText('Tap to zoom', size: 10, color: Colors.white, family: context.fontMedium),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Actions
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 8.h),
            child: Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: _showImageSourcePicker,
                    icon: Icon(Icons.refresh_rounded, size: 16.w, color: AppColors.primary),
                    label: AppText('Replace', size: 12, color: AppColors.primary, weight: FontWeight.w600),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 8.h),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
                    ),
                  ),
                ),
                Container(width: 1, height: 20.h, color: AppColors.divider),
                Expanded(
                  child: TextButton.icon(
                    onPressed: _confirmDeleteBill,
                    icon: Icon(Icons.delete_outline_rounded, size: 16.w, color: const Color(0xFFEF4444)),
                    label: AppText('Remove', size: 12, color: const Color(0xFFEF4444), weight: FontWeight.w600),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 8.h),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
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

  // ── Upload Prompt ─────────────────────────────────────────
  Widget _buildUploadPrompt() {
    return InkWell(
      onTap: _showImageSourcePicker,
      borderRadius: BorderRadius.circular(14.r),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 28.h),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: AppColors.divider,
            style: BorderStyle.solid,
          ),
        ),
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.all(12.r),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.add_photo_alternate_outlined, size: 28.w, color: AppColors.primary),
            ),
            12.hBox,
            AppText(
              'Attach Bill Photo',
              size: 14,
              weight: FontWeight.w600,
              family: context.fontBold,
              color: AppColors.primary,
            ),
            4.hBox,
            AppText(
              'Take a photo or choose from gallery',
              size: 12,
              color: AppColors.textMuted,
              family: context.fontRegular,
            ),
          ],
        ),
      ),
    );
  }

  // ── Color & Icon helpers ──────────────────────────────────
  Color _getKindColor(String kind) {
    switch (kind.toLowerCase()) {
      case 'labour':
        return const Color(0xFF6366F1);
      case 'operating':
        return const Color(0xFF2563EB);
      case 'asset_purchase':
        return const Color(0xFF10B981);
      case 'loan_repayment':
        return const Color(0xFFF59E0B);
      case 'owner_drawing':
        return const Color(0xFF8B5CF6);
      case 'tax':
        return const Color(0xFFEF4444);
      default:
        return const Color(0xFF64748B);
    }
  }

  IconData _getKindIcon(String kind) {
    switch (kind.toLowerCase()) {
      case 'labour':
        return Icons.engineering_outlined;
      case 'operating':
        return Icons.settings_outlined;
      case 'asset_purchase':
        return Icons.shopping_cart_outlined;
      case 'loan_repayment':
        return Icons.account_balance_outlined;
      case 'owner_drawing':
        return Icons.account_balance_wallet_outlined;
      case 'tax':
        return Icons.gavel_outlined;
      default:
        return Icons.receipt_long_outlined;
    }
  }
}
