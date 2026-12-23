# Chadalawada EM School – Parent Connect App

Official Android application (built with **Flutter & Dart**, Material Design 3) for **Chadalawada EM School**.

- **Official School WhatsApp:** `+91 7075387543`
- **Target Platform:** Android 7.0+ (`minSdk 24`, `targetSdk 35`)

## Key Features
1. **Phone OTP Login & Role-Based Access** — Simple passwordless login for Parents, plus restricted Teacher/Staff login for Student Admissions. Securely persisted session (`flutter_secure_storage`) and logout.
2. **Home Dashboard** — Direct landing after login with welcome banner and prominently highlighted **Apply Leave**, **Submit Complaint**, **Contact School**, and **My Applications** options.
3. **Apply Leave** — Dropdown classes (Nursery, LKG, UKG, Class 1–10), auto-calculated leave days, confirmation preview screen, and WhatsApp Click-to-Chat launch (`https://wa.me/917075387543?text=...`) with exact message formatting, URL encoding, browser fallback, and clipboard copy backup.
4. **Submit Complaint** — All 10 official complaint categories, auto-populated submission date & mobile number, confirmation preview screen, and WhatsApp Click-to-Chat integration.
5. **My Applications** — Honest record list with zero fake backend statuses (`Synced` / `On Device`, plus real `backendStatus` only when supplied by the school backend).
6. **Contact School** — Official WhatsApp chat button, Call School dialer button, configurable address & website (`lib/config/school_config.dart`).
7. **Student Admission Form (Teacher/Admin Only)**
   - Camera & Gallery student photograph capture with orientation fix, resize, and compression.
   - Complete personal, parent/guardian, previous school, documents checklist, and auto-captured teacher info fields.
   - Optional Aadhaar field with explicit parent consent checkbox and masked display on the dashboard.
   - Official A4 PDF generator (`pdf` + `printing`) featuring school logo, top-right student photo, Sections 1–6, exact declaration, signature lines, and office-use-only box.
   - Automatic save to Android `Downloads/ChadalawadaEMSchool/` via native Kotlin `MediaStore` MethodChannel (no manual folder picker).
   - **Open PDF**, **Share PDF**, **Print PDF**, and retry without losing entered details on error.
8. **Admission Records Dashboard (Teacher/Admin Only)** — Search by student name/application number/father name, filter by class & academic year, edit records, download/re-generate/share/print PDF copies.

## Configuration
- Update school address, phone, website, and academic years in [`lib/config/school_config.dart`](lib/config/school_config.dart).
- Follow [`FIREBASE_SETUP.md`](FIREBASE_SETUP.md) to enable live Firebase Phone OTP, Cloud Firestore, and Firebase Storage.
- Follow [`ANDROID_BUILD_AND_INSTALL.md`](ANDROID_BUILD_AND_INSTALL.md) to compile, test, and install the APK.

## Dual-Mode Behavior
- **Live Firebase Mode** (when `android/app/google-services.json` is added): Real SMS OTP, Firestore sync, and Firebase Storage uploads.
- **Local Setup / Demo Mode** (before Firebase is added): Clearly labeled banner on screen, Demo OTP `123456`, Demo Teacher `9000000001`, Demo Admin `9000000002`, local device storage only.

## Project Structure
```
lib/
├── config/school_config.dart
├── models/
│   ├── admission_record.dart
│   ├── complaint_record.dart
│   ├── leave_application.dart
│   └── user_session.dart
├── screens/
│   ├── admission/
│   │   ├── admission_dashboard_screen.dart
│   │   ├── admission_form_screen.dart
│   │   ├── admission_preview_screen.dart
│   │   └── admission_success_screen.dart
│   ├── apply_leave_screen.dart
│   ├── complaint_screen.dart
│   ├── contact_school_screen.dart
│   ├── home_screen.dart
│   ├── login_screen.dart
│   ├── main_shell.dart
│   └── my_applications_screen.dart
├── services/
│   ├── auth_service.dart
│   ├── downloads_service.dart
│   ├── firebase_bootstrap_service.dart
│   ├── image_service.dart
│   ├── pdf_service.dart
│   ├── repository_service.dart
│   └── whatsapp_service.dart
├── theme/app_theme.dart
├── utils/validators.dart
├── widgets/
│   ├── common_widgets.dart
│   └── school_logo.dart
└── main.dart
android/app/src/main/
├── AndroidManifest.xml
├── kotlin/com/chadalawada/parentconnect/MainActivity.kt
└── res/
test/
├── app_logic_test.dart
└── pdf_service_test.dart
```
