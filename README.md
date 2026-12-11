# StudySpace — Online Testing App

StudySpace is a full-stack online-testing and self-practice application for students. It provides scheduled MCQ assessments, a timed exam experience, automatic scoring, detailed result analysis, study material, and custom practice tests.

The repository contains a Flutter client in `Frontend/` and a Node.js/Express API in `Backend/` backed by MongoDB.

## Highlights

- Email/password registration and sign-in with seven-day JWT sessions.
- Google sign-in with server-side ID-token signature and audience validation.
- Student dashboard with available, attempted, completed, and average-score metrics.
- Test catalogue with text search, subject/status filters, and date/duration sorting.
- Timed four-option MCQ exams with resume support, answer autosave, question status, review marks, and automatic submission.
- Marking with configurable negative marks, score/percentage/accuracy calculation, and weak-topic detection.
- Per-question answer review with correct answers and explanations.
- Attempt history with subject and score sorting.
- Study-material search and a 10–15 question custom practice-test generator.
- Profile updates, notification preferences, password changes, and logout.

## Nine application areas

| # | Area | Flutter source |
| --- | --- | --- |
| 1 | Student dashboard | `Frontend/lib/home_dashboard_page.dart` |
| 2 | Available tests | `Frontend/lib/available_tests_page.dart` |
| 3 | Test instructions | `Frontend/lib/test_instructions_page.dart` |
| 4 | Online MCQ exam | `Frontend/lib/online_test_page.dart` |
| 5 | Submit confirmation | `Frontend/lib/submit_confirmation_page.dart` |
| 6 | Results and answer analysis | `Frontend/lib/results_analysis_page.dart` |
| 7 | Results history | `Frontend/lib/test_history_page.dart` |
| 8 | Profile and settings | `Frontend/lib/profile_settings_page.dart` |
| 9 | Study material and practice setup | `Frontend/lib/study_practice_page.dart` |

`Frontend/lib/main.dart` owns app bootstrapping, authentication, API access, session persistence, and navigation. The nine files are connected to it with Dart `part` directives.

## Architecture

```text
Flutter app (Android, iOS, Web)
  ├─ http + JWT bearer token
  └─ shared_preferences session storage
             │
             ▼
Express API
  ├─ /api/auth       registration, login, Google, profile
  ├─ /api/tests      dashboard, tests, material, practice generator
  └─ /api/attempts   exam sessions, autosave, grading, results
             │
             ▼
MongoDB via Mongoose
  ├─ User
  ├─ Test (questions and study material)
  └─ Attempt (answers and scores)
```

## Technology

| Layer | Technology |
| --- | --- |
| Client | Flutter / Dart, Material 3 |
| Client packages | `http`, `shared_preferences`, `google_sign_in` |
| Server | Node.js, Express 5 |
| Database | MongoDB, Mongoose |
| Authentication | JWT, bcryptjs, Google OAuth ID tokens |
| Testing | Flutter test, Node built-in test runner |

## Repository layout

```text
Online_Testing_App/
├── Backend/
│   ├── middleware/auth.js       JWT authentication middleware
│   ├── models/                  User, Test, Attempt schemas
│   ├── routes/                  Auth, tests, and attempts endpoints
│   ├── test/                    API route tests
│   ├── seed.js                  Sample test/material data
│   └── server.js                API entry point
├── Frontend/
│   ├── lib/                     Flutter app and nine screen implementations
│   ├── test/                    Widget tests
│   ├── android/, ios/, web/     Flutter platform projects
│   └── pubspec.yaml             Flutter packages and app metadata
└── README.md
```

## Prerequisites

- Node.js 18 or later
- MongoDB (local Community Server or MongoDB Atlas)
- Flutter SDK compatible with Dart `^3.12.2`
- An Android emulator/device, Chrome, or an iOS simulator (macOS only)

## Run locally

### 1. Configure and start the API

Install the server dependencies:

```powershell
cd Backend
npm install
```

Create `Backend/.env`. Do not commit this file.

```env
PORT=5000
MONGO_URI=mongodb://127.0.0.1:27017/studyspace
JWT_SECRET=replace-with-a-long-random-secret
GOOGLE_CLIENT_ID=your-web-client-id.apps.googleusercontent.com
```

`GOOGLE_CLIENT_ID` is required only when Google sign-in is enabled. Start MongoDB, then optionally load sample tests and run the API:

```powershell
npm run seed
npm run dev
```

The server listens on `http://0.0.0.0:5000`. A request to `/` returns an API health response.

### 2. Run the Flutter app

In a second terminal:

```powershell
cd Frontend
flutter pub get
```

The app defaults to the deployed API at `https://online-testing-app.onrender.com`. For local development, override `API_BASE_URL` with an address reachable from the selected target.

```powershell
# Chrome
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:5000

# Android emulator
flutter run -d android --dart-define=API_BASE_URL=http://10.0.2.2:5000

# Physical device: use your development machine's LAN IP
flutter run -d android --dart-define=API_BASE_URL=http://192.168.x.x:5000
```

For a physical Android device, the alternative is port forwarding:

```powershell
adb reverse tcp:5000 tcp:5000
```

Then use `http://localhost:5000` as the API base URL. Android permits local HTTP in debug builds; production deployments should use HTTPS.

## Google sign-in configuration

Google sign-in is optional. To enable it:

1. Create a Google Cloud OAuth web client. Add the web app origins, including `http://localhost:7357` when using the command below.
2. Set that client ID as `GOOGLE_CLIENT_ID` in `Backend/.env`. The server verifies token signatures against Google's published signing keys and checks audience, issuer, expiry, and verified email.
3. Create Android and iOS OAuth clients for the relevant app identifiers and signing certificates.
4. Supply client IDs to Flutter at build/run time:

```powershell
flutter run -d chrome --web-hostname localhost --web-port 7357 --dart-define=API_BASE_URL=http://localhost:5000 --dart-define=GOOGLE_WEB_CLIENT_ID=your-web-client-id.apps.googleusercontent.com

flutter run -d android --dart-define=API_BASE_URL=http://10.0.2.2:5000 --dart-define=GOOGLE_WEB_CLIENT_ID=your-web-client-id.apps.googleusercontent.com

flutter run -d ios --dart-define=API_BASE_URL=http://localhost:5000 --dart-define=GOOGLE_WEB_CLIENT_ID=your-web-client-id.apps.googleusercontent.com --dart-define=GOOGLE_IOS_CLIENT_ID=your-ios-client-id.apps.googleusercontent.com
```

New Google users receive an automatically generated student ID. An existing email/password account is linked when it has the same verified Google email.

## API reference

All API responses use this envelope:

```json
{
  "success": true,
  "message": "Success",
  "data": {}
}
```

Except for registration and sign-in endpoints, requests require:

```http
Authorization: Bearer <jwt>
```

| Method | Endpoint | Purpose |
| --- | --- | --- |
| `POST` | `/api/auth/register` | Create an email/password student account |
| `POST` | `/api/auth/login` | Sign in with email and password |
| `POST` | `/api/auth/google` | Verify a Google ID token and sign in |
| `GET`, `PATCH` | `/api/auth/profile` | Get or update profile and notification preference |
| `PATCH` | `/api/auth/change-password` | Change a password-account password |
| `GET` | `/api/tests/dashboard` | Dashboard user, metrics, and active/upcoming cards |
| `GET` | `/api/tests` | Test catalogue; supports `search`, `subject`, `status`, `sort` |
| `GET` | `/api/tests/study-materials` | Study materials; supports `search` |
| `POST` | `/api/tests/practice/generate` | Generate a custom 10–15 question practice test |
| `GET` | `/api/tests/:id/instructions` | Test instructions and marking details |
| `POST` | `/api/attempts/start/:testId` | Start or resume an attempt |
| `PATCH` | `/api/attempts/:attemptId/answer` | Autosave one response/status |
| `POST` | `/api/attempts/:attemptId/submit` | Submit and score an attempt |
| `GET` | `/api/attempts/:attemptId/result` | Result metrics and answer-by-answer review |
| `GET` | `/api/attempts/history/all` | Completed attempt history; supports `subject`, `sort` |

## Exam and grading behaviour

When a student starts a test, the API either resumes an unexpired in-progress attempt or creates a new one. The client receives safe question data only—correct answers and explanations are withheld until after submission.

Each answer is saved through the attempt endpoint. On submission, the server calculates:

```text
raw score  = (correct answers × marks per question)
             − (incorrect answers × negative marks)
final score = max(0, raw score)
percentage  = final score / total marks × 100
accuracy    = correct answers / answered questions × 100
```

Unanswered and incorrect question topics are saved as weak topics and shown in the result flow.

## Data models

- **User** — name, email, password hash (optional for Google accounts), student ID, Google ID, avatar URL, and notification preference.
- **Test** — metadata, schedule/status, marks, study summary, and four-option questions with answer keys and explanations.
- **Attempt** — student/test references, timing, answer status, completion state, score metrics, and weak topics.

## Quality checks

Run server tests:

```powershell
cd Backend
npm test
```

Run Flutter analysis and widget tests:

```powershell
cd Frontend
flutter analyze
flutter test
```

## Security notes

- Never commit `.env`, JWT secrets, database connection strings, or OAuth client secrets.
- Passwords are hashed with `bcryptjs`; the API never returns a password hash.
- JWTs expire after seven days.
- Google login validates the ID token server-side before creating or linking a user.
- Configure CORS to trusted production origins before deploying; the current server configuration accepts all origins for development convenience.

## License

No license has been specified for this repository.
