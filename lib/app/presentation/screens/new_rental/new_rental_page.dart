import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../../core/extensions/localization_extension.dart';
import '../../../../core/extensions/margin_ext.dart';
import '../../../../core/theme/colors.dart';
import '../../../../shared/widgets/app_primary_btn.dart';
import '../../../../shared/widgets/app_text.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../controller/new_rental_controller.dart';
import 'widgets/scanned_product_card.dart';
import 'widgets/section_card.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:shimmer/shimmer.dart';

class NewRentalPage extends StatelessWidget {
  const NewRentalPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.put(NewRentalController());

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
        title: AppText(
          'New Rental',
          size: 18,
          color: AppColors.textH1,
          weight: FontWeight.w700,
          family: context.fontBold,
        ),
        actions: [
          Container(
            margin: EdgeInsets.only(right: 20.w),
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.3),
              ),
            ),
            child: AppText(
              'Step 1 of 3',
              size: 12,
              color: AppColors.primary,
              weight: FontWeight.w700,
              family: context.fontSemiBold,
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.divider),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
                child: Form(
                  key: ctrl.formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Scanned Products Header
                      Row(
                        children: [
                          AppText(
                            'SCANNED PRODUCTS',
                            size: 11,
                            color: AppColors.textCaption,
                            weight: FontWeight.w700,
                            family: context.fontBold,
                            letterSpacing: 1.2,
                          ),
                          8.wBox,
                          Obx(
                            () => Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 8.w,
                                vertical: 2.h,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(10.r),
                              ),
                              child: AppText(
                                '${ctrl.scannedItems.length}',
                                size: 10,
                                color: Colors.white,
                                weight: FontWeight.w700,
                                family: context.fontBold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      16.hBox,

                      // Scanned Products List
                      Obx(() {
                        if (ctrl.isScanning.value &&
                            ctrl.scannedItems.isEmpty) {
                          return _buildScanningShimmer();
                        }
                        if (ctrl.scannedItems.isEmpty) {
                          return _buildEmptyScanState(context, ctrl);
                        }
                        return Column(
                          children: [
                            ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: ctrl.scannedItems.length,
                              itemBuilder: (ctx, index) {
                                final item = ctrl.scannedItems[index];
                                return ScannedProductCard(
                                  item: item,
                                  index: index,
                                  ctrl: ctrl,
                                );
                              },
                            ),
                            if (ctrl.isScanning.value)
                              Padding(
                                padding: EdgeInsets.only(top: 12.h),
                                child: _buildScanningShimmer(),
                              ),
                          ],
                        );
                      }),

                      // Scan More Button
                      Obx(
                        () =>
                            ctrl.scannedItems.isNotEmpty &&
                                !ctrl.isScanning.value
                            ? _buildScanMoreBtn(context, ctrl)
                            : const SizedBox(),
                      ),
                      24.hBox,

                      // Customer Details Section
                      SectionCard(
                        title: 'CUSTOMER DETAILS',
                        icon: Icons.person_outline_rounded,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel(context, 'Customer Name *'),
                            AppTextField(
                              controller: ctrl.customerNameController,
                              hint: 'Enter full name',
                              prefixIcon: Icon(
                                Icons.person_outline_rounded,
                                color: AppColors.textCaption,
                                size: 20.w,
                              ),
                              validator: (val) => val == null || val.isEmpty
                                  ? 'Required'
                                  : null,
                            ),
                            12.hBox,
                            _buildLabel(context, 'Company / Organization'),
                            AppTextField(
                              controller: ctrl.companyController,
                              hint: 'Enter company name',
                              prefixIcon: Icon(
                                Icons.business_center_outlined,
                                color: AppColors.textCaption,
                                size: 20.w,
                              ),
                            ),
                            12.hBox,
                            _buildLabel(context, 'Mobile Number *'),
                            AppTextField(
                              controller: ctrl.mobileController,
                              hint: '+91 98765 43210',
                              keyboardType: TextInputType.phone,
                              prefixIcon: Icon(
                                Icons.phone_iphone_rounded,
                                color: AppColors.textCaption,
                                size: 20.w,
                              ),
                              validator: (val) => val == null || val.isEmpty
                                  ? 'Required'
                                  : null,
                            ),
                          ],
                        ),
                      ),

                      // Event Details Section
                      SectionCard(
                        title: 'EVENT DETAILS',
                        icon: Icons.event_note_outlined,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel(context, 'Event Name *'),
                            AppTextField(
                              controller: ctrl.eventNameController,
                              hint: 'e.g. Corporate Summit 2025',
                              validator: (val) => val == null || val.isEmpty
                                  ? 'Required'
                                  : null,
                            ),
                            12.hBox,
                            _buildLabel(context, 'Venue / Place'),
                            AppTextField(
                              controller: ctrl.venueController,
                              hint: 'e.g. Hall A, Le Meridien',
                            ),
                            12.hBox,
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _buildLabel(context, 'Start Date *'),
                                      Obx(
                                        () => _buildDatePicker(
                                          context,
                                          ctrl.startDate.value,
                                          (date) => ctrl.startDate.value = date,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                12.wBox,
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _buildLabel(context, 'End Date *'),
                                      Obx(
                                        () => _buildDatePicker(
                                          context,
                                          ctrl.endDate.value,
                                          (date) => ctrl.endDate.value = date,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Bottom Continue Button
            Container(
              padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 24.h),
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppPrimaryBtn(
                    text: 'Continue',
                    onPressed: ctrl.validateAndContinue,
                    backgroundColor: AppColors.primary,
                    txtClr: Colors.white,
                    minHeight: 52,
                    borderRadius: 12,
                    fontSize: 16,
                  ),
                  8.hBox,
                  AppText(
                    'Review rental details on the next step',
                    size: 11,
                    color: AppColors.textCaption,
                    family: context.fontRegular,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyScanState(BuildContext context, NewRentalController ctrl) {
    return GestureDetector(
      onTap: () => _openScanner(context, ctrl),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 24.h),
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: AppColors.divider,
            style: BorderStyle.solid,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.qr_code_scanner_rounded,
              size: 32.w,
              color: AppColors.textCaption,
            ),
            12.hBox,
            AppText(
              'Tap to scan products',
              size: 14,
              color: AppColors.textMuted,
              family: context.fontSemiBold,
            ),
            12.hBox,
            GestureDetector(
              onTap: () {
                // Prevent tapping the container which triggers scan
              },
              child: TextButton(
                onPressed: () => _showManualIdDialog(context, ctrl),
                child: AppText(
                  'Or enter ID manually',
                  size: 12,
                  color: AppColors.primary,
                  weight: FontWeight.w600,
                  family: context.fontSemiBold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScanningShimmer() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade200,
      highlightColor: Colors.grey.shade50,
      child: Container(
        height: 120.h,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: Colors.grey.shade300),
        ),
      ),
    );
  }

  Widget _buildScanMoreBtn(BuildContext context, NewRentalController ctrl) {
    return Column(
      children: [
        GestureDetector(
          onTap: () => _openScanner(context, ctrl),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(vertical: 14.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.5),
                style: BorderStyle.solid,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.qr_code_scanner_rounded,
                  size: 18.w,
                  color: AppColors.primary,
                ),
                8.wBox,
                AppText(
                  'Scan More Products',
                  size: 14,
                  color: AppColors.primary,
                  weight: FontWeight.w700,
                  family: context.fontBold,
                ),
              ],
            ),
          ),
        ),
        8.hBox,
        TextButton(
          onPressed: () => _showManualIdDialog(context, ctrl),
          child: AppText(
            'Or enter ID manually',
            size: 13,
            color: AppColors.primary,
            weight: FontWeight.w600,
            family: context.fontSemiBold,
          ),
        ),
      ],
    );
  }

  Widget _buildLabel(BuildContext context, String text) {
    return Padding(
      padding: EdgeInsets.only(bottom: 6.h),
      child: AppText(
        text,
        size: 12,
        color: AppColors.textH1,
        weight: FontWeight.w700,
        family: context.fontBold,
      ),
    );
  }

  Widget _buildDatePicker(
    BuildContext context,
    DateTime? date,
    Function(DateTime) onSelect,
  ) {
    return GestureDetector(
      onTap: () async {
        final selected = await showDatePicker(
          context: context,
          initialDate: date ?? DateTime.now(),
          firstDate: DateTime.now(),
          lastDate: DateTime(2030),
        );
        if (selected != null) onSelect(selected);
      },
      child: Container(
        height: 52.h,
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(9.r),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 18.w,
              color: AppColors.textCaption,
            ),
            12.wBox,
            AppText(
              date != null ? DateFormat('dd MMM yyyy').format(date) : 'Select',
              size: 14,
              color: date != null ? AppColors.textH1 : const Color(0xFF9CA3AF),
              family: date != null ? context.fontSemiBold : context.fontRegular,
            ),
          ],
        ),
      ),
    );
  }

  void _openScanner(BuildContext context, NewRentalController ctrl) {
    bool hasScanned = false;
    Get.to(
      () => Scaffold(
        appBar: AppBar(title: const Text('Scan Product')),
        body: MobileScanner(
          onDetect: (capture) {
            if (hasScanned) return;
            final List<Barcode> barcodes = capture.barcodes;
            for (final barcode in barcodes) {
              if (barcode.rawValue != null) {
                hasScanned = true;
                Get.back(); // close scanner
                ctrl.handleScan(barcode.rawValue!);
                break;
              }
            }
          },
        ),
      ),
    );
  }

  void _showManualIdDialog(BuildContext context, NewRentalController ctrl) {
    final textController = TextEditingController();
    Get.bottomSheet(
      Container(
        padding: EdgeInsets.only(
          left: 24.w,
          right: 24.w,
          top: 24.h,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24.h,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AppText(
                    'Enter Product ID',
                    size: 18,
                    weight: FontWeight.w700,
                    family: context.fontBold,
                  ),
                  IconButton(
                    onPressed: () => Get.back(),
                    icon: Icon(Icons.close_rounded, color: AppColors.textMuted),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              16.hBox,
              AppText(
                'Type or paste the product code below to add it to your rental list.',
                size: 14,
                color: AppColors.textCaption,
              ),
              20.hBox,
              AppTextField(
                controller: textController,
                hint: 'e.g. 1400-VTEC',
                autofocus: true,
                prefixIcon: Icon(
                  Icons.keyboard_outlined,
                  color: AppColors.textCaption,
                  size: 20.w,
                ),
              ),
              24.hBox,
              AppPrimaryBtn(
                text: 'Add Product',
                backgroundColor: AppColors.primary,
                onPressed: () {
                  if (textController.text.isNotEmpty) {
                    Get.back();
                    ctrl.handleScan(textController.text.trim());
                  }
                },
              ),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }
}
