# Firebase Setup Guide – Chadalawada EM School Parent Connect

The app works in **dual mode**:
- **Without Firebase**: Runs in clearly labeled **Local Setup / Demo Mode** (Demo OTP `123456`; Demo Teacher `9000000001`; Demo Admin `9000000002`). Data is stored locally on the device with **no fake backend statuses**.
- **With Firebase**: Automatically connects to real **Phone OTP Authentication**, **Cloud Firestore**, and **Firebase Storage** with role-based security rules.

---

## Step 1: Create a Firebase Project
1. Go to [https://console.firebase.google.com/](https://console.firebase.google.com/)
2. Click **Add project** → name it `chadalawada-parent-connect`.
3. Enable **Authentication → Sign-in method → Phone**.
   - *(Optional for testing)* Add test phone numbers with fixed OTP codes under **Phone numbers for testing**.
4. Create a **Cloud Firestore** database (choose `asia-south1` / Mumbai for India).
5. Enable **Firebase Storage** (same region `asia-south1`).

## Step 2: Register the Android App
1. In Firebase Project Settings → **Add app → Android**.
2. Enter Android package name:
   ```
   com.chadalawada.parentconnect
   ```
3. Add your **SHA-1** and **SHA-256** signing fingerprints (required for Phone OTP):
   ```powershell
   cd android
   .\gradlew signingReport
   ```
4. Download `google-services.json` and place it at:
   ```
   android/app/google-services.json
   ```
   `android/app/build.gradle` automatically detects `google-services.json` and applies the Google Services plugin.

## Step 3: Deploy Security Rules
Upload the provided rules files from the project root:
- `firestore.rules` → Firebase Console → Firestore Database → **Rules** → Publish
- `storage.rules` → Firebase Console → Storage → **Rules** → Publish

These rules strictly enforce:
- Parents can read/write **only their own** leave applications and complaints.
- **Only authorized Teachers and Admins** listed in `authorized_staff` can read/write Student Admission records, student photographs, and admission PDFs.

## Step 4: Authorize Teachers & Admins
In Firestore Database, create the collection `authorized_staff`.
For each authorized staff member, add a document whose **Document ID is their exact E.164 phone number** (e.g. `+919876543210`):

```json
{
  "name": "Mrs. Lakshmi Devi",
  "teacherId": "CEM-T001",
  "role": "teacher",
  "active": true
}
```

Use `"role": "admin"` for Principal / School Office Admin accounts.
Set `"active": false` to revoke access instantly without deleting records.

## Step 5: Optional Backend Status Field
If the school later builds an admin review portal that writes `backendStatus` (e.g. `"Approved"`, `"Under Review"`, `"Resolved"`) onto documents in `leave_applications` or `complaints`, the **My Applications** tab automatically displays it. When absent, the app honestly shows `Synced` or `On Device` without fabricating fake statuses.
