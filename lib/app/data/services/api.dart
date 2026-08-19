// lib/app/data/services/api.dart
import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Response;
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../../../core/storage/shared_pref.dart';
import '../../../core/dialog/app_snackbar.dart';
import 'urls.dart';
import 'api_response.dart';

enum Method { get, post, put, patch, delete }

class Api {
  Future<ApiResponse> call({
    required String endPoint,
    Method method = Method.get,
    Object? body,
    Map<String, String>? queryParams,
    Map<String, String>? customHeaders,
    bool showLoader = false,
    bool isShowToast = true,
  }) async {
    try {
      final userToken = await SharedPref.getToken();
      final headers = {
        'Content-Type': 'application/json',
        'Connection': 'close',
        if (userToken != null) 'Authorization': 'Bearer $userToken',
        ...?customHeaders,
      };

      var uri = Uri.parse('$baseUrl/$endPoint');
      if (queryParams != null && queryParams.isNotEmpty) {
        uri = uri.replace(queryParameters: queryParams);
      }

      log('🌐 API [$method] → $uri');
      if (body != null) log('📦 Body: ${json.encode(body)}');

      // If body is provided on GET, auto-switch to POST
      if (body != null && method == Method.get) {
        method = Method.post;
      }

      final request = switch (method) {
        Method.get => http.get(uri, headers: headers),
        Method.post => http.post(
          uri,
          body: json.encode(body),
          headers: headers,
        ),
        Method.patch => http.patch(
          uri,
          body: json.encode(body),
          headers: headers,
        ),
        Method.put => http.put(uri, body: json.encode(body), headers: headers),
        Method.delete => http.delete(
          uri,
          body: body != null ? json.encode(body) : null,
          headers: headers,
        ),
      };

      final response = await request.timeout(const Duration(seconds: 30));

      log('✅ Status: ${response.statusCode}');

      if (response.statusCode == 401 && endPoint != loginUrl) {
        // Token expired — clear and redirect to login
        await SharedPref.clearAll();
        Get.offAllNamed('/login');
        return ApiResponse(
          success: false,
          message: 'Session expired',
          data: null,
        );
      }

      final apiResponse = ApiResponse.fromHttpResponse(response);

      if (!apiResponse.success && isShowToast) {
        showToast(apiResponse.message, isError: true);
      }

      return apiResponse;
    } on SocketException catch (e) {
      debugPrint('🌐 SocketException: $e');
      return _errorResponse(
        'No internet connection or server unreachable (${e.message})',
        isShowToast,
      );
    } on TimeoutException catch (e) {
      debugPrint('⏳ TimeoutException: $e');
      return _errorResponse('Request timed out', isShowToast);
    } on HandshakeException catch (e) {
      debugPrint('🔐 HandshakeException: $e');
      return _errorResponse('Connection error (${e.message})', isShowToast);
    } catch (e) {
      debugPrint('❌ API Error: $e');
      return _errorResponse(e.toString(), isShowToast);
    }
  }

  Future<ApiResponse> uploadMultipart({
    required String endPoint,
    required String filePath,
    String? clientEvidenceId,
    String? actingAs,
  }) async {
    try {
      final userToken = await SharedPref.getToken();
      final uri = Uri.parse('$baseUrl/$endPoint');
      log('🌐 API [Multipart POST] → $uri');

      final request = http.MultipartRequest('POST', uri);
      if (userToken != null) {
        request.headers['Authorization'] = 'Bearer $userToken';
      }
      if (clientEvidenceId != null && clientEvidenceId.isNotEmpty) {
        request.fields['clientEvidenceId'] = clientEvidenceId;
      }
      if (actingAs != null && actingAs.isNotEmpty) {
        request.fields['actingAs'] = actingAs;
      }

      final file = File(filePath);
      if (await file.exists()) {
        final ext = filePath.split('.').last.toLowerCase();
        String mimeType = 'image/jpeg';
        if (ext == 'png') mimeType = 'image/png';
        if (ext == 'webp') mimeType = 'image/webp';
        final parts = mimeType.split('/');

        request.files.add(
          await http.MultipartFile.fromPath(
            'file',
            filePath,
            contentType: MediaType(parts[0], parts[1]),
          ),
        );
      } else {
        log('⚠️ File does not exist: $filePath');
        return ApiResponse(
          success: false,
          message: 'File not found',
          data: null,
        );
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      log('✅ Multipart Upload Status: ${response.statusCode}');
      return ApiResponse.fromHttpResponse(response);
    } catch (e) {
      log('❌ Multipart Error: $e');
      return ApiResponse(success: false, message: e.toString(), data: null);
    }
  }

  ApiResponse _errorResponse(String message, bool isShowToast) {
    if (isShowToast) {
      showToast(message, isError: true);
    }
    return ApiResponse(
      success: false,
      message: message,
      data: null,
      isNetworkError: true,
    );
  }
}
