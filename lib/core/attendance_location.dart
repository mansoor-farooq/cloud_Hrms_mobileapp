import 'dart:async';

import 'package:geolocator/geolocator.dart';

import 'constants.dart';

class AttendanceLocation {
  const AttendanceLocation({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.capturedAt,
    required this.distanceFromOfficeMeters,
  });

  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final DateTime capturedAt;
  final double distanceFromOfficeMeters;
}

class AttendanceLocationException implements Exception {
  const AttendanceLocationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AttendanceLocationService {
  Future<AttendanceLocation> captureVerifiedLocation() async {
    final officeLat = ApiConfig.officeLatitudeValue;
    final officeLng = ApiConfig.officeLongitudeValue;
    if (officeLat == null || officeLng == null) {
      throw const AttendanceLocationException(
        'The office GPS pin is not configured. An administrator must set HRMS_OFFICE_LATITUDE and HRMS_OFFICE_LONGITUDE.',
      );
    }
    if (officeLat < -90 ||
        officeLat > 90 ||
        officeLng < -180 ||
        officeLng > 180) {
      throw const AttendanceLocationException(
          'The office GPS pin is invalid. Check the latitude and longitude values.');
    }
    final current = await captureCurrentLocation();
    final distance = Geolocator.distanceBetween(
      officeLat,
      officeLng,
      current.latitude,
      current.longitude,
    );
    if (distance > ApiConfig.officeRadiusMeters) {
      throw AttendanceLocationException(
        'You are ${distance.toStringAsFixed(0)}m from the office geofence. Attendance is allowed only within ${ApiConfig.officeRadiusMeters.toStringAsFixed(0)}m.',
      );
    }
    return AttendanceLocation(
      latitude: current.latitude,
      longitude: current.longitude,
      accuracyMeters: current.accuracyMeters,
      capturedAt: current.capturedAt,
      distanceFromOfficeMeters: distance,
    );
  }

  /// Captures a real device fix for the map preview without approving attendance.
  /// Check-in still must use [captureVerifiedLocation] so the geofence cannot be
  /// bypassed by the preview state.
  Future<AttendanceLocation> captureCurrentLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const AttendanceLocationException(
          'Turn on location services and try again.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw const AttendanceLocationException(
          'Location permission is required for the live map and attendance.');
    }

    final readings = <Position>[];
    const settings = LocationSettings(
      accuracy: LocationAccuracy.bestForNavigation,
      distanceFilter: 0,
      timeLimit: Duration(seconds: 8),
    );
    for (var i = 0; i < ApiConfig.gpsSampleCount; i++) {
      try {
        final reading =
            await Geolocator.getCurrentPosition(locationSettings: settings);
        if (reading.accuracy > 0) readings.add(reading);
        if (reading.accuracy > 0 && reading.accuracy <= 10) break;
      } on TimeoutException {
        // A later sample can still be useful when the first GPS fix is slow.
      }
      if (i + 1 < ApiConfig.gpsSampleCount) {
        await Future<void>.delayed(const Duration(milliseconds: 350));
      }
    }
    if (readings.isEmpty) {
      throw const AttendanceLocationException(
          'A GPS fix was not available. Move to an open area and try again.');
    }

    readings.sort((a, b) => a.accuracy.compareTo(b.accuracy));
    final best = readings.first;
    if (best.accuracy > ApiConfig.maximumGpsAccuracyMeters) {
      throw AttendanceLocationException(
        'GPS accuracy is ${best.accuracy.toStringAsFixed(0)}m. Try again until accuracy is ${ApiConfig.maximumGpsAccuracyMeters.toStringAsFixed(0)}m or better.',
      );
    }
    return AttendanceLocation(
      latitude: best.latitude,
      longitude: best.longitude,
      accuracyMeters: best.accuracy,
      capturedAt: best.timestamp,
      distanceFromOfficeMeters: double.nan,
    );
  }
}
