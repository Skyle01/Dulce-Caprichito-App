// lib/services/http_helper.dart
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class HttpHelper {
  // Para emulador Android (✅ ACTUAL):
  static const String _baseUrl = 'http://10.0.2.2:3001/api';
  // Para Windows local: static const String _baseUrl = 'http://localhost:3001/api';

  // GET request con token
  static Future<http.Response> get(String endpoint) async {
    final token = await AuthService.getToken();
    final headers = {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };

    return http.get(Uri.parse('$_baseUrl$endpoint'), headers: headers);
  }

  // POST request con token
  static Future<http.Response> post(String endpoint, dynamic body) async {
    final token = await AuthService.getToken();
    final headers = {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };

    return http.post(
      Uri.parse('$_baseUrl$endpoint'),
      headers: headers,
      body: body,
    );
  }

  // PUT request con token
  static Future<http.Response> put(String endpoint, dynamic body) async {
    final token = await AuthService.getToken();
    final headers = {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };

    return http.put(
      Uri.parse('$_baseUrl$endpoint'),
      headers: headers,
      body: body,
    );
  }

  // DELETE request con token
  static Future<http.Response> delete(String endpoint) async {
    final token = await AuthService.getToken();
    final headers = {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };

    return http.delete(Uri.parse('$_baseUrl$endpoint'), headers: headers);
  }

  // PATCH request con token
  static Future<http.Response> patch(String endpoint, dynamic body) async {
    final token = await AuthService.getToken();
    final headers = {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };

    return http.patch(
      Uri.parse('$_baseUrl$endpoint'),
      headers: headers,
      body: body,
    );
  }
}
