/// Point this at your real HRMS.API deployment before building.
/// Example (IIS site): "https://hrms-api.yourcompany.local/api/v1"
/// Keep the "/api/v1" suffix — every endpoint in this app assumes it (see
/// AuthController/AttendanceController/etc. route prefixes on the server).
class ApiConfig {
  /// Override for staging/production without editing source:
  /// `flutter run --dart-define=HRMS_API_BASE_URL=https://.../api/v1`.
  /// The supplied deployment is currently HTTP, so Android/iOS native
  /// transport exceptions are configured in the generated platform shells.
  static const String baseUrl = String.fromEnvironment(
    'HRMS_API_BASE_URL',
    defaultValue: 'http://97.74.93.241:9072/api/v1',
  );

  /// Configure these with dart-defines for the real office pin. They are
  /// intentionally empty by default so attendance cannot be falsely approved
  /// against a guessed location.
  static const String officeLatitude = String.fromEnvironment(
    'HRMS_OFFICE_LATITUDE',
    defaultValue: '',
  );
  static const String officeLongitude = String.fromEnvironment(
    'HRMS_OFFICE_LONGITUDE',
    defaultValue: '',
  );
  static const String officeRadius = String.fromEnvironment(
    'HRMS_OFFICE_RADIUS_METERS',
    defaultValue: '30',
  );
  static const String maximumGpsAccuracy = String.fromEnvironment(
    'HRMS_LOCATION_ACCURACY_MAX_METERS',
    defaultValue: '30',
  );
  static const int gpsSampleCount = int.fromEnvironment(
    'HRMS_LOCATION_SAMPLE_COUNT',
    defaultValue: 3,
  );

  static double? get officeLatitudeValue => double.tryParse(officeLatitude);
  static double? get officeLongitudeValue => double.tryParse(officeLongitude);
  static double get officeRadiusMeters => double.tryParse(officeRadius) ?? 30;
  static double get maximumGpsAccuracyMeters =>
      double.tryParse(maximumGpsAccuracy) ?? 30;
}
