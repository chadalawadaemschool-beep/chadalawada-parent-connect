# Android Build & Installation Instructions

## Fastest Option: Build Universal APK in the Cloud (Zero Local Installs)
A ready-to-run GitHub Actions workflow is included at [`.github/workflows/build-universal-apk.yml`](.github/workflows/build-universal-apk.yml).

1. Create a new (public or private) repository on [github.com](https://github.com/new).
2. Upload or push everything inside `d:\School Application` (make sure the `.github` folder is included!).
3. Open the repository → **Actions** tab → click **Build Universal Android APK** (it runs automatically on push to `main`/`master`, or click **Run workflow**).
4. Once finished (~4–6 minutes), download **`Chadalawada-EM-School-Parent-Connect-Universal-APK`** from the **Artifacts** section and extract `Chadalawada-EM-School-Parent-Connect-Universal.apk` (works on `armeabi-v7a`, `arm64-v8a`, and `x86_64` Android phones).

> **Optional Firebase secret:** When you are ready to build with live Firebase OTP & Firestore, add your `google-services.json` content as a GitHub Repository Secret named `GOOGLE_SERVICES_JSON` (Settings → Secrets and variables → Actions). The workflow detects and injects it automatically.

---

## Local Option: Build on Your PC (Prerequisites)
1. **Flutter SDK** (3.19 or newer): https://docs.flutter.dev/get-started/install/windows
2. **Android Studio** (includes Android SDK API 35, JDK 17, and Android Emulator): https://developer.android.com/studio
3. Add Flutter's `bin` folder to your Windows `PATH` and verify:
   ```powershell
   flutter doctor
   ```

## Step 1: Initialize Missing Platform Boilerplate (One-Time)
Because Flutter SDK was not installed when the source project was scaffolded, run `flutter create` **without overwriting** our custom `lib/`, `android/app/src/main/AndroidManifest.xml`, `MainActivity.kt`, or `pubspec.yaml` to populate launcher icons and `gradlew.bat`:

```powershell
cd "d:\School Application"
flutter create --platforms=android --org com.chadalawada --project-name chadalawada_parent_connect .
```

> **Check after running `flutter create`:** Confirm `android/app/src/main/AndroidManifest.xml`, `android/app/src/main/kotlin/com/chadalawada/parentconnect/MainActivity.kt`, and `lib/main.dart` remain intact (use `git status` or compare if initialized with git).

## Step 2: Fetch Dependencies & Run Automated Tests
```powershell
flutter pub get
flutter analyze
flutter test
```

## Step 3: Build Android APK
### Debug APK (for quick testing on any Android phone)
```powershell
flutter build apk --debug
```
Output: `build\app\outputs\flutter-apk\app-debug.apk`

### Release APK (for sharing with parents & teachers)
1. Generate a signing keystore (one-time, keep safe!):
   ```powershell
   keytool -genkey -v -keystore android\upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. Build the release APK:
   ```powershell
   flutter build apk --release
   ```
   *(For Google Play Store upload, use `flutter build appbundle --release`.)*
3. Output: `build\app\outputs\flutter-apk\app-release.apk`

## Step 4: Install on an Android Phone
- **Via USB (ADB):**
  ```powershell
  flutter install
  ```
- **Direct APK Install:** Copy `app-release.apk` to the phone, tap it, allow "Install unknown apps", and open **Chadalawada EM School – Parent Connect**.

## Step 5: Manual QA Checklist Before Rollout
1. **Parent Login (Demo mode):** Enter any 10-digit mobile number → OTP `123456` → lands on Home Screen with **Apply Leave** clearly visible.
2. **Apply Leave:** Fill fields, verify date calculation (e.g., 24–25 Dec = 2 Days), tap **SUBMIT LEAVE APPLICATION**, confirm preview, tap **CONFIRM & OPEN WHATSAPP**. Verify WhatsApp opens to `+91 7075387543` with exact formatted message and encoded newlines/spaces.
3. **Complaint Form:** Choose each subject option, verify auto-populated date, confirm preview, verify WhatsApp opens to `+91 7075387543`.
4. **Role Restriction:** Log in as Parent — verify Student Admission Form / Admission Records are NOT visible.
5. **Teacher Login (Demo mode):** Switch to **Teacher / Staff**, enter `9000000001` → OTP `123456`.
6. **Student Admission + Camera + PDF:** Open **New Admission**, tap **Take Photo**, verify Preview → **Use Photo** / **Retake Photo**, fill student & parent details, tap **SUBMIT & GENERATE PDF**, confirm preview, verify PDF saves automatically to `Downloads/ChadalawadaEMSchool/` without prompting for a folder, and test **Open PDF**, **Share PDF**, and **Print PDF**.
7. **Admission Dashboard:** Search by student name, filter by class & academic year, reopen record, edit, and download another copy of the PDF.
8. **Session Persistence & Logout:** Close and reopen the app — stays logged in. Tap **Logout** — returns to Login screen.
