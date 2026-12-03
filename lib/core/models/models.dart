// Plain data classes mirroring the server's DTOs (HRMS.API). Field names/
// shapes come straight from the controllers — see each class's comment.
// Kept deliberately simple (no code-gen) so the app has no build_runner step.

class LoginResponse {
  LoginResponse({required this.accessToken, required this.expiresAt});
  final String accessToken;
  final DateTime expiresAt;

  factory LoginResponse.fromJson(Map<String, dynamic> j) => LoginResponse(
        accessToken: j['accessToken'] as String,
        expiresAt: DateTime.parse(j['expiresAt'] as String),
      );
}

/// PagedResult<T> — Items/TotalCount/PageNumber/PageSize/TotalPages.
class PagedResult<T> {
  PagedResult({required this.items, required this.totalCount});
  final List<T> items;
  final int totalCount;

  factory PagedResult.fromJson(
    Map<String, dynamic> j,
    T Function(Map<String, dynamic>) fromJson,
  ) =>
      PagedResult(
        items: (j['items'] as List? ?? [])
            .map((e) => fromJson(e as Map<String, dynamic>))
            .toList(),
        totalCount: (j['totalCount'] as num?)?.toInt() ?? 0,
      );
}

class EmployeeProfile {
  EmployeeProfile({
    required this.id,
    required this.employeeCode,
    required this.firstName,
    this.middleName,
    required this.lastName,
    this.workEmail,
    this.personalEmail,
    this.phone,
    this.status,
    this.photoUrl,
  });
  final String id;
  final String employeeCode;
  final String firstName;
  final String? middleName;
  final String lastName;
  final String? workEmail;
  final String? personalEmail;
  final String? phone;
  final String? status;
  final String? photoUrl;

  String get fullName => [
        firstName,
        middleName,
        lastName,
      ].where((p) => p != null && p!.isNotEmpty).join(' ');

  factory EmployeeProfile.fromJson(Map<String, dynamic> j) => EmployeeProfile(
        id: j['id'] as String,
        employeeCode: j['employeeCode'] as String? ?? '',
        firstName: j['firstName'] as String? ?? '',
        middleName: j['middleName'] as String?,
        lastName: j['lastName'] as String? ?? '',
        workEmail: j['workEmail'] as String?,
        personalEmail: j['personalEmail'] as String?,
        phone: j['phone'] as String?,
        status: j['status'] as String?,
        photoUrl: j['photoUrl'] as String?,
      );
}

/// Shape for the optional GET /api/v1/leave-types catalog route.
class LeaveType {
  LeaveType({required this.id, required this.name, required this.isPaid});
  final String id;
  final String name;
  final bool isPaid;

  factory LeaveType.fromJson(Map<String, dynamic> j) => LeaveType(
        id: j['id'] as String,
        name: j['name'] as String? ?? '',
        isPaid: j['isPaid'] as bool? ?? true,
      );
}

/// Shape for the optional GET /api/v1/expense-categories catalog route.
class ExpenseCategory {
  ExpenseCategory({required this.id, required this.name});
  final String id;
  final String name;

  factory ExpenseCategory.fromJson(Map<String, dynamic> j) =>
      ExpenseCategory(id: j['id'] as String, name: j['name'] as String? ?? '');
}

class AttendanceLog {
  AttendanceLog({
    required this.id,
    required this.attendanceDate,
    this.checkIn,
    this.checkOut,
    required this.status,
    required this.overtimeHours,
    required this.lateMinutes,
  });
  final String id;
  final DateTime attendanceDate;
  final DateTime? checkIn;
  final DateTime? checkOut;
  final String status;
  final num overtimeHours;
  final int lateMinutes;

  factory AttendanceLog.fromJson(Map<String, dynamic> j) => AttendanceLog(
        id: j['id'] as String,
        attendanceDate: DateTime.parse(j['attendanceDate'] as String),
        checkIn: j['checkIn'] == null
            ? null
            : DateTime.parse(j['checkIn'] as String),
        checkOut: j['checkOut'] == null
            ? null
            : DateTime.parse(j['checkOut'] as String),
        status: j['status'] as String? ?? '',
        overtimeHours: (j['overtimeHours'] as num?) ?? 0,
        lateMinutes: (j['lateMinutes'] as num?)?.toInt() ?? 0,
      );
}

class LeaveApplication {
  LeaveApplication({
    required this.id,
    required this.leaveTypeId,
    required this.fromDate,
    required this.toDate,
    required this.days,
    this.reason,
    required this.status,
  });
  final String id;
  final String leaveTypeId;
  final DateTime fromDate;
  final DateTime toDate;
  final num days;
  final String? reason;
  final String status;

  factory LeaveApplication.fromJson(Map<String, dynamic> j) => LeaveApplication(
        id: j['id'] as String,
        leaveTypeId: j['leaveTypeId'] as String,
        fromDate: DateTime.parse(j['fromDate'] as String),
        toDate: DateTime.parse(j['toDate'] as String),
        days: (j['days'] as num?) ?? 0,
        reason: j['reason'] as String?,
        status: j['status'] as String? ?? '',
      );
}

class LeaveBalance {
  LeaveBalance({
    required this.leaveTypeId,
    required this.fiscalYear,
    required this.accrued,
    required this.used,
    required this.balance,
  });
  final String leaveTypeId;
  final int fiscalYear;
  final num accrued;
  final num used;
  final num balance;

  factory LeaveBalance.fromJson(Map<String, dynamic> j) => LeaveBalance(
        leaveTypeId: j['leaveTypeId'] as String,
        fiscalYear: (j['fiscalYear'] as num?)?.toInt() ?? 0,
        accrued: (j['accrued'] as num?) ?? 0,
        used: (j['used'] as num?) ?? 0,
        balance: (j['balance'] as num?) ?? 0,
      );
}

class ExpenseClaim {
  ExpenseClaim({
    required this.id,
    required this.expenseCategoryId,
    required this.expenseCategoryName,
    required this.amount,
    required this.expenseDate,
    this.description,
    required this.status,
  });
  final String id;
  final String expenseCategoryId;
  final String expenseCategoryName;
  final num amount;
  final DateTime expenseDate;
  final String? description;
  final String status;

  factory ExpenseClaim.fromJson(Map<String, dynamic> j) => ExpenseClaim(
        id: j['id'] as String,
        expenseCategoryId: j['expenseCategoryId'] as String? ?? '',
        expenseCategoryName: j['expenseCategoryName'] as String? ?? '',
        amount: (j['amount'] as num?) ?? 0,
        expenseDate: DateTime.parse(j['expenseDate'] as String),
        description: j['description'] as String?,
        status: j['status'] as String? ?? '',
      );
}

class Payslip {
  Payslip({
    required this.id,
    required this.grossPay,
    required this.totalDeductions,
    required this.netPay,
    required this.status,
    this.pdfUrl,
  });
  final String id;
  final num grossPay;
  final num totalDeductions;
  final num netPay;
  final String status;
  final String? pdfUrl;

  factory Payslip.fromJson(Map<String, dynamic> j) => Payslip(
        id: j['id'] as String,
        grossPay: (j['grossPay'] as num?) ?? 0,
        totalDeductions: (j['totalDeductions'] as num?) ?? 0,
        netPay: (j['netPay'] as num?) ?? 0,
        status: j['status'] as String? ?? '',
        pdfUrl: j['pdfUrl'] as String?,
      );
}

class AppNotification {
  AppNotification({
    required this.id,
    required this.channel,
    required this.status,
    this.sentAt,
    this.readAt,
  });
  final String id;
  final String channel;
  final String status;
  final DateTime? sentAt;
  final DateTime? readAt;

  bool get isRead => readAt != null;

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: j['id'] as String,
        channel: j['channel'] as String? ?? '',
        status: j['status'] as String? ?? '',
        sentAt:
            j['sentAt'] == null ? null : DateTime.parse(j['sentAt'] as String),
        readAt:
            j['readAt'] == null ? null : DateTime.parse(j['readAt'] as String),
      );
}

class CalendarEvent {
  CalendarEvent({
    required this.date,
    required this.eventType,
    required this.title,
    this.employeeId,
  });

  final DateTime date;
  final String eventType;
  final String title;
  final String? employeeId;

  factory CalendarEvent.fromJson(Map<String, dynamic> j) => CalendarEvent(
        date: DateTime.parse(j['date'] as String),
        eventType: j['eventType'] as String? ?? '',
        title: j['title'] as String? ?? '',
        employeeId: j['employeeId'] as String?,
      );
}

class Holiday {
  Holiday({
    required this.id,
    required this.date,
    required this.name,
    required this.isOptional,
    required this.isActive,
  });

  final String id;
  final DateTime date;
  final String name;
  final bool isOptional;
  final bool isActive;

  factory Holiday.fromJson(Map<String, dynamic> j) => Holiday(
        id: j['id'] as String,
        date: DateTime.parse(j['holidayDate'] as String),
        name: j['name'] as String? ?? '',
        isOptional: j['isOptional'] as bool? ?? false,
        isActive: j['isActive'] as bool? ?? true,
      );
}

class Shift {
  Shift({
    required this.id,
    required this.name,
    required this.startTime,
    required this.endTime,
    required this.graceMinutes,
    required this.isNightShift,
  });

  final String id;
  final String name;
  final String startTime;
  final String endTime;
  final int graceMinutes;
  final bool isNightShift;

  factory Shift.fromJson(Map<String, dynamic> j) => Shift(
        id: j['id'] as String,
        name: j['name'] as String? ?? '',
        startTime: j['startTime'] as String? ?? '',
        endTime: j['endTime'] as String? ?? '',
        graceMinutes: (j['graceMinutes'] as num?)?.toInt() ?? 0,
        isNightShift: j['isNightShift'] as bool? ?? false,
      );
}

class EmployeeSummary {
  EmployeeSummary({
    required this.id,
    required this.employeeCode,
    required this.fullName,
    this.designationTitle,
  });

  final String id;
  final String employeeCode;
  final String fullName;
  final String? designationTitle;

  factory EmployeeSummary.fromJson(Map<String, dynamic> j) => EmployeeSummary(
        id: j['id'] as String,
        employeeCode: j['employeeCode'] as String? ?? '',
        fullName: j['fullName'] as String? ?? '',
        designationTitle: j['designationTitle'] as String?,
      );
}

class EmployeeReporting {
  EmployeeReporting({
    required this.employeeId,
    required this.administrativeManagers,
    required this.functionalManagers,
    required this.hrManagers,
    required this.departmentHeads,
    required this.branchHeads,
  });

  final String employeeId;
  final List<EmployeeSummary> administrativeManagers;
  final List<EmployeeSummary> functionalManagers;
  final List<EmployeeSummary> hrManagers;
  final List<EmployeeSummary> departmentHeads;
  final List<EmployeeSummary> branchHeads;

  factory EmployeeReporting.fromJson(Map<String, dynamic> j) {
    List<EmployeeSummary> list(String key) => (j[key] as List? ?? [])
        .map((item) => EmployeeSummary.fromJson(item as Map<String, dynamic>))
        .toList();

    return EmployeeReporting(
      employeeId: j['employeeId'] as String,
      administrativeManagers: list('administrativeManagers'),
      functionalManagers: list('functionalManagers'),
      hrManagers: list('hrManagers'),
      departmentHeads: list('departmentHeads'),
      branchHeads: list('branchHeads'),
    );
  }
}
