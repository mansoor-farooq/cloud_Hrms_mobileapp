# c2eHRMS page plan

The generated screens are the visual plan before final UI implementation.
Every value shown in the product must come from the connected API or a clearly
derived local state; sample numbers in the inspiration images are visual-only.

| Page | Main UI | Connected data / action |
| --- | --- | --- |
| 1. Sign in | Email, password, validation, secure access state | `POST /api/v1/auth/login`; token and expiry saved securely |
| 2. Home | Greeting, attendance state, quick actions, notification badge, bottom navigation | Attendance summary, notification count, and navigation to existing modules |
| 3. Attendance | Live map, office marker, 30m geofence, device marker, GPS accuracy, check-in/out, history | `GET /attendance-logs`, `POST /attendance-logs/check-in`, `POST /attendance-logs/check-out`; real device GPS |
| 4. Leave list | Balance cards, filters, request cards, statuses, Apply leave CTA | `GET /leave-applications`, `GET /leave-balances/{employeeId}/{leaveTypeId}` |
| 5. Apply leave | Leave type, balance, dates, half-day, reason, submit state | `GET /leave-types`, `POST /leave-applications` |
| 6. Expense claims | Category, amount, date, description, claim status, New claim CTA | `GET /expense-claims/search`, `GET /expense-categories`, `POST /expense-claims` |
| 7. Payroll and notifications | Payslip breakdown, monthly status, notification inbox and unread state | `GET /payroll/payslips`, `/notifications/inbox/{employeeId}`, `/notifications/unread-count/{employeeId}` |
| 8. Profile | Employee identity, work contact, status, secure session, sign out | `GET /employees/{employeeId}` and secure local session state |

Attendance is the highest-risk flow: the app must not approve a check-in unless
the office coordinates are configured, the live GPS fix meets the accuracy
threshold, and the device is inside the configured radius. Check-out remains
disabled until the minimum five-minute window after check-in is complete.

## Swagger GET integrations added

- Calendar month events: `GET /calendar-view/month`
- Upcoming employee calendar: `GET /calendar-view/upcoming`
- Holiday calendar: `GET /calendar/holidays`
- Employee roster shift: `GET /calendar/rosters/employee-shift`
- Reporting lines on Profile: `GET /employees/{employeeId}/reporting`
- Leave detail: `GET /leave-applications/{id}`
- Expense detail: `GET /expense-claims/detail/{id}`
- Payslip detail: `GET /payroll/payslips/{id}`

The live Swagger contract does not currently expose `GET /leave-types` or
`GET /expense-categories`. The app therefore does not invent catalog values.
Expense forms can discover categories from the employee's real claim history;
the backend should add the two catalog GET endpoints for a complete new-form
experience.
