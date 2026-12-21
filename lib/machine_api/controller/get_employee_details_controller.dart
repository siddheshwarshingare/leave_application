import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../model/employee_details_model.dart';
import '../service/get_employee_details_service.dart';

class EmployeeDetailsController extends GetxController {
  final EmployeeDetailsService service = EmployeeDetailsService();

  // Loading
  final RxBool isLoading = false.obs;

  // Employee object
  final Rxn<EmployeeDetailsModel> employeeDetails = Rxn<EmployeeDetailsModel>();

  // Error
  final RxString errorMessage = ''.obs;

  // Fetch employee by ID
  Future<void> fetchEmployeeDetails({
    required String employeeId,
    String? apiKey,
  }) async {
    if (isLoading.value) return;

    try {
      isLoading.value = true;
      errorMessage.value = '';
      employeeDetails.value = null;

      final EmployeeDetailsModel response = await service.getEmployeeDetails(
        employeeId: employeeId,
        apiKey: apiKey,
      );

      employeeDetails.value = response;

      debugPrint('Employee Name: ${response.firstName}');

      debugPrint('Employee Code: ${response.empCode}');

      debugPrint('Department: ${response.department?.deptName}');
    } catch (e) {
      errorMessage.value = e.toString();

      debugPrint('Employee Details Error: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // Clear employee data
  void clearEmployeeDetails() {
    employeeDetails.value = null;
    errorMessage.value = '';
  }
}
