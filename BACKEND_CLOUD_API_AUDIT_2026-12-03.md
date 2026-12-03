# c2eHRMS Mobile — Backend/Cloud API Audit

**Audit date:** 2026-12-03 (Asia/Karachi)  
**Client:** Flutter `c2eHRMS` mobile app  
**API base audited:** `http://97.74.93.241:9072/api/v1`  
**Scope:** mobile API contract, authenticated read-only smoke checks, and the failures visible in the mobile UI.

## Executive result

Login is working for the tested employee account. The JWT contains `employee_id` and `company_id`, so the previous “login is not linked to an employee profile” problem is not present for this account. The mobile app saves the JWT in secure storage and sends it as `Authorization: Bearer ...` on subsequent calls.

The current Apply Leave failure is a real backend contract gap, not a Flutter rendering bug:

1. `GET /api/v1/leave-types` is not published in Swagger and returns **404**.
2. `GET /api/v1/expense-categories` is not published in Swagger and returns **404**.
3. The employee token has no permission for several screens, so those routes return **403**.
4. `GET /api/v1/notifications/inbox/{employeeId}` is present in Swagger but returns **404** on the live deployment, while the unread-count route returns **200**. This needs backend route/data-semantics investigation.
5. Attendance is intentionally locked in the mobile build until the real office latitude/longitude is supplied. Empty office GPS configuration is a deployment configuration gap, not a successful GPS verification.

## Live evidence collected

Only login and GET requests were executed. No check-in, check-out, leave submission, expense submission, notification mutation, or approval endpoint was called because those change production data.

| Area | Request | Live result | Meaning |
|---|---|---:|---|
| Auth | `POST /auth/login` | **200** | Credentials and login contract work. `accessToken` and `expiresAt` returned. |
| Auth claims | JWT payload | **Present** | `employee_id`, `company_id`, `sub`, `permissions`, `exp`, `iss`, `aud` are present. |
| Reporting | `GET /employees/{employeeId}/reporting` | **200** | Employee claim is accepted by this endpoint. |
| Attendance history | `GET /attendance-logs?employeeId=...&pageSize=1` | **200** | Response envelope is valid; 59 records were reported in `totalCount`. |
| Leave history | `GET /leave-applications?employeeId=...&pageSize=1` | **200** | Response envelope is valid; 1 record was reported. |
| Leave balance | `GET /leave-balances/{employeeId}/{leaveTypeId}` | **200** | Existing leave type balance endpoint works. |
| Notification count | `GET /notifications/unread-count/{employeeId}` | **200** | JSON scalar `0` returned. |
| Employee profile | `GET /employees/{employeeId}` | **403** | Route exists, but this employee role is not authorized for it. |
| Expense history | `GET /expense-claims/search?employeeId=...` | **403** | Expense view permission is missing or not assigned to this role. |
| Payslips | `GET /payroll/payslips?employeeId=...` | **403** | Payslip view permission is missing or not assigned to this role. |
| Calendar upcoming | `GET /calendar-view/upcoming?employeeId=...&withinDays=30` | **403** | Calendar permission is missing or not assigned to this role. |
| Holiday calendar | `GET /calendar/holidays?...` | **403** | Holiday/calendar permission is missing or not assigned to this role. |
| Employee shift | `GET /calendar/rosters/employee-shift?...` | **403** | Roster/shift permission is missing or not assigned to this role. |
| Calendar month | `GET /calendar-view/month?year=2026&month=12` | **403** | Calendar month permission is missing or not assigned to this role. |
| Notification inbox | `GET /notifications/inbox/{employeeId}?pageSize=1` | **404** | Swagger route exists, but live route or empty-data behavior is broken. |
| Leave catalog | `GET /leave-types` | **404** | Route is absent from live Swagger/deployment. |
| Expense catalog | `GET /expense-categories` | **404** | Route is absent from live Swagger/deployment. |

The tested employee token currently includes permissions such as:

`Leave.Application.View`, `Leave.Application.Create`, `Attendance.Log.View`, `Attendance.Log.Edit`, `Attendance.Regularization.View`, `Attendance.Regularization.Create`, `Notification.Notification.View`, and dashboard/loan permissions.

It does not include an effective permission for employee profile, expense claims, payslips, calendar/holidays, or roster/shift reads. Verify the exact policy names in the backend attributes before adding them to the role.

## Required Cloud/backend changes

### P0 — unblock the forms

#### 1. Publish the leave-type catalog

Add:

```http
GET /api/v1/leave-types
Authorization: Bearer <jwt>
```

Required behavior:

- Return HTTP `200` for an authorized employee, including an empty JSON array when the company has no active types.
- Scope results to the employee’s `company_id`; never return another company’s leave types.
- Return at least `id`, `name`, and `isPaid`.
- Enforce the backend’s leave-application view policy.
- Add the route to Swagger so the mobile contract is discoverable.

Example response shape:

```json
[
  { "id": "<uuid>", "name": "Annual Leave", "isPaid": true }
]
```

#### 2. Publish the expense-category catalog

Add:

```http
GET /api/v1/expense-categories
Authorization: Bearer <jwt>
```

Required behavior:

- Return HTTP `200` for an authorized employee, including `[]` when no active categories exist.
- Scope categories to the employee’s company or to the system catalog according to the HRMS rule.
- Return at least `id` and `name`.
- Enforce the same permission used by `POST /expense-claims` / expense view.
- Add the route to Swagger.

### P0 — fix role authorization

For the employee role used by the mobile app, grant the minimum read/create policies required by the product, or expose dedicated employee-safe “my” routes:

- Employee self profile: `GET /employees/{id}` or preferably `GET /employees/me`.
- Expense claim view/create: `GET /expense-claims/search`, `POST /expense-claims`.
- Payroll self-service: `GET /payroll/payslips` and payslip detail/export if enabled.
- Calendar: month, upcoming events, holidays, and employee shift.
- Notification inbox: view permission already appears in the token, so investigate route behavior separately.

Do not solve this by giving the employee an admin/super-admin role. Add narrow employee self-service policies and keep company/employee ownership checks server-side.

### P0 — fix notifications inbox semantics

The live deployment returns `404` for the inbox route even though Swagger advertises it and unread count returns `200`.

Backend acceptance behavior:

```http
GET /api/v1/notifications/inbox/{employeeId}?pageSize=100
```

- Authorized employee with no notifications: `200` and a valid empty page, not `404`.
- Authorized employee with notifications: `200` with the same paged envelope used by Swagger.
- Unknown employee: use the API’s documented not-found behavior, but do not use 404 for a valid employee with zero rows.
- Confirm the deployed route/controller version matches the Swagger document.

Expected empty envelope:

```json
{
  "items": [],
  "totalCount": 0,
  "pageNumber": 1,
  "pageSize": 100,
  "totalPages": 0
}
```

### P1 — configure attendance correctly

The mobile build currently has empty values for:

- `HRMS_OFFICE_LATITUDE`
- `HRMS_OFFICE_LONGITUDE`

Therefore the app correctly keeps Check In disabled and shows “office GPS pin is not configured”. Cloud must provide the real office pin and approved radius through a secure release configuration, or preferably expose an authenticated company-office/geofence configuration endpoint.

Required backend/device rule:

- Server must validate the submitted latitude/longitude and employee/company geofence; client-side distance is only a UI pre-check.
- Store capture accuracy, latitude, longitude, source, and timestamp with the attendance record.
- Reject stale/low-accuracy or out-of-radius check-ins with a clear 4xx validation response.
- Confirm the approved radius (currently mobile default is 30m) with the business owner.

### P1 — move the API to HTTPS

The supplied deployment is plain HTTP. It is allowed in the current development shells, but it is not suitable for production credentials or JWT traffic. Provide an HTTPS URL and update the app’s `HRMS_API_BASE_URL` release value. Do not ship production login over cleartext HTTP.

### P2 — session renewal

The current login response returns an access token and expiry only. The mobile app securely persists the token and restores it while it is valid. Once it expires, the user must log in again.

If silent sessions are required, add a refresh-token contract with rotation/revocation. The mobile app should not invent or refresh an expired access token locally.

## Contract checks for write flows

These writes were not executed against production during this audit. Swagger confirms these request fields:

### Check in

```json
{
  "employeeId": "<uuid>",
  "deviceId": "<optional-or-required-by-policy>",
  "latitude": 0.0,
  "longitude": 0.0,
  "source": "MobileApp"
}
```

Route: `POST /api/v1/attendance-logs/check-in`  
The mobile app sends `employeeId`, `latitude`, `longitude`, and `source`. Decide whether `deviceId` is mandatory; if it is mandatory, publish that requirement and return a useful validation error.

### Check out

```json
{ "employeeId": "<uuid>" }
```

Route: `POST /api/v1/attendance-logs/check-out`

### Apply leave

```json
{
  "employeeId": "<uuid>",
  "leaveTypeId": "<uuid>",
  "fromDate": "YYYY-MM-DD",
  "toDate": "YYYY-MM-DD",
  "reason": "optional",
  "isHalfDay": false
}
```

Route: `POST /api/v1/leave-applications`

### Submit expense claim

```json
{
  "employeeId": "<uuid>",
  "expenseCategoryId": "<uuid>",
  "amount": 0.0,
  "expenseDate": "YYYY-MM-DD",
  "description": "optional"
}
```

Route: `POST /api/v1/expense-claims`

The current API has no binary receipt-upload endpoint. The advertised receipt route accepts a hosted `fileUrl`; if mobile receipt photos are required, Cloud must provide an authenticated multipart upload flow and a storage policy.

## Acceptance checklist for Cloud

Cloud should mark this handoff complete only after all checks pass with the same employee role:

- [ ] `GET /swagger/v1/swagger.json` contains `/leave-types` and `/expense-categories`.
- [ ] Leave types returns `200`, company-scoped list, and `[]` when empty.
- [ ] Expense categories returns `200`, company-scoped list, and `[]` when empty.
- [ ] Profile self-read returns `200` or a dedicated `/employees/me` returns `200`.
- [ ] Expense list returns `200` for the employee role.
- [ ] Payslip list returns `200` for the employee role.
- [ ] Calendar month/upcoming, holidays, and employee shift return `200` for the employee role.
- [ ] Notification inbox returns a `200` empty page when there are no notifications.
- [ ] JWT contains `employee_id` for every employee account, not just the tested account.
- [ ] Backend validates employee/company ownership from the JWT and request values.
- [ ] Attendance geofence coordinates/radius are configured server-side and tested with an in-radius and out-of-radius device.
- [ ] HTTPS endpoint is available and the mobile release points to it.
- [ ] Controlled staging tests cover duplicate check-in, check-out before check-in, expired JWT, missing permission, invalid employee ID, out-of-radius GPS, and retry after timeout.

## Mobile-side status

The Flutter client already has:

- one shared Dio client that attaches the secure JWT to API requests;
- secure token persistence and cold-start restore while `expiresAt` is valid;
- local decoding of `employee_id` and `company_id` claims;
- paged parsing for attendance, leave, expenses, payslips, and notifications;
- readable English errors instead of null-check crashes;
- local attendance retry queue for a valid captured GPS check-in when the network fails.

The mobile app cannot create the missing catalog routes, grant backend permissions, repair a deployed controller route, or configure the authoritative office geofence. Those items belong to Cloud/backend.

