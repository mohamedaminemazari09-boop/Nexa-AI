import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiClient {
  static const String _configuredBaseUrl = String.fromEnvironment(
    'NexaAI_API_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );
  static String get baseUrl => _configuredBaseUrl.replaceFirst(RegExp(r'/+$'), '');
  static const Duration _timeout = Duration(seconds: 15);

  static Map<String, dynamic> _object(http.Response response) {
    final decoded = jsonDecode(response.body);
    final data = decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(data['detail'] ?? 'Request failed (${response.statusCode})');
    }
    return data;
  }

  static Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body) async {
    final response = await http.post(
      Uri.parse('$baseUrl$path'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    ).timeout(_timeout);
    return _object(response);
  }

  static Future<Map<String, dynamic>> register(String email, String password) =>
      _post('/api/auth/register', {'email': email, 'password': password});
  static Future<Map<String, dynamic>> login(String email, String password) =>
      _post('/api/auth/login', {'email': email, 'password': password});

  static Future<Map<String, dynamic>> me(String token) async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/auth/me'),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(_timeout);
    return _object(response);
  }

  static Future<List<dynamic>> getList(String path, String token) async {
    final response = await http.get(
      Uri.parse('$baseUrl$path'),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(_timeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final body = jsonDecode(response.body);
      throw Exception(body is Map ? body['detail'] : 'Request failed');
    }
    return jsonDecode(response.body) as List<dynamic>;
  }

  static Future<Map<String, dynamic>> postAuthenticated(
    String path, String token, Map<String, dynamic> body,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl$path'),
      headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
      body: jsonEncode(body),
    ).timeout(_timeout);
    return _object(response);
  }

  static Future<void> deleteAuthenticated(String path, String token) async {
    final response = await http.delete(
      Uri.parse('$baseUrl$path'),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(_timeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Delete failed (${response.statusCode})');
    }
  }
}
