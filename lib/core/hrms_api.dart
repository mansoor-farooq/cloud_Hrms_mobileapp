import 'package:dio/dio.dart';
import 'package:intl/intl.dart';

import 'api_client.dart';
import 'models/models.dart';

final _dateFmt = DateFormat('yyyy-MM-dd');

/// One method per HRMS.API endpoint this app uses. Every "list my X" call
/// passes employeeId explicitly — see AuthState's comment: the server has
/// no auto "current employee" scoping on these endpoints, only a permission
/// check, so the client must supply its own employeeId (from the JWT claim).
class HrmsApi {
  HrmsApi(this._client);
  final ApiClient _client;
  Dio get _dio => _client.dio;

  // ---------------- Employee ----------------

  Future<EmployeeProfile> getMyProfile(String employeeId) async {
    try {
      final res = await _dio.get('/employees/$employeeId');
      return EmployeeProfile.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  // ---------------- Attendance ----------------

  Future<AttendanceLog> checkIn(
    String? employeeId, {
    double? lat,
    double? lng,
  }) async {
    try {
      final res = await _dio.post(
        '/attendance-logs/check-in',
        data: {
          if (employeeId != null) 'employeeId': employeeId,
          if (lat != null) 'latitude': lat,
          if (lng != null) 'longitude': lng,
          'source': 'MobileApp',
        },
      );
      return AttendanceLog.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<AttendanceLog> checkOut(String? employeeId) async {
    try {
      final res = await _dio.post(
        '/attendance-logs/check-out',
        data: {if (employeeId != null) 'employeeId': employeeId},
      );
      return AttendanceLog.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<List<AttendanceLog>> myAttendance(
    String? employeeId, {
    DateTime? from,
    DateTime? to,
  }) async {
    try {
      final res = await _dio.get(
        '/attendance-logs',
        queryParameters: {
          if (employeeId != null) 'employeeId': employeeId,
          'pageSize': 100,
          if (from != null) 'fromDate': _dateFmt.format(from),
          if (to != null) 'toDate': _dateFmt.format(to),
        },
      );
      return PagedResult.fromJson(
        res.data as Map<String, dynamic>,
        AttendanceLog.fromJson,
      ).items;
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  // ---------------- Leave ----------------

  /// Optional backend catalog route. The supplied deployment currently
  /// returns 404, so the form reports that dependency instead of inventing
  /// leave types locally.
  Future<List<LeaveType>> leaveTypes() async {
    try {
      final res = await _dio.get('/leave-types');
      return (res.data as List)
          .map((e) => LeaveType.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        throw ApiException(
          'GET /leave-types is not available in Swagger. The backend must add a leave-type list endpoint.',
          statusCode: 404,
        );
      }
      throw toApiException(e);
    }
  }

  Future<LeaveBalance> leaveBalance(
    String employeeId,
    String leaveTypeId, {
    int? fiscalYear,
  }) async {
    try {
      final res = await _dio.get(
        '/leave-balances/$employeeId/$leaveTypeId',
        queryParameters: {if (fiscalYear != null) 'fiscalYear': fiscalYear},
      );
      return LeaveBalance.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<List<LeaveApplication>> myLeaveApplications(
    String employeeId, {
    String? status,
  }) async {
    try {
      final res = await _dio.get(
        '/leave-applications',
        queryParameters: {
          'employeeId': employeeId,
          'pageSize': 100,
          if (status != null) 'status': status,
        },
      );
      return PagedResult.fromJson(
        res.data as Map<String, dynamic>,
        LeaveApplication.fromJson,
      ).items;
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<LeaveApplication> applyLeave({
    required String employeeId,
    required String leaveTypeId,
    required DateTime from,
    required DateTime to,
    String? reason,
    bool isHalfDay = false,
  }) async {
    try {
      final res = await _dio.post(
        '/leave-applications',
        data: {
          'employeeId': employeeId,
          'leaveTypeId': leaveTypeId,
          'fromDate': _dateFmt.format(from),
          'toDate': _dateFmt.format(to),
          'reason': reason,
          'isHalfDay': isHalfDay,
        },
      );
      return LeaveApplication.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<void> cancelLeave(String id, {String? reason}) async {
    try {
      await _dio.post(
        '/leave-applications/$id/cancel',
        data: {'id': id, 'reason': reason},
      );
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  // ---------------- Expense ----------------

  /// Optional backend catalog route. The supplied deployment currently
  /// returns 404; the form uses existing employee claims as a safe fallback.
  Future<List<ExpenseCategory>> expenseCategories() async {
    try {
      final res = await _dio.get('/expense-categories');
      return (res.data as List)
          .map((e) => ExpenseCategory.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        throw ApiException(
          'GET /expense-categories is not available in Swagger. The backend must add an expense-category list endpoint.',
          statusCode: 404,
        );
      }
      throw toApiException(e);
    }
  }

  Future<List<ExpenseClaim>> myExpenseClaims(
    String employeeId, {
    String? status,
  }) async {
    try {
      final res = await _dio.get(
        '/expense-claims/search',
        queryParameters: {
          'employeeId': employeeId,
          'pageSize': 100,
          if (status != null) 'status': status,
        },
      );
      return PagedResult.fromJson(
        res.data as Map<String, dynamic>,
        ExpenseClaim.fromJson,
      ).items;
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<ExpenseClaim> submitExpenseClaim({
    required String employeeId,
    required String expenseCategoryId,
    required double amount,
    required DateTime expenseDate,
    String? description,
  }) async {
    try {
      final res = await _dio.post(
        '/expense-claims',
        data: {
          'employeeId': employeeId,
          'expenseCategoryId': expenseCategoryId,
          'amount': amount,
          'expenseDate': _dateFmt.format(expenseDate),
          'description': description,
        },
      );
      return ExpenseClaim.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  // ---------------- Payroll ----------------

  Future<List<Payslip>> myPayslips(String employeeId) async {
    try {
      final res = await _dio.get(
        '/payroll/payslips',
        queryParameters: {'employeeId': employeeId, 'pageSize': 100},
      );
      return PagedResult.fromJson(
        res.data as Map<String, dynamic>,
        Payslip.fromJson,
      ).items;
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  // ---------------- Notifications ----------------

  Future<List<AppNotification>> myNotifications(String employeeId) async {
    try {
      final res = await _dio.get(
        '/notifications/inbox/$employeeId',
        queryParameters: {'pageSize': 100},
      );
      return PagedResult.fromJson(
        res.data as Map<String, dynamic>,
        AppNotification.fromJson,
      ).items;
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<int> unreadNotificationCount(String employeeId) async {
    try {
      final res = await _dio.get('/notifications/unread-count/$employeeId');
      return (res.data as num).toInt();
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<void> markNotificationRead(String id) async {
    try {
      await _dio.post('/notifications/$id/read');
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  // ---------------- Calendar / employee context ----------------

  Future<List<CalendarEvent>> calendarMonth(int year, int month) async {
    try {
      final res = await _dio.get(
        '/calendar-view/month',
        queryParameters: {'year': year, 'month': month},
      );
      return (res.data as List)
          .map((item) => CalendarEvent.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<List<CalendarEvent>> upcomingCalendar(
    String employeeId, {
    int withinDays = 30,
  }) async {
    try {
      final res = await _dio.get(
        '/calendar-view/upcoming',
        queryParameters: {'employeeId': employeeId, 'withinDays': withinDays},
      );
      return (res.data as List)
          .map((item) => CalendarEvent.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<List<Holiday>> holidays(DateTime from, DateTime to) async {
    try {
      final res = await _dio.get(
        '/calendar/holidays',
        queryParameters: {
          'fromDate': _dateFmt.format(from),
          'toDate': _dateFmt.format(to),
        },
      );
      return (res.data as List)
          .map((item) => Holiday.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<Shift> employeeShift(String employeeId, DateTime date) async {
    try {
      final res = await _dio.get(
        '/calendar/rosters/employee-shift',
        queryParameters: {
          'employeeId': employeeId,
          'date': _dateFmt.format(date),
        },
      );
      return Shift.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<EmployeeReporting> employeeReporting(String employeeId) async {
    try {
      final res = await _dio.get('/employees/$employeeId/reporting');
      return EmployeeReporting.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<LeaveApplication> leaveApplicationDetail(String id) async {
    try {
      final res = await _dio.get('/leave-applications/$id');
      return LeaveApplication.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<ExpenseClaim> expenseClaimDetail(String id) async {
    try {
      final res = await _dio.get('/expense-claims/detail/$id');
      return ExpenseClaim.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<Payslip> payslipDetail(String id) async {
    try {
      final res = await _dio.get('/payroll/payslips/$id');
      return Payslip.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }
}
