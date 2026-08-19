import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'package:rentiko/core/theme/colors.dart';
import 'package:rentiko/shared/widgets/app_text.dart';
import 'package:rentiko/app/presentation/controller/expenses_controller.dart';
import 'package:rentiko/app/data/models/site_model.dart';
import 'package:rentiko/app/data/models/customer_party_model.dart';

void showRecordExpenseSheet(BuildContext context) {
  Get.bottomSheet(
    const RecordExpenseSheet(),
    isScrollControlled: true,
    isDismissible: true,
    enableDrag: true,
    backgroundColor: Colors.transparent,
  );
}

class RecordExpenseSheet extends StatefulWidget {
  const RecordExpenseSheet({super.key});

  @override
  State<RecordExpenseSheet> createState() => _RecordExpenseSheetState();
}

class _RecordExpenseSheetState extends State<RecordExpenseSheet> {
  final ExpensesController ctrl = Get.find<ExpensesController>();
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _amountCtrl = TextEditingController();
  final TextEditingController _labelCtrl = TextEditingController();
  final TextEditingController _notesCtrl = TextEditingController();

  DateTime _incurredOn = DateTime.now();
  String? _selectedCategoryId;
  bool _showMoreDetails = false;

  String? _selectedSubjectId;
  String? _selectedSiteId;
  String _counterpartyKind = 'none';
  String? _selectedPartyId;
  String? _selectedStaffUserId;

  File? _billImageFile;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    if (ctrl.categories.isNotEmpty) {
      _selectedCategoryId = ctrl.categories.first.id;
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _labelCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (picked != null) {
        setState(() {
          _billImageFile = File(picked.path);
        });
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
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
              'Select Bill Photo Source',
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
                _pickImage(ImageSource.camera);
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
                _pickImage(ImageSource.gallery);
              },
            ),
            8.hBox,
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCategoryId == null || _selectedCategoryId!.isEmpty) {
      Get.snackbar('Validation', 'Please choose an expense category');
      return;
    }

    final amount = double.tryParse(_amountCtrl.text.trim()) ?? 0.0;
    if (amount <= 0) {
      Get.snackbar('Validation', 'Please enter a valid amount');
      return;
    }

    final success = await ctrl.recordExpense(
      amountRupees: amount,
      incurredOn: _incurredOn,
      categoryId: _selectedCategoryId!,
      label: _labelCtrl.text.trim(),
      subjectId: _selectedSubjectId,
      siteId: _selectedSiteId,
      counterpartyKind: _counterpartyKind,
      partyId: _counterpartyKind == 'party' ? _selectedPartyId : null,
      staffUserId: _counterpartyKind == 'staff' ? _selectedStaffUserId : null,
      notes: _notesCtrl.text.trim().isNotEmpty ? _notesCtrl.text.trim() : null,
      billFilePath: _billImageFile?.path,
    );

    if (success) {
      Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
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
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Padding(
                padding: EdgeInsets.fromLTRB(20.w, 16.h, 16.w, 12.h),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            'Record expense',
                            size: 19,
                            weight: FontWeight.w700,
                            family: context.fontBold,
                            color: AppColors.textH1,
                          ),
                          4.hBox,
                          AppText(
                            'Add a cost to the expense ledger.',
                            size: 13,
                            color: AppColors.textMuted,
                            family: context.fontRegular,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                      onPressed: () => Get.back(),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.divider),

              // Form fields scrollable
              Flexible(
                child: ListView(
                  padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  children: [
                    // Field 1: Amount
                    _buildFieldLabel('How much did you spend? (rupees) *'),
                    6.hBox,
                    TextFormField(
                      controller: _amountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontFamily: context.fontBold,
                        color: AppColors.textH1,
                      ),
                      decoration: InputDecoration(
                        prefixIcon: Padding(
                          padding: EdgeInsets.only(left: 14.w, right: 8.w),
                          child: AppText(
                            '₹',
                            size: 18,
                            weight: FontWeight.w700,
                            family: context.fontBold,
                            color: AppColors.primary,
                          ),
                        ),
                        prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                        hintText: '0.00',
                        hintStyle: TextStyle(
                          color: AppColors.textCaption,
                          fontSize: 15.sp,
                          fontFamily: context.fontRegular,
                        ),
                        filled: true,
                        fillColor: AppColors.surface,
                        contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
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
                          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                        ),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Please enter an amount';
                        }
                        final parsed = double.tryParse(val.trim());
                        if (parsed == null || parsed <= 0) {
                          return 'Amount must be greater than 0';
                        }
                        return null;
                      },
                    ),
                    16.hBox,

                    // Field 2: Label / Spent On
                    _buildFieldLabel('What did you spend on? *'),
                    6.hBox,
                    TextFormField(
                      controller: _labelCtrl,
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontFamily: context.fontRegular,
                        color: AppColors.textH1,
                      ),
                      decoration: InputDecoration(
                        hintText: 'e.g. Fuel, Transport, Hotel, Maintenance...',
                        hintStyle: TextStyle(
                          color: AppColors.textCaption,
                          fontSize: 14.sp,
                          fontFamily: context.fontRegular,
                        ),
                        filled: true,
                        fillColor: AppColors.surface,
                        contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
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
                          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                        ),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Please enter what you spent on';
                        }
                        return null;
                      },
                    ),
                    16.hBox,

                    // Row: Date & Category
                    Row(
                      children: [
                        // Field 3: When did this cost happen?
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildFieldLabel('When did this happen?'),
                              6.hBox,
                              InkWell(
                                onTap: _pickIncurredDate,
                                borderRadius: BorderRadius.circular(12.r),
                                child: Container(
                                  padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 13.h),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(12.r),
                                    border: Border.all(color: AppColors.divider),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.calendar_today_rounded,
                                        size: 16.w,
                                        color: AppColors.primary,
                                      ),
                                      8.wBox,
                                      Expanded(
                                        child: AppText(
                                          DateFormat('dd MMM yyyy').format(_incurredOn),
                                          size: 13,
                                          weight: FontWeight.w600,
                                          family: context.fontSemiBold,
                                          color: AppColors.textH1,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        12.wBox,

                        // Field 4: Which category fits?
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildFieldLabel('Which category fits? *'),
                              6.hBox,
                              Obx(() {
                                if (ctrl.categories.isEmpty) {
                                  return Container(
                                    padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 13.h),
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      borderRadius: BorderRadius.circular(12.r),
                                      border: Border.all(color: AppColors.divider),
                                    ),
                                    child: AppText('Loading...', size: 13, color: AppColors.textMuted),
                                  );
                                }
                                return Container(
                                  padding: EdgeInsets.symmetric(horizontal: 12.w),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(12.r),
                                    border: Border.all(color: AppColors.divider),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: _selectedCategoryId,
                                      isExpanded: true,
                                      icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textMuted),
                                      hint: AppText('Choose category', size: 13, color: AppColors.textCaption),
                                      items: ctrl.categories.map((cat) {
                                        return DropdownMenuItem<String>(
                                          value: cat.id,
                                          child: AppText(
                                            cat.name,
                                            size: 13,
                                            weight: FontWeight.w600,
                                            family: context.fontSemiBold,
                                            color: AppColors.textH1,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        );
                                      }).toList(),
                                      onChanged: (val) {
                                        setState(() {
                                          _selectedCategoryId = val;
                                        });
                                      },
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      ],
                    ),
                    20.hBox,

                    // Expandable "More details" Accordion
                    InkWell(
                      onTap: () {
                        setState(() {
                          _showMoreDetails = !_showMoreDetails;
                        });
                      },
                      borderRadius: BorderRadius.circular(10.r),
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(10.r),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _showMoreDetails
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              size: 20.w,
                              color: AppColors.primary,
                            ),
                            8.wBox,
                            AppText(
                              'More details',
                              size: 14,
                              weight: FontWeight.w700,
                              family: context.fontBold,
                              color: AppColors.primary,
                            ),
                            const Spacer(),
                            AppText(
                              _showMoreDetails ? 'Hide' : 'Show',
                              size: 12,
                              color: AppColors.primary,
                              family: context.fontMedium,
                            ),
                          ],
                        ),
                      ),
                    ),

                    if (_showMoreDetails) ...[
                      16.hBox,

                      // Subject: "What is this cost linked to?"
                      _buildFieldLabel('What is this cost linked to?'),
                      6.hBox,
                      Obx(() {
                        return Container(
                          padding: EdgeInsets.symmetric(horizontal: 12.w),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12.r),
                            border: Border.all(color: AppColors.divider),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String?>(
                              value: _selectedSubjectId,
                              isExpanded: true,
                              icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textMuted),
                              hint: AppText('No subject', size: 14, color: AppColors.textMuted),
                              items: [
                                DropdownMenuItem<String?>(
                                  value: null,
                                  child: AppText('No subject', size: 14, color: AppColors.textMuted),
                                ),
                                ...ctrl.subjects.map((sub) {
                                  return DropdownMenuItem<String?>(
                                    value: sub.id,
                                    child: AppText(
                                      sub.label,
                                      size: 14,
                                      weight: FontWeight.w600,
                                      family: context.fontSemiBold,
                                      color: AppColors.textH1,
                                    ),
                                  );
                                }),
                              ],
                              onChanged: (val) {
                                setState(() {
                                  _selectedSubjectId = val;
                                });
                              },
                            ),
                          ),
                        );
                      }),
                      16.hBox,

                      // Site: "Which Site is this for?"
                      _buildFieldLabel('Which Site is this for?'),
                      6.hBox,
                      Obx(() {
                        final selectedSite = ctrl.sites.firstWhereOrNull((s) => s.id == _selectedSiteId);
                        return InkWell(
                          onTap: _showSitePickerModal,
                          borderRadius: BorderRadius.circular(12.r),
                          child: Container(
                            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 13.h),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(12.r),
                              border: Border.all(color: AppColors.divider),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.domain_rounded, size: 18.w, color: AppColors.primary),
                                10.wBox,
                                Expanded(
                                  child: AppText(
                                    selectedSite?.name ?? 'No Site',
                                    size: 14,
                                    weight: selectedSite != null ? FontWeight.w600 : FontWeight.w400,
                                    family: selectedSite != null ? context.fontSemiBold : context.fontRegular,
                                    color: selectedSite != null ? AppColors.textH1 : AppColors.textMuted,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (selectedSite != null)
                                  GestureDetector(
                                    onTap: () {
                                      setState(() => _selectedSiteId = null);
                                    },
                                    child: const Icon(Icons.clear_rounded, size: 18, color: AppColors.textMuted),
                                  )
                                else
                                  const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textMuted),
                              ],
                            ),
                          ),
                        );
                      }),
                      16.hBox,

                      // Supplier / Vendor / Staff (Counterparty)
                      _buildFieldLabel('Supplier / vendor / staff'),
                      6.hBox,
                      Container(
                        padding: EdgeInsets.all(4.r),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: Row(
                          children: [
                            _buildCounterpartyTab('none', 'None'),
                            _buildCounterpartyTab('party', 'Supplier / Party'),
                            _buildCounterpartyTab('staff', 'Staff Member'),
                          ],
                        ),
                      ),
                      if (_counterpartyKind == 'party') ...[
                        8.hBox,
                        _buildPartySelector(),
                      ] else if (_counterpartyKind == 'staff') ...[
                        8.hBox,
                        _buildStaffSelector(),
                      ],
                      16.hBox,

                      // Bill photo
                      _buildFieldLabel('Bill photo'),
                      6.hBox,
                      if (_billImageFile != null)
                        Container(
                          padding: EdgeInsets.all(12.r),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(14.r),
                            border: Border.all(color: AppColors.divider),
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8.r),
                                child: Image.file(
                                  _billImageFile!,
                                  width: 54.w,
                                  height: 54.w,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              12.wBox,
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AppText(
                                      'Bill image attached',
                                      size: 13,
                                      weight: FontWeight.w600,
                                      family: context.fontSemiBold,
                                      color: AppColors.textH1,
                                    ),
                                    2.hBox,
                                    AppText(
                                      _billImageFile!.path.split('/').last,
                                      size: 11,
                                      color: AppColors.textMuted,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                                onPressed: () {
                                  setState(() {
                                    _billImageFile = null;
                                  });
                                },
                              ),
                            ],
                          ),
                        )
                      else
                        InkWell(
                          onTap: _showImageSourcePicker,
                          borderRadius: BorderRadius.circular(12.r),
                          child: Container(
                            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(12.r),
                              border: Border.all(color: AppColors.divider, style: BorderStyle.solid),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_a_photo_outlined, size: 18.w, color: AppColors.primary),
                                8.wBox,
                                AppText(
                                  'Attach Bill / Receipt Photo',
                                  size: 14,
                                  weight: FontWeight.w600,
                                  family: context.fontSemiBold,
                                  color: AppColors.primary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      16.hBox,

                      // Anything else to add? (Notes)
                      _buildFieldLabel('Anything else to add?'),
                      6.hBox,
                      TextFormField(
                        controller: _notesCtrl,
                        maxLines: 3,
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontFamily: context.fontRegular,
                          color: AppColors.textH1,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Additional notes or references...',
                          hintStyle: TextStyle(
                            color: AppColors.textCaption,
                            fontSize: 13.sp,
                            fontFamily: context.fontRegular,
                          ),
                          filled: true,
                          fillColor: AppColors.surface,
                          contentPadding: EdgeInsets.all(12.r),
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
                            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                          ),
                        ),
                      ),
                    ],
                    24.hBox,
                  ],
                ),
              ),

              // Bottom Action Buttons
              Container(
                padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 16.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: const Border(top: BorderSide(color: AppColors.divider)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 48.h,
                        child: OutlinedButton(
                          onPressed: () => Get.back(),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.divider),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                          ),
                          child: AppText(
                            'Cancel',
                            size: 14,
                            weight: FontWeight.w600,
                            family: context.fontSemiBold,
                            color: AppColors.textH2,
                          ),
                        ),
                      ),
                    ),
                    12.wBox,
                    Expanded(
                      flex: 2,
                      child: Obx(() {
                        final loading = ctrl.isCreating.value || ctrl.isUploadingBill.value;
                        return SizedBox(
                          height: 48.h,
                          child: ElevatedButton(
                            onPressed: loading ? null : _submit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.6),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                            ),
                            child: loading
                                ? SizedBox(
                                    width: 20.w,
                                    height: 20.w,
                                    child: const CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.check_circle_outline_rounded, size: 18.w, color: Colors.white),
                                      8.wBox,
                                      AppText(
                                        'Record expense',
                                        size: 14,
                                        weight: FontWeight.w700,
                                        family: context.fontBold,
                                        color: Colors.white,
                                      ),
                                    ],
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
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    return AppText(
      label,
      size: 13,
      weight: FontWeight.w600,
      family: context.fontSemiBold,
      color: AppColors.textH2,
    );
  }

  Widget _buildCounterpartyTab(String kind, String label) {
    final isSelected = _counterpartyKind == kind;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _counterpartyKind = kind;
            if (kind == 'none') {
              _selectedPartyId = null;
              _selectedStaffUserId = null;
            }
          });
        },
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 8.h),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8.r),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: AppText(
              label,
              size: 12,
              weight: isSelected ? FontWeight.w700 : FontWeight.w500,
              family: isSelected ? context.fontBold : context.fontMedium,
              color: isSelected ? AppColors.primary : AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPartySelector() {
    return Obx(() {
      final selectedParty = ctrl.parties.firstWhereOrNull((p) => p.id == _selectedPartyId);
      return InkWell(
        onTap: _showPartyPickerModal,
        borderRadius: BorderRadius.circular(12.r),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: AppColors.divider),
          ),
          child: Row(
            children: [
              Icon(Icons.person_pin_rounded, size: 18.w, color: AppColors.primary),
              10.wBox,
              Expanded(
                child: AppText(
                  selectedParty?.displayName ?? 'Choose supplier / party...',
                  size: 13,
                  weight: selectedParty != null ? FontWeight.w600 : FontWeight.w400,
                  family: selectedParty != null ? context.fontSemiBold : context.fontRegular,
                  color: selectedParty != null ? AppColors.textH1 : AppColors.textCaption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(Icons.search_rounded, size: 18, color: AppColors.textMuted),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildStaffSelector() {
    return Obx(() {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: AppColors.divider),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String?>(
            value: _selectedStaffUserId,
            isExpanded: true,
            icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textMuted),
            hint: AppText('Choose staff member...', size: 13, color: AppColors.textCaption),
            items: [
              DropdownMenuItem<String?>(
                value: null,
                child: AppText('Select Staff', size: 13, color: AppColors.textMuted),
              ),
              ...ctrl.staffUsers.map((staff) {
                return DropdownMenuItem<String?>(
                  value: staff.id,
                  child: AppText(
                    staff.name,
                    size: 13,
                    weight: FontWeight.w600,
                    family: context.fontSemiBold,
                    color: AppColors.textH1,
                  ),
                );
              }),
            ],
            onChanged: (val) {
              setState(() {
                _selectedStaffUserId = val;
              });
            },
          ),
        ),
      );
    });
  }

  Future<void> _pickIncurredDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _incurredOn,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.textH1,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _incurredOn = picked;
      });
    }
  }

  void _showSitePickerModal() {
    final searchCtrl = TextEditingController();
    final filtered = RxList<SiteModel>(ctrl.sites);

    Get.bottomSheet(
      Container(
        height: MediaQuery.of(context).size.height * 0.7,
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                AppText(
                  'Select Site',
                  size: 17,
                  weight: FontWeight.w700,
                  family: context.fontBold,
                  color: AppColors.textH1,
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Get.back(),
                ),
              ],
            ),
            10.hBox,
            TextField(
              controller: searchCtrl,
              onChanged: (q) {
                if (q.trim().isEmpty) {
                  filtered.value = ctrl.sites;
                } else {
                  filtered.value = ctrl.sites
                      .where((s) =>
                          s.name.toLowerCase().contains(q.toLowerCase()) ||
                          (s.eventLocation?.toLowerCase().contains(q.toLowerCase()) ?? false))
                      .toList();
                }
              },
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textMuted),
                hintText: 'Search site by name or location...',
                hintStyle: TextStyle(fontSize: 13.sp, color: AppColors.textCaption),
                filled: true,
                fillColor: AppColors.surface,
                contentPadding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.r),
                  borderSide: const BorderSide(color: AppColors.divider),
                ),
              ),
            ),
            12.hBox,
            Expanded(
              child: Obx(() {
                return ListView.separated(
                  itemCount: filtered.length + 1,
                  separatorBuilder: (_, __) => const Divider(height: 1, color: AppColors.divider),
                  itemBuilder: (ctx, idx) {
                    if (idx == 0) {
                      return ListTile(
                        leading: const Icon(Icons.clear_rounded, color: AppColors.textMuted),
                        title: AppText('No Site (None)', size: 14, color: AppColors.textMuted),
                        onTap: () {
                          setState(() => _selectedSiteId = null);
                          Get.back();
                        },
                      );
                    }
                    final site = filtered[idx - 1];
                    final isSelected = site.id == _selectedSiteId;
                    return ListTile(
                      leading: Icon(
                        Icons.domain_rounded,
                        color: isSelected ? AppColors.primary : AppColors.textMuted,
                      ),
                      title: AppText(
                        site.name,
                        size: 14,
                        weight: FontWeight.w600,
                        family: context.fontSemiBold,
                        color: isSelected ? AppColors.primary : AppColors.textH1,
                      ),
                      subtitle: site.eventLocation != null && site.eventLocation!.isNotEmpty
                          ? AppText(site.eventLocation!, size: 12, color: AppColors.textMuted)
                          : null,
                      trailing: isSelected
                          ? const Icon(Icons.check_rounded, color: AppColors.primary)
                          : null,
                      onTap: () {
                        setState(() => _selectedSiteId = site.id);
                        Get.back();
                      },
                    );
                  },
                );
              }),
            ),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }

  void _showPartyPickerModal() {
    final searchCtrl = TextEditingController();
    final filtered = RxList<CustomerPartyModel>(ctrl.parties);

    Get.bottomSheet(
      Container(
        height: MediaQuery.of(context).size.height * 0.7,
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                AppText(
                  'Select Supplier / Party',
                  size: 17,
                  weight: FontWeight.w700,
                  family: context.fontBold,
                  color: AppColors.textH1,
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Get.back(),
                ),
              ],
            ),
            10.hBox,
            TextField(
              controller: searchCtrl,
              onChanged: (q) {
                if (q.trim().isEmpty) {
                  filtered.value = ctrl.parties;
                } else {
                  filtered.value = ctrl.parties
                      .where((p) =>
                          p.displayName.toLowerCase().contains(q.toLowerCase()) ||
                          p.contactName.toLowerCase().contains(q.toLowerCase()) ||
                          (p.mobile?.contains(q) ?? false))
                      .toList();
                }
              },
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textMuted),
                hintText: 'Search supplier name, mobile...',
                hintStyle: TextStyle(fontSize: 13.sp, color: AppColors.textCaption),
                filled: true,
                fillColor: AppColors.surface,
                contentPadding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.r),
                  borderSide: const BorderSide(color: AppColors.divider),
                ),
              ),
            ),
            12.hBox,
            Expanded(
              child: Obx(() {
                return ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const Divider(height: 1, color: AppColors.divider),
                  itemBuilder: (ctx, idx) {
                    final party = filtered[idx];
                    final isSelected = party.id == _selectedPartyId;
                    return ListTile(
                      leading: Icon(
                        Icons.person_pin_rounded,
                        color: isSelected ? AppColors.primary : AppColors.textMuted,
                      ),
                      title: AppText(
                        party.displayName,
                        size: 14,
                        weight: FontWeight.w600,
                        family: context.fontSemiBold,
                        color: isSelected ? AppColors.primary : AppColors.textH1,
                      ),
                      subtitle: party.subtitleText.isNotEmpty
                          ? AppText(party.subtitleText, size: 12, color: AppColors.textMuted)
                          : null,
                      trailing: isSelected
                          ? const Icon(Icons.check_rounded, color: AppColors.primary)
                          : null,
                      onTap: () {
                        setState(() => _selectedPartyId = party.id);
                        Get.back();
                      },
                    );
                  },
                );
              }),
            ),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }
}
