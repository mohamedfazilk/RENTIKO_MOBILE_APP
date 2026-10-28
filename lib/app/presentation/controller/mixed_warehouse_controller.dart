import 'dart:convert';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';

import '../../../core/dialog/app_snackbar.dart';
import '../../../shared/utils/fan.dart';
import '../../data/models/mixed_warehouse_model.dart';
import '../../data/models/rental_workspace_model.dart';
import '../../data/models/scan_result_model.dart';
import '../../data/services/api.dart';
import '../../data/services/urls.dart';
import 'rentals_controller.dart';
import 'sites_controller.dart';
import 'verification_controller.dart' show BoxContentVerdict, VerdictResult;

enum ReceiveLineStatus { pending, received, rejected }

const _offlineMessage =
    'The server cannot be reached. Check the internet connection and try again.';

class ReceiveLine {
  final int seq;
  final String kind; // 'unit' | 'box' | 'product'
  final String? productId;
  final String? unitId;
  final String? boxUnitId;
  final String? boxContentId;
  final String name;
  final String code;
  final String? unitCode;
  final String sourceCustody;

  /// Set for gear the Site reported missing; receiving it closes the issue.
  final String? issueId;

  final Rx<WarehouseSiteHeader?> site;
  final Rx<WarehouseCustomerHeader?> customer;
  final RxList<WarehouseSiteChoice> siteChoices;
  final RxInt quantity;
  final RxInt maxQuantity; // 0 when the Site's count is unknown
  final Rx<VerdictResult> verdict; // ok | damaged only
  final RxInt damagedQty;
  final RxString damageDescription;
  final RxList<String> photoLocalPaths;
  final RxList<BoxContentVerdict> contentVerdicts;
  final RxBool showContents;
  final Rx<ReceiveLineStatus> status;
  final RxString errorMessage;
  final RxInt receivedQty;

  ReceiveLine({
    required this.seq,
    required this.kind,
    this.productId,
    this.unitId,
    this.boxUnitId,
    this.boxContentId,
    required this.name,
    required this.code,
    this.unitCode,
    this.sourceCustody = 'in_transit',
    this.issueId,
    WarehouseSiteHeader? site,
    WarehouseCustomerHeader? customer,
    int quantity = 1,
    int maxQuantity = 0,
    List<RentalBoxContent> contents = const [],
  }) : site = Rx<WarehouseSiteHeader?>(site),
       customer = Rx<WarehouseCustomerHeader?>(customer),
       siteChoices = <WarehouseSiteChoice>[].obs,
       quantity = quantity.obs,
       maxQuantity = maxQuantity.obs,
       verdict = VerdictResult.ok.obs,
       damagedQty = 0.obs,
       damageDescription = ''.obs,
       photoLocalPaths = <String>[].obs,
       contentVerdicts = contents
           .map((c) => BoxContentVerdict(content: c))
           .toList()
           .obs,
       showContents = false.obs,
       status = ReceiveLineStatus.pending.obs,
       errorMessage = ''.obs,
       receivedQty = 0.obs;

  factory ReceiveLine.fromRow(int seq, WarehouseCandidateRow row) {
    return ReceiveLine(
      seq: seq,
      kind: row.subjectKind,
      productId: row.productId,
      unitId: row.unitId,
      boxUnitId: row.boxUnitId,
      name: row.productName,
      code: row.productCode,
      unitCode: row.unitCode,
      sourceCustody: row.sourceCustody,
      site: row.site,
      customer: row.customer,
      quantity: row.subjectKind == 'product' ? row.quantity : 1,
      maxQuantity: row.subjectKind == 'product' ? row.quantity : 1,
      contents: row.contents,
    );
  }

  factory ReceiveLine.fromIssue(int seq, MissingIssue issue) {
    return ReceiveLine(
      seq: seq,
      kind: issue.subjectKind,
      productId: issue.productId,
      unitId: issue.unitId,
      boxUnitId: issue.boxUnitId,
      boxContentId: issue.boxContentId,
      name: issue.productName,
      code: issue.productCode,
      unitCode: issue.unitCode,
      sourceCustody: 'missing',
      issueId: issue.issueId,
      site: issue.site,
      customer: issue.customer,
      quantity: issue.quantity,
      maxQuantity: issue.quantity,
    );
  }

  bool get isFound => issueId != null;
  bool get isBox => kind == 'box';
  bool get isUnit => kind == 'unit';
  bool get isProduct => kind == 'product';
  bool get isOpen => status.value != ReceiveLineStatus.received;

  String get subjectKey => switch (kind) {
    'unit' => 'unit:$unitId',
    'box' => 'box:$boxUnitId',
    'box_content' => 'box_content:$boxUnitId:$boxContentId',
    _ => 'product:$productId',
  };

  /// Products and Box contents are sent with a count.
  bool get countable => isProduct || kind == 'box_content';

  /// Shows the quantity editor: Products, and Box contents with more than one.
  bool get hasCount =>
      isProduct || (kind == 'box_content' && maxQuantity.value > 1);

  int get overrideCount => contentVerdicts.where((c) => c.isOverridden).length;

  String okClientLineId() => 'mx$seq-ok';
  String damagedClientLineId() => 'mx$seq-dmg';
}

sealed class ScanOutcome {
  const ScanOutcome();
}

class ScanAdded extends ScanOutcome {
  final ReceiveLine line;
  final bool alreadyScanned;
  final BoxContentVerdict? focusContent;
  const ScanAdded(this.line, {this.alreadyScanned = false, this.focusContent});
}

/// Counted stock that more than one Site can explain: Sites that have it out,
/// and Sites that reported some of it missing.
class ScanNeedsSite extends ScanOutcome {
  final String productName;
  final String? productCode;
  final List<WarehouseCandidateRow> rows;
  final List<MissingIssue> issues;
  const ScanNeedsSite(
    this.productName,
    this.rows, {
    this.productCode,
    this.issues = const [],
  });
}

class ScanFailed extends ScanOutcome {
  final String message;
  const ScanFailed(this.message);
}

class MixedWarehouseController extends GetxController {
  final Api _api = Api();

  final RxList<ReceiveLine> lines = <ReceiveLine>[].obs;
  final RxString highlightedSeq = ''.obs;
  final RxBool isScanning = false.obs;
  final RxBool isSubmitting = false.obs;
  int _seq = 0;

  // Reused while the exact same body is retried after a network failure, so
  // the backend replays instead of saving the batch twice.
  String? _idempotencyKey;
  String? _idempotencyBody;

  final pickSearchCtrl = TextEditingController();
  final RxList<WarehouseCandidateRow> pickRows = <WarehouseCandidateRow>[].obs;
  final RxBool isPickLoading = false.obs;
  final RxBool isPickLoadingMore = false.obs;
  final RxInt pickTotal = 0.obs;
  String? _pickNextCursor;
  int _pickRequest = 0;

  @override
  void onClose() {
    pickSearchCtrl.dispose();
    super.onClose();
  }

  List<ReceiveLine> get openLines =>
      lines.where((l) => l.isOpen).toList()..sort((a, b) {
        final aRejected = a.status.value == ReceiveLineStatus.rejected ? 0 : 1;
        final bRejected = b.status.value == ReceiveLineStatus.rejected ? 0 : 1;
        if (aRejected != bRejected) return aRejected.compareTo(bRejected);
        return b.seq.compareTo(a.seq);
      });

  List<ReceiveLine> get receivedLines =>
      lines.where((l) => l.status.value == ReceiveLineStatus.received).toList();

  int get openCount => lines.where((l) => l.isOpen).length;
  int get rejectedCount =>
      lines.where((l) => l.status.value == ReceiveLineStatus.rejected).length;
  int get receivedCount => receivedLines.length;
  int get damagedCount => lines
      .where((l) => l.isOpen && l.verdict.value == VerdictResult.damaged)
      .length;
  int get needsSiteCount =>
      lines.where((l) => l.isOpen && l.site.value == null).length;

  bool get hasUnsavedProgress => openCount > 0;

  /// Open lines grouped by Site name, for the summary strip.
  Map<String, int> get openCountBySite {
    final counts = <String, int>{};
    for (final line in lines.where((l) => l.isOpen)) {
      final name = line.site.value?.siteName ?? 'Choose Site';
      counts[name] = (counts[name] ?? 0) + 1;
    }
    return counts;
  }

  Future<ScanOutcome?> handleScan(String rawPayload) async {
    final clean = rawPayload.trim();
    if (clean.isEmpty || isScanning.value) return null;

    final local = _findOpenLineByCode(clean);
    if (local != null) {
      _highlight(local);
      return ScanAdded(local, alreadyScanned: true);
    }

    isScanning.value = true;
    try {
      final response = await _api.call(
        endPoint: scanResolveUrl,
        method: Method.post,
        body: {'payload': clean},
        isShowToast: false,
      );
      if (response.isNetworkError) {
        return const ScanFailed(_offlineMessage);
      }
      if (!response.success || response.data is! Map) {
        return ScanFailed('Unknown code: $clean');
      }
      final scan = ScanResultModel.fromJson(
        Map<String, dynamic>.from(response.data),
      );
      if (!scan.isValid) return ScanFailed('Unknown code: $clean');
      return await _routeScan(scan);
    } catch (e) {
      log('Mixed warehouse scan error: $e');
      return ScanFailed('Could not read this code. Try again.');
    } finally {
      isScanning.value = false;
    }
  }

  Future<ScanOutcome> _routeScan(ScanResultModel scan) async {
    final unit = scan.unit;
    final product = scan.product;

    if ((scan.kind == 'box' || scan.isBox) && unit != null) {
      final existing = _openLine((l) => l.isBox && l.boxUnitId == unit.id);
      if (existing != null) return _already(existing);
      final rows = await _lookup(unit.unitCode);
      final row = rows.firstWhereOrNull(
        (r) => r.subjectKind == 'box' && r.boxUnitId == unit.id,
      );
      if (row == null) {
        return await _foundGear(
          (i) => i.subjectKind == 'box' && i.boxUnitId == unit.id,
          unit.unitCode,
          ScanFailed(_notOutMessage(unit.unitCode, unit)),
        );
      }
      return _added(_addRow(row));
    }

    if (unit != null) {
      final existing = _openLine((l) => l.isUnit && l.unitId == unit.id);
      if (existing != null) return _already(existing);
      final boxLine = _openBoxHoldingUnit(unit.unitCode);
      if (boxLine != null) {
        return _added(boxLine.$1, focusContent: boxLine.$2, already: true);
      }

      final rows = await _lookup(unit.unitCode);
      final row = rows.firstWhereOrNull(
        (r) => r.subjectKind == 'unit' && r.unitId == unit.id,
      );
      if (row != null) return _added(_addRow(row));

      // The Unit travels inside a Box: open the Box and point at the item.
      final code = unit.unitCode.toLowerCase();
      final boxRow = rows.firstWhereOrNull(
        (r) =>
            r.subjectKind == 'box' &&
            r.contents.any((c) => (c.unitCode ?? '').toLowerCase() == code),
      );
      if (boxRow != null) {
        final line = _addRow(boxRow);
        final focus = line.contentVerdicts.firstWhereOrNull(
          (c) => (c.content.unitCode ?? '').toLowerCase() == code,
        );
        return _added(line, focusContent: focus);
      }
      return await _foundGear(
        (i) =>
            (i.subjectKind == 'unit' && i.unitId == unit.id) ||
            (i.subjectKind == 'box_content' &&
                (i.unitCode ?? '').toLowerCase() == code),
        unit.unitCode,
        ScanFailed(_notOutMessage(unit.unitCode, unit)),
      );
    }

    if (product != null) {
      final rows = await _lookup(
        product.productCode.isNotEmpty ? product.productCode : product.name,
      );
      final matches = rows
          .where((r) => r.subjectKind == 'product' && r.productId == product.id)
          .toList();
      // Found stock from a Site that reported it missing must not be counted
      // against another Site, so missing issues are offered as choices too.
      final issues = await _missingIssues(
        product.productCode.isNotEmpty ? product.productCode : product.name,
        (i) => i.subjectKind == 'product' && i.productId == product.id,
      );
      if (issues == null) return const ScanFailed(_offlineMessage);
      if (matches.isEmpty && issues.isEmpty) {
        return ScanFailed('${product.name} is not out on any Site right now.');
      }
      if (matches.length == 1 && issues.isEmpty) {
        return _added(addOrMergeRow(matches.first));
      }
      if (matches.isEmpty && issues.length == 1) {
        return _added(addIssue(issues.first));
      }
      return ScanNeedsSite(
        product.name,
        matches,
        productCode: product.productCode.isNotEmpty
            ? product.productCode
            : null,
        issues: issues,
      );
    }

    return const ScanFailed('This code does not point to rental gear.');
  }

  /// Gear the Site reported missing is not in the receivable list. When an
  /// open missing issue matches the scan, add the gear with that issue so the
  /// backend closes it on the right Site.
  Future<ScanOutcome> _foundGear(
    bool Function(MissingIssue) test,
    String query,
    ScanFailed fallback,
  ) async {
    final issues = await _missingIssues(query, test);
    if (issues == null) return const ScanFailed(_offlineMessage);
    if (issues.isEmpty) return fallback;
    return _added(addIssue(issues.first));
  }

  /// Open missing issues that match [test], or null when offline.
  Future<List<MissingIssue>?> _missingIssues(
    String query,
    bool Function(MissingIssue) test,
  ) async {
    final response = await _api.call(
      endPoint: rentalIssuesUrl,
      method: Method.get,
      queryParams: {'kind': 'missing', 'q': query, 'limit': '50'},
      isShowToast: false,
    );
    if (response.isNetworkError) return null;
    final data = response.data;
    if (!response.success || data is! Map || data['items'] is! List) {
      return const [];
    }
    return (data['items'] as List)
        .whereType<Map>()
        .map((i) => MissingIssue.fromJson(Map<String, dynamic>.from(i)))
        .where(test)
        .toList();
  }

  /// Adds found gear for its issue, or returns the open line that has it.
  ReceiveLine addIssue(MissingIssue issue) {
    final existing = _openLine((l) => l.issueId == issue.issueId);
    if (existing != null) return existing;
    final line = ReceiveLine.fromIssue(++_seq, issue);
    lines.add(line);
    _invalidateKey();
    return line;
  }

  ScanOutcome _added(
    ReceiveLine line, {
    BoxContentVerdict? focusContent,
    bool already = false,
  }) {
    _highlight(line);
    if (focusContent != null) line.showContents.value = true;
    return ScanAdded(line, alreadyScanned: already, focusContent: focusContent);
  }

  ScanOutcome _already(ReceiveLine line) => _added(line, already: true);

  String _notOutMessage(String code, dynamic unit) {
    final custody = unit?.custodyStatus?.toString() ?? '';
    if (custody == 'in_warehouse') {
      return '$code is already in the warehouse.';
    }
    return '$code is not out on any Site right now.';
  }

  void _highlight(ReceiveLine line) {
    highlightedSeq.value = '${line.seq}';
    vibrateFnSound();
  }

  ReceiveLine? _openLine(bool Function(ReceiveLine) test) =>
      lines.firstWhereOrNull((l) => l.isOpen && test(l));

  (ReceiveLine, BoxContentVerdict)? _openBoxHoldingUnit(String unitCode) {
    final code = unitCode.toLowerCase();
    for (final line in lines.where((l) => l.isOpen && l.isBox)) {
      final content = line.contentVerdicts.firstWhereOrNull(
        (c) => (c.content.unitCode ?? '').toLowerCase() == code,
      );
      if (content != null) return (line, content);
    }
    return null;
  }

  ReceiveLine? _findOpenLineByCode(String raw) {
    var code = raw.trim();
    final upper = code.toUpperCase();
    if (upper.startsWith('RTK:U:')) code = code.substring(6);
    if (upper.startsWith('RTK:UID:')) code = code.substring(8);
    final lower = code.trim().toLowerCase();
    if (lower.isEmpty) return null;
    return _openLine(
      (l) => !l.isProduct && (l.unitCode ?? '').toLowerCase() == lower,
    );
  }

  Future<List<WarehouseCandidateRow>> _lookup(String q) async {
    final page = await _fetchCandidates(q: q, cursor: null);
    return page?.$1 ?? const [];
  }

  ReceiveLine _addRow(WarehouseCandidateRow row) {
    final line = ReceiveLine.fromRow(++_seq, row);
    lines.add(line);
    _invalidateKey();
    return line;
  }

  /// Adds a picked row, or returns the open line that already holds the same
  /// gear for the same Site.
  ReceiveLine addOrMergeRow(WarehouseCandidateRow row) {
    // Found gear has its own line per issue; never merge stock into it.
    final existing = _openLine(
      (l) =>
          !l.isFound &&
          l.subjectKey == row.subjectKey &&
          (l.site.value?.siteId == row.site.siteId ||
              (l.isProduct && l.site.value == null)),
    );
    if (existing != null) {
      if (existing.isProduct && existing.site.value == null) {
        assignSite(existing, WarehouseSiteChoice.fromRow(row));
      }
      _highlight(existing);
      return existing;
    }
    final line = _addRow(row);
    _highlight(line);
    return line;
  }

  void assignSite(ReceiveLine line, WarehouseSiteChoice choice) {
    line.site.value = choice.site;
    line.customer.value = choice.customer;
    line.maxQuantity.value = choice.quantity;
    if (line.quantity.value > choice.quantity && choice.quantity > 0) {
      line.quantity.value = choice.quantity;
    }
    line.siteChoices.clear();
    if (line.status.value == ReceiveLineStatus.rejected) {
      line.status.value = ReceiveLineStatus.pending;
      line.errorMessage.value = '';
    }
    lines.refresh();
    _invalidateKey();
  }

  void removeLine(ReceiveLine line) {
    lines.remove(line);
    _invalidateKey();
  }

  /// The worker changed a rejected line, so its old error no longer applies.
  void markEdited(ReceiveLine line) {
    if (line.status.value != ReceiveLineStatus.rejected) return;
    if (line.site.value == null) return;
    line.status.value = ReceiveLineStatus.pending;
    line.errorMessage.value = '';
    lines.refresh();
  }

  void setVerdict(ReceiveLine line, VerdictResult verdict) {
    markEdited(line);
    line.verdict.value = verdict;
    if (verdict == VerdictResult.damaged) {
      line.damagedQty.value = line.quantity.value;
    } else {
      line.damagedQty.value = 0;
      line.damageDescription.value = '';
      line.photoLocalPaths.clear();
    }
    lines.refresh();
  }

  void addPhoto(ReceiveLine line, String path) {
    if (line.photoLocalPaths.length >= 5) {
      showToast('You can add up to 5 photos for each item.', isError: true);
      return;
    }
    line.photoLocalPaths.add(path);
  }

  Future<void> searchPickRows(String q) async {
    final request = ++_pickRequest;
    isPickLoading.value = true;
    final page = await _fetchCandidates(q: q, cursor: null);
    if (request != _pickRequest) return;
    pickRows.assignAll(page?.$1 ?? const []);
    _pickNextCursor = page?.$2;
    pickTotal.value = page?.$3 ?? 0;
    isPickLoading.value = false;
  }

  Future<void> loadMorePickRows() async {
    final cursor = _pickNextCursor;
    if (cursor == null || isPickLoadingMore.value || isPickLoading.value) {
      return;
    }
    final request = _pickRequest;
    isPickLoadingMore.value = true;
    final page = await _fetchCandidates(q: pickSearchCtrl.text, cursor: cursor);
    if (request == _pickRequest) {
      pickRows.addAll(page?.$1 ?? const []);
      _pickNextCursor = page?.$2;
    }
    isPickLoadingMore.value = false;
  }

  bool get hasMorePickRows => _pickNextCursor != null;

  /// True when this row is already in the batch for the same Site.
  bool isRowInBatch(WarehouseCandidateRow row) => lines.any(
    (l) =>
        l.isOpen &&
        !l.isFound &&
        l.subjectKey == row.subjectKey &&
        l.site.value?.siteId == row.site.siteId,
  );

  Future<(List<WarehouseCandidateRow>, String?, int)?> _fetchCandidates({
    required String q,
    required String? cursor,
  }) async {
    final query = <String, String>{'limit': '50'};
    if (q.trim().isNotEmpty) query['q'] = q.trim();
    if (cursor != null) query['cursor'] = cursor;
    final response = await _api.call(
      endPoint: warehouseCandidatesUrl,
      method: Method.get,
      queryParams: query,
      isShowToast: false,
    );
    if (!response.success || response.data is! Map) {
      if (response.isNetworkError) showToast(_offlineMessage, isError: true);
      return null;
    }
    final data = Map<String, dynamic>.from(response.data);
    final rows = data['items'] is List
        ? (data['items'] as List)
              .whereType<Map>()
              .map(
                (r) => WarehouseCandidateRow.fromJson(
                  Map<String, dynamic>.from(r),
                ),
              )
              .toList()
        : <WarehouseCandidateRow>[];
    final pageInfo = data['pageInfo'] is Map ? data['pageInfo'] as Map : {};
    return (
      rows,
      pageInfo['nextCursor']?.toString(),
      (data['total'] as num?)?.toInt() ?? rows.length,
    );
  }

  void _invalidateKey() {
    _idempotencyKey = null;
    _idempotencyBody = null;
  }

  String? validateBeforeSubmit() {
    final open = lines.where((l) => l.isOpen).toList();
    if (open.isEmpty) return 'Scan the gear that came off the trucks first.';
    final noSite = open.where((l) => l.site.value == null).length;
    if (noSite > 0) {
      return 'Choose a Site for $noSite item${noSite == 1 ? '' : 's'} first.';
    }
    for (final line in open) {
      if (line.verdict.value == VerdictResult.damaged &&
          line.damageDescription.value.trim().isEmpty) {
        return 'Write what is damaged on ${line.name}.';
      }
      if (line.countable && line.quantity.value <= 0) {
        return 'Set a quantity for ${line.name}.';
      }
      for (final cv in line.contentVerdicts) {
        if (cv.result.value == VerdictResult.damaged &&
            cv.damageDescription.value.trim().isEmpty) {
          return 'Write what is damaged on ${cv.content.name} in ${line.name}.';
        }
      }
    }
    return null;
  }

  List<Map<String, dynamic>> _buildLines(List<ReceiveLine> open) {
    final payload = <Map<String, dynamic>>[];
    for (final line in open) {
      final contentExceptions = line.isBox
          ? _contentExceptions(line)
          : const <Map<String, dynamic>>[];

      Map<String, dynamic> base(String clientLineId, int qty, String verdict) {
        final map = <String, dynamic>{
          'kind': line.kind,
          'clientLineId': clientLineId,
          'quantity': qty,
          'verdict': verdict,
        };
        if (line.issueId != null) map['issueId'] = line.issueId;
        switch (line.kind) {
          case 'box_content':
            map['boxUnitId'] = line.boxUnitId;
            map['boxContentId'] = line.boxContentId;
          case 'unit':
            map['unitId'] = line.unitId;
          case 'box':
            map['boxUnitId'] = line.boxUnitId;
            map['contentExceptions'] = contentExceptions;
          default:
            map['productId'] = line.productId;
            map['siteId'] = line.site.value?.siteId;
        }
        return map;
      }

      final total = line.countable ? line.quantity.value : 1;
      if (line.verdict.value == VerdictResult.ok) {
        payload.add(base(line.okClientLineId(), total, 'okay'));
        continue;
      }
      final damaged = line.countable
          ? line.damagedQty.value.clamp(1, total)
          : 1;
      final okay = total - damaged;
      if (okay > 0) payload.add(base(line.okClientLineId(), okay, 'okay'));
      payload.add(
        base(line.damagedClientLineId(), damaged, 'damaged')
          ..['damage'] = {'description': line.damageDescription.value.trim()},
      );
    }
    return payload;
  }

  List<Map<String, dynamic>> _contentExceptions(ReceiveLine line) {
    final exceptions = <Map<String, dynamic>>[];
    for (final cv in line.contentVerdicts) {
      // The Box can be damaged while its unmarked contents are okay.
      final result = cv.result.value ?? VerdictResult.ok;
      if (cv.result.value == null && line.verdict.value == VerdictResult.ok) {
        continue;
      }
      final verdict = switch (result) {
        VerdictResult.ok => 'okay',
        VerdictResult.damaged => 'damaged',
        VerdictResult.missing => 'missing',
      };
      final qty = switch (result) {
        VerdictResult.damaged => cv.damagedQty.value,
        VerdictResult.missing => cv.missingQty.value,
        VerdictResult.ok => cv.content.quantity,
      };
      final map = <String, dynamic>{
        'boxContentId': cv.content.boxContentId,
        'verdict': verdict,
        'quantity': qty > 0 ? qty : 1,
      };
      if (result == VerdictResult.damaged) {
        map['damage'] = {'description': cv.damageDescription.value.trim()};
      }
      exceptions.add(map);
    }
    return exceptions;
  }

  /// Sends every open line. Returns the parsed response when the backend
  /// read the batch (even when it rejected every line), or null on failure.
  Future<MixedWarehouseResponse?> submit() async {
    if (isSubmitting.value) return null;
    final problem = validateBeforeSubmit();
    if (problem != null) {
      showToast(problem, isError: true);
      return null;
    }

    final open = lines.where((l) => l.isOpen).toList();
    final linesPayload = _buildLines(open);
    final bodyFingerprint = jsonEncode(linesPayload);
    if (_idempotencyBody != bodyFingerprint) {
      _idempotencyKey = const Uuid().v4();
      _idempotencyBody = bodyFingerprint;
    }
    final body = {'idempotencyKey': _idempotencyKey, 'lines': linesPayload};

    isSubmitting.value = true;
    try {
      log('📤 Submitting mixed warehouse batch: $body');
      final response = await _api.call(
        endPoint: mixedWarehouseVerificationUrl,
        method: Method.post,
        body: body,
        isShowToast: false,
      );

      if (response.isNetworkError) {
        showToast('Cannot reach the server. Try sending again.', isError: true);
        return null;
      }

      final data = response.data is Map
          ? Map<String, dynamic>.from(response.data)
          : <String, dynamic>{};
      final code = data['code']?.toString();

      if (response.success ||
          code == 'MixedWarehouseAllLinesRejected' ||
          data['results'] is List) {
        final parsed = MixedWarehouseResponse.fromJson(data);
        _invalidateKey();
        await _applyResults(open, parsed);
        if (parsed.sites.isNotEmpty) _refreshLists();
        return parsed;
      }

      _invalidateKey();
      showToast(
        response.message.isNotEmpty
            ? response.message
            : 'The warehouse check was not saved. Try again.',
        isError: true,
      );
      return null;
    } catch (e) {
      log('Mixed warehouse submit error: $e');
      showToast('The warehouse check was not saved. Try again.', isError: true);
      return null;
    } finally {
      isSubmitting.value = false;
    }
  }

  /// Receives a single open line into the warehouse and commits it to the server immediately.
  Future<bool> receiveSingleLine({
    required ReceiveLine line,
    required VerdictResult verdict,
    int? quantity,
    int? damagedQuantity,
    String? damageDescription,
    List<String>? photoPaths,
  }) async {
    if (isSubmitting.value) return false;

    if (line.site.value == null) {
      showToast('Please select a site before receiving this item.', isError: true);
      return false;
    }

    line.verdict.value = verdict;
    if (verdict == VerdictResult.damaged) {
      if (damagedQuantity != null && damagedQuantity > 0) {
        line.damagedQty.value = damagedQuantity;
      } else if (line.damagedQty.value <= 0) {
        line.damagedQty.value = line.countable ? line.quantity.value : 1;
      }
      if (damageDescription != null) {
        line.damageDescription.value = damageDescription.trim();
      }
      if (photoPaths != null && photoPaths.isNotEmpty) {
        line.photoLocalPaths.assignAll(photoPaths);
      }
    } else {
      if (quantity != null && quantity > 0) {
        line.quantity.value = quantity;
      }
      line.damagedQty.value = 0;
    }

    final linesPayload = _buildLines([line]);
    if (linesPayload.isEmpty) {
      showToast('Could not build receipt line.', isError: true);
      return false;
    }

    final body = {
      'idempotencyKey': const Uuid().v4(),
      'lines': linesPayload,
    };

    isSubmitting.value = true;
    try {
      log('📤 Submitting immediate mixed warehouse line: $body');
      final response = await _api.call(
        endPoint: mixedWarehouseVerificationUrl,
        method: Method.post,
        body: body,
        isShowToast: false,
      );

      if (response.isNetworkError) {
        showToast('Cannot reach the server. Try sending again.', isError: true);
        return false;
      }

      final data = response.data is Map
          ? Map<String, dynamic>.from(response.data)
          : <String, dynamic>{};
      final code = data['code']?.toString();

      if (response.success ||
          code == 'MixedWarehouseAllLinesRejected' ||
          data['results'] is List) {
        final parsed = MixedWarehouseResponse.fromJson(data);
        await _applyResults([line], parsed);
        if (parsed.sites.isNotEmpty) _refreshLists();

        if (line.status.value == ReceiveLineStatus.received) {
          final statusStr = verdict == VerdictResult.ok ? 'OK' : 'Damaged';
          showToast('Received ${line.name} as $statusStr into warehouse!');
          vibrateFnSound();
          return true;
        } else {
          final err = line.errorMessage.value.isNotEmpty
              ? line.errorMessage.value
              : 'Failed to receive ${line.name} into warehouse.';
          showToast(err, isError: true);
          return false;
        }
      }

      showToast(
        response.message.isNotEmpty
            ? response.message
            : 'Item could not be received. Try again.',
        isError: true,
      );
      return false;
    } catch (e) {
      log('Error receiving single mixed warehouse line: $e');
      showToast('Error: $e', isError: true);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> _applyResults(
    List<ReceiveLine> sent,
    MixedWarehouseResponse response,
  ) async {
    final byClientId = {for (final r in response.results) r.clientLineId: r};

    for (final line in sent) {
      final ok = byClientId[line.okClientLineId()];
      final dmg = byClientId[line.damagedClientLineId()];
      final parts = [ok, dmg].whereType<MixedLineResult>().toList();
      if (parts.isEmpty) continue;

      final site = parts.map((p) => p.site).whereType<WarehouseSiteHeader>();
      if (site.isNotEmpty) line.site.value = site.first;

      final acceptedQty = parts
          .where((p) => p.accepted)
          .fold<int>(0, (sum, p) => sum + p.quantity);
      line.receivedQty.value += acceptedQty;

      for (final part in parts.where((p) => p.accepted)) {
        final reportId = part.damageReportId;
        final siteId = part.site?.siteId ?? line.site.value?.siteId;
        if (reportId != null && reportId.isNotEmpty && siteId != null) {
          await _uploadPhotos(line, siteId, reportId);
        }
      }

      final rejected = parts.where((p) => !p.accepted).toList();
      if (rejected.isEmpty) {
        line.status.value = ReceiveLineStatus.received;
        line.errorMessage.value = '';
        lines.remove(line);
        continue;
      }

      // Part of a split Product line may have been saved. Keep only the rest.
      if (line.countable && acceptedQty > 0) {
        line.quantity.value = rejected.fold<int>(
          0,
          (sum, p) => sum + _sentQuantity(line, p),
        );
        if (ok != null && ok.accepted) {
          line.damagedQty.value = line.quantity.value;
        } else if (dmg != null && dmg.accepted) {
          line.verdict.value = VerdictResult.ok;
          line.damagedQty.value = 0;
        }
      }

      final first = rejected.first;
      final available = first.available;
      if (line.countable && available != null) {
        line.maxQuantity.value = available;
      }
      line.status.value = ReceiveLineStatus.rejected;
      line.errorMessage.value =
          first.errorMessage ?? 'The backend could not save this item.';
      if (first.needsSiteChoice) {
        line.site.value = null;
        line.siteChoices.assignAll(first.siteChoices);
      }
    }
    lines.refresh();
  }

  int _sentQuantity(ReceiveLine line, MixedLineResult result) {
    if (result.clientLineId == line.damagedClientLineId()) {
      return line.damagedQty.value;
    }
    final damaged = line.verdict.value == VerdictResult.damaged
        ? line.damagedQty.value
        : 0;
    return line.quantity.value - damaged;
  }

  Future<void> _uploadPhotos(
    ReceiveLine line,
    String siteId,
    String damageReportId,
  ) async {
    final paths = List<String>.from(line.photoLocalPaths);
    if (paths.isEmpty) return;
    line.photoLocalPaths.clear();
    for (final path in paths) {
      final response = await _api.uploadMultipart(
        endPoint: damageRecordPhotosUrl(siteId, damageReportId),
        filePath: path,
        clientEvidenceId: const Uuid().v4(),
      );
      if (!response.success) {
        log('⚠️ Damage photo upload failed for $path');
      }
    }
  }

  void _refreshLists() {
    if (Get.isRegistered<RentalsController>()) {
      Get.find<RentalsController>().fetchRentals(isRefresh: true);
    }
    if (Get.isRegistered<SitesController>()) {
      Get.find<SitesController>().fetchSites(isRefresh: true);
    }
  }
}
