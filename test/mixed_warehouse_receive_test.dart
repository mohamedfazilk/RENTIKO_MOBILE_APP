import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rentiko/core/config/app_config.dart';
import 'package:rentiko/app/data/models/mixed_warehouse_model.dart';
import 'package:rentiko/app/data/models/rental_workspace_model.dart';
import 'package:rentiko/app/presentation/controller/mixed_warehouse_controller.dart';
import 'package:rentiko/app/presentation/controller/verification_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'damaged Box sends unmarked contents as okay and preserves exceptions',
    () async {
      SharedPreferences.setMockInitialValues({});
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      AppConfig.initialize(
        environment: Environment.staging,
        appName: 'Test',
        baseUrl: 'http://127.0.0.1:${server.port}',
      );
      final captured = Completer<Map<String, dynamic>>();
      server.listen((request) async {
        captured.complete(
          jsonDecode(await utf8.decoder.bind(request).join())
              as Map<String, dynamic>,
        );
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode({'results': [], 'sites': []}));
        await request.response.close();
      });
      final line = ReceiveLine(
        seq: 1,
        kind: 'box',
        boxUnitId: 'box',
        name: 'Lighting Box',
        code: 'BOX-1',
        site: const WarehouseSiteHeader(
          siteId: 'site',
          siteName: 'Hall',
          eventDate: '',
        ),
        contents: [
          for (final id in ['okay', 'damaged', 'missing'])
            RentalBoxContent(
              kind: 'box_content',
              boxContentId: id,
              name: id,
              code: id,
              quantity: 2,
            ),
        ],
      );
      final controller = MixedWarehouseController();
      addTearDown(controller.onClose);
      controller.lines.add(line);
      controller.setVerdict(line, VerdictResult.damaged);
      line.damageDescription.value = 'Cracked lid';
      line.contentVerdicts[1].result.value = VerdictResult.damaged;
      line.contentVerdicts[1].damagedQty.value = 1;
      line.contentVerdicts[1].damageDescription.value = 'Broken connector';
      line.contentVerdicts[2].result.value = VerdictResult.missing;
      line.contentVerdicts[2].missingQty.value = 1;
      await HttpOverrides.runWithHttpOverrides(() async {
        expect(await controller.submit(), isNotNull);
      }, _RealHttpOverrides());
      final body = await captured.future.timeout(const Duration(seconds: 5));
      final sent = (body['lines'] as List).single as Map;
      expect(sent['verdict'], 'damaged');
      expect(sent['contentExceptions'], [
        {'boxContentId': 'okay', 'verdict': 'okay', 'quantity': 2},
        {
          'boxContentId': 'damaged',
          'verdict': 'damaged',
          'quantity': 1,
          'damage': {'description': 'Broken connector'},
        },
        {'boxContentId': 'missing', 'verdict': 'missing', 'quantity': 1},
      ]);
    },
  );
}

class _RealHttpOverrides extends HttpOverrides {}
