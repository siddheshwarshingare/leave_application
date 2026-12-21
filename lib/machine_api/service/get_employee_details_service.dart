import 'dart:convert';

import 'package:http/http.dart' as http;

import '../model/employee_details_model.dart';

class EmployeeDetailsService {
  static const String baseUrl =
      'http://192.168.125.104/personnel/api/employees';

  Future<EmployeeDetailsModel> getEmployeeDetails({
    required String employeeId,
    String? apiKey,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/$employeeId/');

      final headers = <String, String>{'accept': '*/*'};

      if (apiKey != null && apiKey.isNotEmpty) {
        headers['authorization'] = apiKey;
      }

      final request = http.Request('GET', url);
      request.headers.addAll(headers);

      final response = await request.send().timeout(
        const Duration(seconds: 30),
      );

      final responseBody = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        final decoded = jsonDecode(responseBody);

        if (decoded is! Map<String, dynamic>) {
          throw Exception('Invalid employee response format');
        }

        return EmployeeDetailsModel.fromJson(decoded);
      } else {
        throw Exception(
          'Failed to fetch employee: '
          '${response.statusCode} - $responseBody',
        );
      }
    } catch (e) {
      throw Exception('Employee Details API Error: $e');
    }
  }
}
