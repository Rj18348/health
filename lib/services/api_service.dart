import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:health/constants/app_constants.dart';

class ApiService {
  static const String _baseUrl = AppConstants.baseUrl;

  // Generic GET request
  static Future<Map<String, dynamic>> get(String endpoint) async {
    final response = await http.get(Uri.parse('$_baseUrl$endpoint'));

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load data');
    }
  }

  // Generic POST request
  static Future<Map<String, dynamic>> post(String endpoint, Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$_baseUrl$endpoint'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(data),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to post data');
    }
  }

  // Health data endpoints
  Future<List<Map<String, dynamic>>> getHealthData(String userId) async {
    try {
      final response = await get('${AppConstants.healthEndpoint}/$userId');
      return List<Map<String, dynamic>>.from(response['data']);
    } catch (e) {
      throw Exception('Failed to load health data: $e');
    }
  }

  Future<void> saveHealthData(String userId, Map<String, dynamic> data) async {
    try {
      await post('${AppConstants.healthEndpoint}/$userId', data);
    } catch (e) {
      throw Exception('Failed to save health data: $e');
    }
  }

  // Reports endpoints
  Future<List<Map<String, dynamic>>> getReports(String userId) async {
    try {
      final response = await get('${AppConstants.reportsEndpoint}/$userId');
      return List<Map<String, dynamic>>.from(response['data']);
    } catch (e) {
      throw Exception('Failed to load reports: $e');
    }
  }

  Future<void> uploadReport(String userId, Map<String, dynamic> reportData) async {
    try {
      await post('${AppConstants.reportsEndpoint}/$userId', reportData);
    } catch (e) {
      throw Exception('Failed to upload report: $e');
    }
  }
}
