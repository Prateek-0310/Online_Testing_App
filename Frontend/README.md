# Northstar — Online Testing App

Flutter frontend for the Online Testing App API. It includes student sign-in and
registration, a dashboard, test browsing, timed assessments with answer
autosaving, result review, and study summaries.

The interface uses a dark, mobile-first visual style with warm typography,
rounded cards, and a floating bottom navigation bar.

The interface follows the nine specification sections: dashboard, available
tests, test instructions, online test, submit confirmation, result analysis,
test history, profile and settings, and study material with self-practice. The
practice generator opens from the study library, and generated tests reuse the
online test and result screens.

Page implementations live in these files under `lib/`:

1. `home_dashboard_page.dart` — Student Dashboard
2. `available_tests_page.dart` — Available Tests
3. `test_instructions_page.dart` — Test Instructions
4. `online_test_page.dart` — Online Test Interface
5. `submit_confirmation_page.dart` — Submit Test Confirmation
6. `results_analysis_page.dart` — Results and Performance Analysis
7. `test_history_page.dart` — My Results and Test History
8. `profile_settings_page.dart` — Student Profile and Settings
9. `study_practice_page.dart` — Study Material and Self-Practice

## Run locally

1. Start MongoDB, then start the API from the repository's `Backend` folder:

   ```powershell
   npm install
   npm run dev
   ```

2. From `Frontend`, run Flutter on the desired target:

   ```powershell
   flutter pub get
   flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:5000
   ```

   The API base URL defaults to `https://online-testing-app.onrender.com`, so
   release APKs connect to the hosted API. To build an APK with a different
   backend, pass its reachable base URL:

   ```powershell
   flutter build apk --release --dart-define=API_BASE_URL=https://your-api.example.com
   ```

   For local development, use `http://localhost:5000` in a browser,
   `http://10.0.2.2:5000` in the Android emulator, or the development
   machine's LAN address on a physical device. Local HTTP is enabled for Android
   debug builds only; deployed APIs should use HTTPS.

## Checks

```powershell
flutter analyze
flutter test
```
