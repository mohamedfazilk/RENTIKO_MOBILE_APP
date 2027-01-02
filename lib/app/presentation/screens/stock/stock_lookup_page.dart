import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:rentiko/app/data/models/scan_result_model.dart';
import 'package:rentiko/app/data/services/api.dart';
import 'package:rentiko/app/data/services/urls.dart';
import 'package:rentiko/app/presentation/controller/sites_controller.dart';
import 'package:rentiko/core/dialog/app_snackbar.dart';
import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'package:rentiko/core/theme/colors.dart';
import 'package:rentiko/shared/widgets/app_text.dart';

class StockLookupPage extends StatefulWidget {
  const StockLookupPage({super.key});

  @override
  State<StockLookupPage> createState() => _StockLookupPageState();
}

class _StockLookupPageState extends State<StockLookupPage> {
  final Api _api = Api();
  final TextEditingController _manualCtrl = TextEditingController();
  final MobileScannerController _scannerCtrl = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );

  bool _isResolving = false;
  bool _torchOn = false;
  bool _scannerPaused = false;
  String? _lastCode;
  ScanResultModel? _result;
  String? _errorMessage;

  @override
  void dispose() {
    _manualCtrl.dispose();
    _scannerCtrl.dispose();
    super.dispose();
  }

  Future<void> _resolveCode(String rawPayload) async {
    final payload = rawPayload.trim();
    if (payload.isEmpty || _isResolving) return;

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _isResolving = true;
      _errorMessage = null;
      _lastCode = payload;
      _scannerPaused = true;
    });
    await _scannerCtrl.stop();

    try {
      final res = await _api.call(
        endPoint: scanResolveUrl,
        method: Method.post,
        body: {'payload': payload},
        isShowToast: false,
      );

      if (!mounted) return;

      if (res.success && res.data != null) {
        final parsed = ScanResultModel.fromJson(res.data);
        if (parsed.isValid) {
          setState(() {
            _result = parsed;
            _errorMessage = null;
          });
        } else {
          setState(() {
            _result = null;
            _errorMessage = 'No product or unit matched "$payload".';
          });
        }
      } else {
        setState(() {
          _result = null;
          _errorMessage = res.message.isNotEmpty
              ? res.message
              : 'Could not find stock details for "$payload".';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _result = null;
        _errorMessage = 'Failed to check stock. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _isResolving = false);
      }
    }
  }

  Future<void> _resetScanner() async {
    setState(() {
      _result = null;
      _errorMessage = null;
      _lastCode = null;
      _scannerPaused = false;
      _manualCtrl.clear();
    });
    await _scannerCtrl.start();
  }

  String _resolveSiteName(String? siteId) {
    if (siteId == null || siteId.trim().isEmpty) return '';
    if (Get.isRegistered<SitesController>()) {
      final sitesCtrl = Get.find<SitesController>();
      final match = sitesCtrl.sites.firstWhereOrNull((s) => s.id == siteId);
      if (match != null && match.name.isNotEmpty) return match.name;
    }
    return siteId;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: _result != null
                  ? _buildResultView(context, _result!)
                  : _buildScannerView(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(4.w, 10.h, 12.w, 10.h),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: AppColors.textH1,
              size: 20,
            ),
            onPressed: () => Get.back(),
            splashRadius: 20,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  'Stock Check',
                  size: 19,
                  weight: FontWeight.w800,
                  family: context.fontBold,
                  color: AppColors.textH1,
                  letterSpacing: -0.3,
                ),
                AppText(
                  'Scan QR / barcode to inspect stock & status',
                  size: 11,
                  color: AppColors.textMuted,
                  family: context.fontRegular,
                ),
              ],
            ),
          ),
          if (!_scannerPaused)
            IconButton(
              icon: Icon(
                _torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                color: _torchOn ? const Color(0xFFF59E0B) : AppColors.textMuted,
              ),
              onPressed: () async {
                await _scannerCtrl.toggleTorch();
                setState(() => _torchOn = !_torchOn);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildScannerView(BuildContext context) {
    return ListView(
      padding: EdgeInsets.all(16.r),
      children: [
        // Manual Code Entry
        Container(
          padding: EdgeInsets.all(12.r),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(color: AppColors.divider.withValues(alpha: 0.7)),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _manualCtrl,
                  textInputAction: TextInputAction.search,
                  onSubmitted: _resolveCode,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontFamily: context.fontRegular,
                    color: AppColors.textH1,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Enter product or unit code...',
                    hintStyle: TextStyle(
                      fontSize: 13.sp,
                      color: AppColors.textCaption,
                      fontFamily: context.fontRegular,
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: AppColors.textCaption,
                      size: 20.w,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 10.h),
                  ),
                ),
              ),
              8.wBox,
              ElevatedButton(
                onPressed: _isResolving
                    ? null
                    : () {
                        final text = _manualCtrl.text.trim();
                        if (text.isEmpty) {
                          showToast('Enter a code to search', isError: true);
                          return;
                        }
                        _resolveCode(text);
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  elevation: 0,
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 10.h,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                ),
                child: AppText(
                  'Check',
                  size: 13,
                  weight: FontWeight.w700,
                  family: context.fontBold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        16.hBox,

        // Camera Viewfinder
        ClipRRect(
          borderRadius: BorderRadius.circular(20.r),
          child: Container(
            height: 360.h,
            color: Colors.black,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (!_scannerPaused)
                  MobileScanner(
                    controller: _scannerCtrl,
                    onDetect: (capture) {
                      final barcodes = capture.barcodes;
                      if (barcodes.isEmpty) return;
                      final value = barcodes.first.rawValue;
                      if (value != null && value.isNotEmpty) {
                        _resolveCode(value);
                      }
                    },
                  )
                else
                  Container(
                    color: const Color(0xFF111827),
                    child: Center(
                      child: _isResolving
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const CircularProgressIndicator(
                                  color: Colors.white,
                                ),
                                12.hBox,
                                AppText(
                                  'Checking stock...',
                                  size: 13,
                                  color: Colors.white,
                                  family: context.fontMedium,
                                ),
                              ],
                            )
                          : Icon(
                              Icons.qr_code_scanner_rounded,
                              size: 56.w,
                              color: Colors.white38,
                            ),
                    ),
                  ),
                if (!_scannerPaused)
                  Center(
                    child: Container(
                      width: 220.w,
                      height: 220.w,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18.r),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.9),
                          width: 2.5,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        16.hBox,

        if (_errorMessage != null)
          Container(
            padding: EdgeInsets.all(14.r),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: Color(0xFFDC2626),
                ),
                10.wBox,
                Expanded(
                  child: AppText(
                    _errorMessage!,
                    size: 13,
                    color: const Color(0xFF991B1B),
                    family: context.fontMedium,
                  ),
                ),
                TextButton(
                  onPressed: _resetScanner,
                  child: AppText(
                    'Retry',
                    size: 12,
                    weight: FontWeight.w700,
                    color: AppColors.primary,
                    family: context.fontBold,
                  ),
                ),
              ],
            ),
          )
        else
          Center(
            child: AppText(
              'Point the camera at any product, unit, or box QR code.',
              size: 12,
              color: AppColors.textMuted,
              align: TextAlign.center,
              family: context.fontRegular,
            ),
          ),
      ],
    );
  }

  Widget _buildResultView(BuildContext context, ScanResultModel result) {
    final product = result.product;
    final unit = result.unit;
    final isBox = result.isBox;
    final isAvailable = (product?.availableStockQuantity ?? 0) > 0;
    final isActive = product?.isActive ?? true;
    final siteName = _resolveSiteName(unit?.currentSiteId);

    final badgeLabel = isBox
        ? 'Box'
        : (result.isUnit ? 'Unit' : 'Product');
    final statusColor = !isActive
        ? const Color(0xFF64748B)
        : (isAvailable ? const Color(0xFF059669) : const Color(0xFFDC2626));
    final statusBg = !isActive
        ? const Color(0xFFF1F5F9)
        : (isAvailable ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2));
    final statusText = !isActive
        ? 'Inactive'
        : (isAvailable ? 'Available' : 'Out of Stock');

    return ListView(
      padding: EdgeInsets.all(16.r),
      children: [
        // Main Product Card
        Container(
          padding: EdgeInsets.all(16.r),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: AppColors.divider.withValues(alpha: 0.7)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12.r),
                    child: Container(
                      width: 64.w,
                      height: 64.w,
                      color: AppColors.surface,
                      child: (product?.imageUrl != null &&
                              product!.imageUrl!.isNotEmpty)
                          ? CachedNetworkImage(
                              imageUrl: product.imageUrl!,
                              fit: BoxFit.cover,
                              errorWidget: (_, __, ___) => Center(
                                child: Text(
                                  product.emoji,
                                  style: TextStyle(fontSize: 28.sp),
                                ),
                              ),
                            )
                          : Center(
                              child: Text(
                                product?.emoji ?? '📦',
                                style: TextStyle(fontSize: 28.sp),
                              ),
                            ),
                    ),
                  ),
                  14.wBox,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 8.w,
                                vertical: 3.h,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6.r),
                              ),
                              child: AppText(
                                badgeLabel,
                                size: 10,
                                weight: FontWeight.w700,
                                family: context.fontBold,
                                color: AppColors.primary,
                              ),
                            ),
                            6.wBox,
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 8.w,
                                vertical: 3.h,
                              ),
                              decoration: BoxDecoration(
                                color: statusBg,
                                borderRadius: BorderRadius.circular(6.r),
                              ),
                              child: AppText(
                                statusText,
                                size: 10,
                                weight: FontWeight.w700,
                                family: context.fontBold,
                                color: statusColor,
                              ),
                            ),
                          ],
                        ),
                        6.hBox,
                        AppText(
                          product?.name ?? unit?.unitCode ?? 'Item',
                          size: 17,
                          weight: FontWeight.w800,
                          family: context.fontBold,
                          color: AppColors.textH1,
                        ),
                        if (product?.productCode.isNotEmpty ?? false) ...[
                          2.hBox,
                          AppText(
                            'Code: ${product!.productCode}',
                            size: 12,
                            color: AppColors.textMuted,
                            family: context.fontMedium,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              if (product != null) ...[
                16.hBox,
                Row(
                  children: [
                    Expanded(
                      child: _statBox(
                        context,
                        label: 'Total Stock',
                        value: '${product.stockQuantity}',
                        color: AppColors.textH1,
                        bgColor: AppColors.surface,
                      ),
                    ),
                    10.wBox,
                    Expanded(
                      child: _statBox(
                        context,
                        label: 'Available',
                        value: '${product.availableStockQuantity}',
                        color: statusColor,
                        bgColor: statusBg,
                      ),
                    ),
                  ],
                ),
                12.hBox,
                if (product.category?.name.isNotEmpty ?? false)
                  _detailRow(context, 'Category', product.category!.name),
                _detailRow(
                  context,
                  'Tracking Mode',
                  product.trackingMode.toUpperCase(),
                ),
              ],
              if (_lastCode != null && _lastCode!.isNotEmpty)
                _detailRow(context, 'Scanned Payload', _lastCode!),
            ],
          ),
        ),

        // Unit Details Card
        if (unit != null) ...[
          12.hBox,
          Container(
            padding: EdgeInsets.all(16.r),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: AppColors.divider.withValues(alpha: 0.7),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  'Unit Details',
                  size: 14,
                  weight: FontWeight.w700,
                  family: context.fontBold,
                  color: AppColors.textH1,
                ),
                10.hBox,
                if (unit.unitCode.isNotEmpty)
                  _detailRow(context, 'Unit Code', unit.unitCode),
                if (unit.unitStatus.isNotEmpty)
                  _detailRow(context, 'Condition', unit.unitStatus),
                if (unit.custodyStatus.isNotEmpty)
                  _detailRow(context, 'Custody', unit.custodyStatus),
                if (siteName.isNotEmpty)
                  _detailRow(context, 'Current Site', siteName),
                if (unit.containedInBox != null &&
                    unit.containedInBox!.isNotEmpty)
                  _detailRow(context, 'Inside Box', unit.containedInBox!),
                if (unit.notes != null && unit.notes!.trim().isNotEmpty)
                  _detailRow(context, 'Notes', unit.notes!.trim()),
              ],
            ),
          ),
        ],

        // Box Contents Card
        if (result.contents.isNotEmpty) ...[
          12.hBox,
          Container(
            padding: EdgeInsets.all(16.r),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: AppColors.divider.withValues(alpha: 0.7),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  'Box Contents (${result.contents.length})',
                  size: 14,
                  weight: FontWeight.w700,
                  family: context.fontBold,
                  color: AppColors.textH1,
                ),
                10.hBox,
                ...result.contents.map(
                  (c) => Padding(
                    padding: EdgeInsets.symmetric(vertical: 5.h),
                    child: Row(
                      children: [
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 16.w,
                          color: AppColors.primary,
                        ),
                        8.wBox,
                        Expanded(
                          child: AppText(
                            c.name.isNotEmpty ? c.name : (c.unitCode ?? 'Item'),
                            size: 13,
                            weight: FontWeight.w600,
                            family: context.fontMedium,
                            color: AppColors.textH1,
                          ),
                        ),
                        if (c.unitCode != null && c.unitCode!.isNotEmpty)
                          AppText(
                            c.unitCode!,
                            size: 11,
                            color: AppColors.textMuted,
                            family: context.fontRegular,
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        20.hBox,
        SizedBox(
          width: double.infinity,
          height: 50.h,
          child: ElevatedButton.icon(
            onPressed: _resetScanner,
            icon: const Icon(Icons.qr_code_scanner_rounded, color: Colors.white),
            label: AppText(
              'Scan Another Item',
              size: 14,
              weight: FontWeight.w700,
              family: context.fontBold,
              color: Colors.white,
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14.r),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _statBox(
    BuildContext context, {
    required String label,
    required String value,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            label,
            size: 11,
            color: AppColors.textMuted,
            family: context.fontMedium,
          ),
          4.hBox,
          AppText(
            value,
            size: 22,
            weight: FontWeight.w800,
            family: context.fontBold,
            color: color,
          ),
        ],
      ),
    );
  }

  Widget _detailRow(BuildContext context, String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 5.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115.w,
            child: AppText(
              label,
              size: 12,
              color: AppColors.textCaption,
              family: context.fontRegular,
            ),
          ),
          Expanded(
            child: AppText(
              value,
              size: 13,
              weight: FontWeight.w600,
              family: context.fontSemiBold,
              color: AppColors.textH1,
            ),
          ),
        ],
      ),
    );
  }
}
