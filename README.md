# QR Attendance System

An offline Flutter mobile application for employee attendance using QR codes.

## Development Workflow

The application is being built in this order so each step produces the data needed by the next step:

## Folder Structure

```text
lib/
  core/
    constants/       App-wide constants and storage keys
    database/        SQLite setup and database helpers
    theme/           App theme and shared visual tokens
    utils/            Formatting and small cross-feature utilities
  features/
    employee/
      data/
        models/      Employee profile models
        repositories/Local employee profile persistence
      presentation/
        screens/     Registration and employee QR screens
        widgets/     Employee-specific widgets
    admin/
      data/
        models/      Attendance models
        repositories/Local attendance persistence and export
      presentation/
        screens/     Dashboard, scanner, history, and export screens
        widgets/     Admin-specific widgets
  shared/
    widgets/         Reusable widgets shared by both roles
```

1. Flutter project setup. **Complete**
2. Employee registration. **Complete**
3. Save employee data locally. **Complete** with `shared_preferences`
4. Generate the employee QR code. **Complete** with `qr_flutter`
5. Admin QR scanner. **Next** with `mobile_scanner`
6. Scan and read employee data. **Next**, using the JSON QR payload
7. Save attendance in SQLite. **Complete** with `sqflite`
8. Attendance history. **Complete**
9. Prevent duplicate attendance. **Complete** with a database check and unique constraint
10. Export to Excel. **Complete** with optional Android sharing

The next implementation step is the Admin QR Scanner. It will decode the employee JSON payload, display the employee details, create the current date/time attendance record, and send it through the existing duplicate-protected SQLite helper.

## Local-Only Design

The application intentionally has no Firebase or network backend. Employee profile data is stored locally with `shared_preferences`, while attendance records are stored in SQLite with `sqflite`. The QR code carries the employee profile payload needed by the admin scanner.

## Dependency Roles

- `mobile_scanner`: scan employee QR codes on the admin device.
- `qr_flutter`: render the employee QR code.
- `shared_preferences`: store the one-time employee profile locally.
- `sqflite` and `path`: store and locate the local attendance database.
- `excel`: create `.xlsx` attendance exports.
- `path_provider`: save generated Excel files on the device.
- `share_plus`: open the Android share sheet for exported reports.
- `intl`: format dates and times consistently.

## Setup

From the project root:

```bash
flutter pub get
flutter analyze
```

The Admin QR Scanner is the next pending feature in the workflow above.
