import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  static String? token;

  final http.Client _client;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null && token!.isNotEmpty) 'Authorization': 'Bearer $token',
      };

  Future<Map<String, dynamic>> getJson(String path) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.apiPrefix}$path'),
      headers: _headers,
    );
    return _decodeObject(response);
  }

  Future<List<dynamic>> getJsonList(String path) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.apiPrefix}$path'),
      headers: _headers,
    );
    return _decodeList(response);
  }

  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> body,
  ) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.apiPrefix}$path'),
      headers: _headers,
      body: jsonEncode(body),
    );
    return _decodeObject(response);
  }

  Future<Map<String, dynamic>> patchJson(
    String path,
    Map<String, dynamic> body, {
    String? apiKey,
  }) async {
    final headers = Map<String, String>.from(_headers);
    if (apiKey != null) headers['X-Api-Key'] = apiKey;
    final response = await _client.patch(
      Uri.parse('${ApiConfig.apiPrefix}$path'),
      headers: headers,
      body: jsonEncode(body),
    );
    return _decodeObject(response);
  }

  Map<String, dynamic> _decodeObject(http.Response response) {
    final body = response.body.isEmpty ? '{}' : response.body;
    final decoded = jsonDecode(body);
    if (response.statusCode >= 400) {
      final msg = decoded is Map && decoded['error'] != null
          ? decoded['error'].toString()
          : 'Error HTTP ${response.statusCode}';
      throw ApiException(msg, statusCode: response.statusCode);
    }
    if (decoded is! Map<String, dynamic>) {
      throw ApiException('Respuesta inválida del servidor');
    }
    return decoded;
  }

  List<dynamic> _decodeList(http.Response response) {
    final decoded = jsonDecode(response.body);
    if (response.statusCode >= 400) {
      final msg = decoded is Map && decoded['error'] != null
          ? decoded['error'].toString()
          : 'Error HTTP ${response.statusCode}';
      throw ApiException(msg, statusCode: response.statusCode);
    }
    if (decoded is! List) {
      throw ApiException('Respuesta inválida del servidor');
    }
    return decoded;
  }

  Future<bool> healthCheck() async {
    try {
      final data = await getJson('/health');
      return data['ok'] == true;
    } catch (_) {
      return false;
    }
  }
}
