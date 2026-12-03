# c2eHRMS Mobile (Flutter)

Employee self-service app: Login, Attendance check-in/out, Leave (balance +
apply + history), Expense claims (submit + history), Payslips, Profile,
Notifications. Talks directly to your existing `HRMS.API` — no backend
changes made or required for this to run.

## Setup (first time)

The repository includes native `android/` and `ios/` shells, portrait
orientation defaults, location permissions, and the premium light design
system. From the project root run:

```bash
flutter pub get
```

## Before you run it

1. **API URL** — the supplied deployment is configured by default:
   `http://97.74.93.241:9072/api/v1`.
   For staging/production, override it without editing source:
   ```bash
   flutter run --dart-define=HRMS_API_BASE_URL=https://your-host/api/v1
   ```
   The phone/emulator must be able to reach the host. Android cleartext and
   iOS ATS exceptions are enabled because the supplied deployment is HTTP;
   move the deployment to HTTPS before release hardening.

   For exact office attendance geofencing, also provide the real office pin:
   ```bash
   flutter run \
     --dart-define=HRMS_OFFICE_LATITUDE=<office-latitude> \
     --dart-define=HRMS_OFFICE_LONGITUDE=<office-longitude> \
     --dart-define=HRMS_OFFICE_RADIUS_METERS=30 \
     --dart-define=HRMS_LOCATION_ACCURACY_MAX_METERS=30
   ```
   The app captures multiple high-accuracy GPS readings, rejects poor fixes,
   rejects points outside the configured radius, and sends the verified
   latitude/longitude to `/attendance-logs/check-in`. Without the office pin,
   check-in is blocked instead of approving an unverified location.

2. **Android location permission** — already included in
   `android/app/src/main/AndroidManifest.xml`. The app requests location when
   the employee taps Locate me or Check In. Check-in is blocked if permission
   is declined because an attendance record without a verified location would
   be unsafe.

3. **iOS location permission** — already included in `ios/Runner/Info.plist`.

4. Run: `flutter run`

The app locks to portrait on both platforms and uses a vector-painted c2eHRMS
mark, premium navy/ivory/gold surfaces, lightweight entrance motion and
accessible touch targets. If the network fails after a valid GPS capture, the
verified check-in is encrypted locally and retried when the attendance screen
opens again. Continuous background route tracking is intentionally not enabled;
that needs explicit employee consent, retention rules and a backend contract.

## Known gaps in the current HRMS.API (not fixable from the mobile app alone)

These were found while mapping the app to your real API endpoints. Two of
them have since been closed (see "Server-side additions" below); the rest
still apply:

- **No receipt-photo upload endpoint.** `POST /expense-claims/{id}/receipts`
  only accepts an already-hosted file's URL string
  (`UploadExpenseReceiptRequest(string FileUrl)`) — there's no endpoint in
  HRMS.API today that accepts a binary image upload and returns a URL. The
  mobile app's expense form therefore only submits the claim's data fields
  (category/amount/date/description), not a receipt photo, until such an
  upload endpoint exists.
- **No payslip PDF generation wired up yet.** `GET /payroll/payslips/{id}/export`
  returns `{ id, pdfUrl }` but `pdfUrl` has no real rendering pipeline behind
  it server-side yet, so it comes back empty — the app shows the salary
  breakdown instead and only offers a download button once a real URL exists.
- **No refresh-token flow.** `AuthController` only has `login` and
  `refresh-claims` (re-issues a token for permission changes, not an expired
  one) — when the JWT's `ExpiresAt` passes, the app simply asks the user to
  log in again. A real refresh-token endpoint would let the app do this
  silently instead.
- **No "my profile" endpoint** — the app calls the general
  `GET /employees/{id}` using the `employee_id` claim from your own JWT after
  login, which works, but it's the same admin-style endpoint, not a
  dedicated "me" route.

None of these block the app from running — they're just the places where a
small, additive change to `HRMS.API` later would make the mobile experience
smoother.

## Server-side additions required on the supplied deployment

The mobile forms need two small, read-only endpoints so the employee does not
need to type/paste a GUID for Leave Type or Expense Category:

- `GET /api/v1/leave-types` (policy `Leave.Application.View`) — expected to
  return the caller's company's Leave Types (`Id`, `Name`, `IsPaid`, ...).
- `GET /api/v1/expense-categories` (policy `Expense.Claim.View`) — expected to
  return all Expense Categories (`Id`, `Name`, ...).

The supplied Swagger deployment was rechecked on 2026-12-03 and returned 404
for both routes. Until the backend publishes them, Apply Leave cannot load a
safe leave-type dropdown and New Expense Claim can only discover categories
from the employee's existing claims. The app shows a clear retry/error state
instead of inventing local catalog data.

## Architecture

- `lib/core/api_client.dart` — one shared `Dio` instance, attaches the JWT
  to every request automatically from secure storage.
- `lib/core/auth_state.dart` — session state (login/logout, decodes
  `employee_id`/`company_id` out of the JWT locally since the login response
  itself only returns the token + expiry).
- `lib/core/hrms_api.dart` — one method per API endpoint used.
- `lib/core/models/models.dart` — plain Dart classes mirroring the server's
  DTOs (hand-written, no code generation step required).
- `lib/features/*` — one folder per module (attendance/leave/expense/
  payslip/profile/notifications), each a self-contained screen (or two).
