import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class PatientApi {
  PatientApi({http.Client? client, FlutterSecureStorage? storage})
    : client = client ?? http.Client(),
      storage = storage ?? const FlutterSecureStorage();
  final http.Client client;
  final FlutterSecureStorage storage;
  static const baseUrl = String.fromEnvironment(
    'THERA_API_URL',
    defaultValue: 'https://thera.dr-bike.shop/public/api/v1',
  );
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
    final response = await client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 25));
    if (response.statusCode == 401) {
      await clear();
      onUnauthorized?.call();
    }
    Map<String, dynamic> result;
    try {
      result = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw Exception('تعذر قراءة رد الخادم (${response.statusCode})');
    }
    if (response.statusCode >= 400) {
      final errors = result['errors'];
      throw Exception(
        errors is Map && errors.isNotEmpty
            ? (errors.values.first as List).join('\n')
            : result['message'] ?? 'تعذر إتمام الطلب',
      );
    }
    return result;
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
    final response = await client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 45));
    final result = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 401) {
      await clear();
      onUnauthorized?.call();
    }
    if (response.statusCode >= 400) {
      throw Exception(
        result['errors'] is Map
            ? (result['errors'] as Map).values.first.toString()
            : result['message'],
      );
    }
    return result;
  }

  Future<Uint8List> download(String path) async {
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
      await clear();
      onUnauthorized?.call();
    }
    if (response.statusCode >= 400) {
      throw Exception('تعذر تنزيل المستند (${response.statusCode})');
    }
    return response.bodyBytes;
  }
}
