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
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(
              'Upload Bill Photo',
              size: 16,
              weight: FontWeight.w700,
              family: context.fontBold,
              color: AppColors.textH1,
            ),
            16.hBox,
            ListTile(
              leading: Container(
                padding: EdgeInsets.all(10.r),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.camera_alt_rounded, color: AppColors.primary),
              ),
              title: AppText('Take Photo', size: 15, family: context.fontMedium),
              onTap: () {
                Get.back();
                _pickAndUploadBill(ImageSource.camera);
              },
            ),
            ListTile(
              leading: Container(
                padding: EdgeInsets.all(10.r),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.photo_library_rounded, color: Color(0xFF10B981)),
              ),
              title: AppText('Choose from Gallery', size: 15, family: context.fontMedium),
              onTap: () {
                Get.back();
                _pickAndUploadBill(ImageSource.gallery);
              },
            ),
            8.hBox,
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDeleteBill() async {
    final confirm = await Get.dialog<bool>(
      AlertDialog(
        title: AppText('Remove Bill Photo', size: 17, weight: FontWeight.w700, family: context.fontBold),
        content: AppText('Are you sure you want to remove the bill image from this expense?', size: 14),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: AppText('Cancel', size: 14, color: AppColors.textMuted),
          ),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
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

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            // Header
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 16.h, 16.w, 12.h),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                    decoration: BoxDecoration(
                      color: _getKindColor(_expense.kind).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: AppText(
                      _expense.kind.toUpperCase(),
                      size: 11,
                      weight: FontWeight.w700,
                      family: context.fontBold,
                      color: _getKindColor(_expense.kind),
                      letterSpacing: 0.5,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                    onPressed: () => Get.back(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.divider),

            // Scrollable Content
            Expanded(
              child: ListView(
                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
                physics: const BouncingScrollPhysics(),
                children: [
                  // Label / Title
                  AppText(
                    _expense.label.isNotEmpty ? _expense.label : 'Expense Record',
                    size: 18,
                    weight: FontWeight.w700,
                    family: context.fontBold,
                    color: AppColors.textH1,
                  ),
                  16.hBox,

                  // Amount Card
                  Container(
                    padding: EdgeInsets.all(16.r),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.primary.withValues(alpha: 0.08),
                          AppColors.surface,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              'TOTAL AMOUNT',
                              size: 11,
                              weight: FontWeight.w700,
                              family: context.fontBold,
                              color: AppColors.textMuted,
                              letterSpacing: 0.5,
                            ),
                            4.hBox,
                            AppText(
                              _expense.formattedAmount,
                              size: 24,
                              weight: FontWeight.w800,
                              family: context.fontBold,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                        if (_expense.isUnpaid)
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10.r),
                              border: Border.all(color: const Color(0xFFF59E0B)),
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
                                ),
                                AppText(
                                  _expense.formattedUnpaid,
                                  size: 14,
                                  weight: FontWeight.w700,
                                  family: context.fontBold,
                                  color: const Color(0xFFB45309),
                                ),
                              ],
                            ),
                          )
                        else
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                            child: AppText(
                              'Paid in Full',
                              size: 12,
                              weight: FontWeight.w700,
                              family: context.fontBold,
                              color: const Color(0xFF059669),
                            ),
                          ),
                      ],
                    ),
                  ),
                  20.hBox,

                  // Info grid rows
                  _buildDetailRow('Category', categoryName, Icons.category_outlined),
                  _buildDetailRow('Incurred On', _expense.formattedIncurredDate, Icons.calendar_today_outlined),
                  if (siteName.isNotEmpty)
                    _buildDetailRow('Linked Site', siteName, Icons.domain_rounded),
                  if (subjectName.isNotEmpty)
                    _buildDetailRow('Linked Subject', subjectName, Icons.label_outline_rounded),
                  if (counterpartyName.isNotEmpty)
                    _buildDetailRow(
                      _expense.counterparty?.kind == 'staff' ? 'Staff Member' : 'Supplier / Vendor',
                      counterpartyName,
                      _expense.counterparty?.kind == 'staff' ? Icons.badge_outlined : Icons.person_outline_rounded,
                    ),

                  20.hBox,

                  // Bill Image Section
                  AppText(
                    'Bill Photo / Receipt',
                    size: 14,
                    weight: FontWeight.w700,
                    family: context.fontBold,
                    color: AppColors.textH1,
                  ),
                  8.hBox,
                  if (_expense.hasBill)
                    Container(
                      padding: EdgeInsets.all(12.r),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16.r),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Column(
                        children: [
                          GestureDetector(
                            onTap: () => _viewFullScreenImage(_expense.billImageUrl!),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12.r),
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
                                        child: CircularProgressIndicator(),
                                      ),
                                    ),
                                    errorWidget: (context, url, error) => Container(
                                      height: 180.h,
                                      color: AppColors.surface,
                                      child: const Center(
                                        child: Icon(Icons.broken_image_rounded, size: 48, color: AppColors.textCaption),
                                      ),
                                    ),
                                  ),
                                  Container(
                                    margin: EdgeInsets.all(8.r),
                                    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.65),
                                      borderRadius: BorderRadius.circular(8.r),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.fullscreen_rounded, size: 16.w, color: Colors.white),
                                        4.wBox,
                                        AppText('Tap to zoom', size: 11, color: Colors.white),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          10.hBox,
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                onPressed: _showImageSourcePicker,
                                icon: const Icon(Icons.refresh_rounded, size: 16, color: AppColors.primary),
                                label: AppText('Replace', size: 13, color: AppColors.primary, weight: FontWeight.w600),
                              ),
                              12.wBox,
                              TextButton.icon(
                                onPressed: _confirmDeleteBill,
                                icon: const Icon(Icons.delete_outline_rounded, size: 16, color: Colors.red),
                                label: AppText('Remove', size: 13, color: Colors.red, weight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ],
                      ),
                    )
                  else
                    InkWell(
                      onTap: _showImageSourcePicker,
                      borderRadius: BorderRadius.circular(14.r),
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: 24.h),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14.r),
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: Column(
                          children: [
                            Icon(Icons.add_photo_alternate_outlined, size: 36.w, color: AppColors.primary),
                            8.hBox,
                            AppText(
                              'Attach Bill Photo',
                              size: 14,
                              weight: FontWeight.w600,
                              family: context.fontSemiBold,
                              color: AppColors.primary,
                            ),
                            4.hBox,
                            AppText(
                              'Take a picture or upload from device',
                              size: 12,
                              color: AppColors.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  24.hBox,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String title, String value, IconData icon) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(8.r),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Icon(icon, size: 16.w, color: AppColors.textMuted),
          ),
          12.wBox,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(title, size: 11, color: AppColors.textMuted, family: context.fontRegular),
                2.hBox,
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
    );
  }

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
}
