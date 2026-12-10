import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../config/app_environment.dart';
import 'patient_api_exception.dart';

class PatientApi {
  PatientApi({http.Client? client, FlutterSecureStorage? storage})
    : client = client ?? http.Client(),
      storage = storage ?? const FlutterSecureStorage();
  final http.Client client;
  final FlutterSecureStorage storage;
  String get baseUrl => AppConfig.apiBaseUrl;
  String? token;
  void Function()? onUnauthorized;
  Future<void> restore() async {
    token = await storage.read(key: 'thera_token');
  }

  Future<Map<String, dynamic>> request(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    final request = http.Request(
      method,
      Uri.parse('${baseUrl.replaceFirst(RegExp(r'/+$'), '')}/$path'),
    );
    request.headers.addAll({
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    });
    if (body != null) request.body = jsonEncode(body);
    try {
      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 25));
      return await _decode(response);
    } on TimeoutException {
      throw const PatientTimeoutException(
        'استغرق الاتصال وقتًا أطول من المتوقع. حاول مرة أخرى.',
      );
    } on http.ClientException {
      throw const PatientNetworkException(
        'تعذر الاتصال بالخادم. تحقق من الإنترنت وحاول مرة أخرى.',
      );
    }
  }

  Future<void> authenticate(String action, Map<String, dynamic> data) async {
    final response = await request('POST', 'auth/$action', {
      ...data,
      'device_name': 'THERA mobile',
    });
    token = response['data']['token'] as String;
    await storage.write(key: 'thera_token', value: token);
  }

  Future<void> clear() async {
    token = null;
    await storage.delete(key: 'thera_token');
  }

  Future<Map<String, dynamic>> upload(
    String path,
    Map<String, String> fields,
    String filename,
    List<int> bytes,
  ) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${baseUrl.replaceFirst(RegExp(r'/+$'), '')}/$path'),
    );
    request.headers.addAll({
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    });
    request.fields.addAll(fields);
    request.files.add(
      http.MultipartFile.fromBytes('proof', bytes, filename: filename),
    );
    try {
      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 45));
      return await _decode(response);
    } on TimeoutException {
      throw const PatientTimeoutException(
        'استغرق رفع الملف وقتًا أطول من المتوقع.',
      );
    } on http.ClientException {
      throw const PatientNetworkException(
        'تعذر رفع الملف. تحقق من الإنترنت وحاول مرة أخرى.',
      );
    }
  }

  Future<Uint8List> download(String path) async {
    try {
      final response = await client
          .get(
            Uri.parse('${baseUrl.replaceFirst(RegExp(r'/+$'), '')}/$path'),
            headers: {
              'Accept': 'application/pdf',
              if (token != null) 'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 45));
      if (response.statusCode == 401) {
        await _expireSession();
        throw const PatientUnauthorizedException('انتهت الجلسة.');
      }
      if (response.statusCode >= 400) {
        throw PatientApiException(
          'تعذر تنزيل المستند (${response.statusCode})',
          statusCode: response.statusCode,
        );
      }
      return response.bodyBytes;
    } on TimeoutException {
      throw const PatientTimeoutException(
        'استغرق تنزيل المستند وقتًا أطول من المتوقع.',
      );
    } on http.ClientException {
      throw const PatientNetworkException(
        'تعذر تنزيل المستند. تحقق من الإنترنت وحاول مرة أخرى.',
      );
    }
  }

  Future<Map<String, dynamic>> _decode(http.Response response) async {
    Map<String, dynamic> result;
    try {
      result = jsonDecode(response.body) as Map<String, dynamic>;
    } on FormatException {
      throw PatientApiException(
        'تعذر قراءة رد الخادم (${response.statusCode})',
        statusCode: response.statusCode,
      );
    }

    final errors = _normalizeErrors(result['errors']);
    final message = _message(result, errors);
    if (response.statusCode == 401) {
      await _expireSession();
      throw PatientUnauthorizedException(message);
    }
    if (response.statusCode == 403) {
      throw PatientForbiddenException(message);
    }
    if (response.statusCode == 422) {
      throw PatientValidationException(message, errors: errors);
    }
    if (response.statusCode >= 400) {
      throw PatientApiException(
        message,
        statusCode: response.statusCode,
        errors: errors,
      );
    }
    return result;
  }

  Map<String, List<String>> _normalizeErrors(dynamic rawErrors) {
    if (rawErrors is! Map) {
      return const {};
    }
    return rawErrors.map((key, value) {
      final messages = value is List
          ? value.map((item) => item.toString()).toList()
          : [value.toString()];
      return MapEntry(key.toString(), messages);
    });
  }

  String _message(
    Map<String, dynamic> result,
    Map<String, List<String>> errors,
  ) {
    if (errors.isNotEmpty) {
      return errors.values.first.join('\n');
    }
    return result['message']?.toString() ?? 'تعذر إتمام الطلب';
  }

  Future<void> _expireSession() async {
    await clear();
    onUnauthorized?.call();
  }
}
