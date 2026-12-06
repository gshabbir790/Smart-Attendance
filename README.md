# Smart Attendance – School Edition

Flutter Android application (ARM64) for student records, daily attendance, subject/period attendance, tests, results, fee tracking and reports.

## Included workflows
- Daily attendance with compact photo cards and Present / Absent / Leave actions.
- Leave reason list includes **Application submitted**.
- Subject-wise attendance with a saved period number per subject; use the edit control to change it later.
- Student creation, editing, deletion with confirmation, and Excel (`.xlsx`) import.
- Manual photo upload for students whose Excel row has no photo.
- Fee paid / pending status and fee collection report.
- Class-wise daily attendance reports, subject/period attendance reports, subject-filtered results and class-wise fee reports.
- Offline local storage with JSON backup / restore.
- English-only interface; system, light and dark themes.
- ARM64 APK build through GitHub Actions.

## Excel import columns
The first worksheet must contain a header row. Recognized columns include:
- `Roll`, `Roll No`, `Roll Number`
- `Name`, `Student Name`
- `Father`, `Father Name`
- `Enrollment`, `Enrollment No`
- `Group`, `Class`, `Section`
- `Subjects` (comma-separated subject codes such as `ENG, URD, GEO`)
- `Phone`, `Mobile`

Roll number and student name are required. Existing roll numbers are skipped. After importing, open a student record and choose **Add / Change Photo** to attach a picture manually.

## Build ARM64 APK
1. Upload the complete `attendance` folder contents to the GitHub repository (including hidden `.github` and `ci`).
2. Open **Actions** and run **Build Smart Attendance APK** or push to `main`.
3. Download `Smart-Attendance-APK` from the workflow artifacts.

The build workflow generates a signed ARM64 release APK. Flutter dependencies are restored by `flutter pub get`.

## Data notes
Student and attendance data are stored locally on the device. Create a backup before uninstalling the app or moving to another phone. Excel import adds new records and skips duplicate roll numbers; it does not overwrite existing students.
