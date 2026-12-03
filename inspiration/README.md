# c2eHRMS premium UI inspiration

The five PNGs in this folder are the visual directions used for the current
Flutter update. The attendance reference is the master direction:

- deep navy header with gold accent
- clean white cards with restrained shadows
- cobalt primary actions and green verification states
- English labels and API-backed values only
- live office radius map with OpenStreetMap attribution

The app does not invent office coordinates. Attendance requires
`HRMS_OFFICE_LATITUDE`, `HRMS_OFFICE_LONGITUDE`, and optionally
`HRMS_OFFICE_RADIUS_METERS` at build/run time. Check-out remains disabled until
five minutes after a successful check-in.
