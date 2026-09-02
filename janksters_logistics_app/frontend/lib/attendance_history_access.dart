import 'dart:convert';

import 'package:http/http.dart' as http;

class AttendanceHistoryAccess {
  static const _baseUrl = 'https://logistics-app-backend-o9t7.onrender.com';

  static Future<List<Map<String, dynamic>>> load(String? email) async {
    if (email == null || email.isEmpty) return [];
    final uri = Uri.parse(
      '$_baseUrl/attendance/seasons',
    ).replace(queryParameters: {'email': email.toLowerCase()});
    final response = await http.get(uri);
    if (response.statusCode != 200) return [];
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return List<dynamic>.from(data['seasons'] ?? [])
        .whereType<Map>()
        .map((season) => Map<String, dynamic>.from(season))
        .toList();
  }
}
