---
name: precision-office-attendance-location
description: Implement privacy-aware, high-accuracy office attendance location capture in Flutter with a configured geofence, real backend coordinates and offline retry.
---

# Precision Office Attendance Location

Use this skill for attendance check-in location work in the c2eHRMS Flutter
app. The flow must capture a real GPS point at the time of the employee action,
validate it locally, and preserve the existing HRMS.API attendance contract.

## Required invariants

- Never invent office coordinates. Require configured latitude/longitude.
- Use high-accuracy readings and reject a fix whose reported accuracy exceeds
  the configured maximum (default 30m).
- Validate distance from the configured office pin before allowing check-in;
  default geofence radius is 30m and must remain configurable.
- Send the verified latitude/longitude through the existing check-in endpoint.
- If the request fails because the network is unavailable, encrypt a bounded
  pending record locally and retry when the attendance screen opens again.
- Do not add background route tracking unless the user explicitly requests it,
  consent, retention and backend contracts are defined.

## Configuration

Use dart-defines in each deployment:

`HRMS_OFFICE_LATITUDE`, `HRMS_OFFICE_LONGITUDE`,
`HRMS_OFFICE_RADIUS_METERS`, `HRMS_LOCATION_ACCURACY_MAX_METERS` and
`HRMS_LOCATION_SAMPLE_COUNT`.

## Verification

Test permission denied, location services off, poor accuracy, outside
geofence, inside geofence, offline queueing and retry. Report device GPS and
physical-office verification separately from static analysis or widget tests.
