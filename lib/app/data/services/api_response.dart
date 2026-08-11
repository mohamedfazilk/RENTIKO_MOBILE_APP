import 'dart:convert';
import 'dart:developer';
import 'package:http/http.dart' as http;

class ApiResponse<T> {
  bool success;
  String message;
  dynamic data;
  bool isNetworkError;

  ApiResponse({
    required this.success,
    required this.message,
    required this.data,
    this.isNetworkError = false,
  });

  factory ApiResponse.fromHttpResponse(http.Response response) {
    final isSuccess = response.statusCode >= 200 && response.statusCode < 300;
    final rawBody = response.body;

    log('📥 Response [${response.statusCode}]: $rawBody');

    if (response.statusCode == 204 || rawBody.trim().isEmpty) {
      return ApiResponse(success: isSuccess, message: 'Success', data: null);
    }

    try {
      final decoded = json.decode(rawBody);

      String message = '';
      dynamic data;

      if (decoded is Map) {
        message = decoded['message']?.toString() ?? '';

        // If API returns {status: false}, treat as error
        if (decoded['status'] == false && !isSuccess) {
          return ApiResponse(
            success: false,
            message: message.isNotEmpty ? message : 'Request failed',
            data: null,
          );
        }

        // Extract data field if present, otherwise use whole map
        data = decoded['data'] ?? decoded;
      } else {
        // List or primitive response
        data = decoded;
      }

      return ApiResponse(data: data, success: isSuccess, message: message);
    } catch (e) {
      return ApiResponse(success: isSuccess, message: rawBody, data: rawBody);
    }
  }
}
