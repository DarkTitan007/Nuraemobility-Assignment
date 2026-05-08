import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/message_model.dart';

class ApiService {
  static const String _baseUrl = 'https://interview.nuraemobility.co.in';
  static const String _token = 'io2c4theckles2fo8r78i';

  static Map<String, String> get _headers => {
        'Authorization': 'Bearer $_token',
        'Content-Type': 'application/json',
      };

  /// Health check — returns true if the server is reachable.
  static Future<bool> checkHealth() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/health'),
      headers: _headers,
    );
    return response.statusCode == 200;
  }

  /// Returns all messages for this token, sorted by counter asc.
  static Future<List<ServerMessage>> fetchMessages() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/messages'),
      headers: _headers,
    );
    if (response.statusCode != 200) {
      throw Exception('GET /messages failed: ${response.statusCode}');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final list = (data['messages'] as List<dynamic>)
        .map((e) => ServerMessage.fromJson(e as Map<String, dynamic>))
        .toList();
    list.sort((a, b) => a.counter.compareTo(b.counter));
    return list;
  }

  /// Resets all messages for this token on the server.
  static Future<void> reset() async {
    final response = await http.post(
      Uri.parse('$_baseUrl/reset'),
      headers: _headers,
    );
    if (response.statusCode != 200) {
      throw Exception('POST /reset failed: ${response.statusCode}');
    }
  }
}
