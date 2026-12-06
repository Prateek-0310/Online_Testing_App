# Online Testing Application

A full-stack mobile examination and self-practice platform built with **Flutter**, **Node.js**, **Express**, and **MongoDB**. Designed for students to take scheduled online tests, track performance analytics, browse study materials, and generate custom MCQ practice tests in a distraction-free mobile environment.

---

## Application Screens & User Features

1. **Home (Student Dashboard)**
   * Personalized student welcome header with notification and profile access.
   * Real-time performance summary: total tests available, attempted, completed, and overall average score.
   * Quick access cards for upcoming tests, active exams, past results, and the practice test generator.

2. **Available Tests**
   * Browse all scheduled examinations categorized by **Upcoming**, **Active**, and **Completed**.
   * Search by test name or subject, filter by status, and sort by date or duration.
   * Contextual actions to **View Instructions**, **Start Test**, or **View Result**.

3. **Test Instructions**
   * Displays test duration, total questions, total marks, marking scheme, and negative marking rules.
   * Requires confirmation before unlocking the **Start Test** action.

4. **Online Test Interface (MCQ Examination)**
   * Live countdown timer with automatic submission when time expires.
   * Single-choice 4-option MCQ interface with **Previous**, **Save & Next**, **Mark for Review**, and **Clear Response** controls.
   * Interactive **Question Navigation Panel** color-coded for *Answered*, *Unanswered*, *Marked for Review*, and *Not Visited* questions.

5. **Submit Test Confirmation**
   * Pre-submission summary showing total, answered, unanswered, and review-marked questions before final lock.

6. **Results & Performance Analysis**
   * Detailed score card with marks obtained, percentage, accuracy, and visual performance breakdown.
   * Question-by-question review highlighting selected options, correct answers, and explanations.
   * Option to retake eligible tests or return to the dashboard.

7. **My Results & Test History**
   * Complete log of past attempts with score, percentage, and attempt date.
   * Distinct tags differentiating **Self-Practice Tests** from scheduled exams, plus subject and score filters.

8. **Student Profile & Settings**
   * View student details (Name, Email, Student ID), edit profile info, change password, manage notifications, and log out.

9. **Study Material & Custom MCQ Generator**
   * Searchable study summaries organized by subject, chapter, and topic.
   * Generate custom 10–15 MCQ self-practice tests with optional time limits that launch directly into the live exam interface and highlight weak topics for revision upon completion.

---

## Tech Stack

* **Mobile App (Frontend):** Flutter (Dart), `dio`, `shared_preferences`
* **Server (Backend):** Node.js, Express.js
* **Database:** MongoDB & Mongoose ODM
* **Authentication:** JWT (JSON Web Tokens) & `bcryptjs`

---

## Project Structure

```text
├── Backend/
│   ├── middleware/
│   │   └── auth.js             # JWT authentication guard
│   ├── models/
│   │   ├── User.js             # Student profile & credentials
│   │   ├── Test.js             # Exams, study notes & embedded MCQs
│   │   └── Attempt.js          # Live exam state, answers & result metrics
│   ├── routes/
│   │   ├── auth.js             # Login, registration & profile settings
│   │   ├── tests.js            # Dashboard, test catalog & MCQ generator
│   │   └── attempts.js         # Exam session, auto-save, submit & analytics
│   ├── .env                    # Local environment variables (gitignored)
│   ├── package.json
│   ├── seed.js                 # Sample exams & MCQ data seeder
│   └── server.js               # Express server entry point
└── Frontend/
    ├── lib/
    │   ├── services/           # API client & endpoint service wrappers
    │   ├── screens/            # All 9 Flutter application screens
    │   └── main.dart           # App entry point & navigation
    └── pubspec.yaml
```

---

## Getting Started (Full-Stack Setup)

### Prerequisites
* [Node.js](https://nodejs.org/) (v18+)
* [MongoDB](https://www.mongodb.com/) (Local MongoDB Community Server or MongoDB Atlas)
* [Flutter SDK](https://docs.flutter.dev/get-started/install) (with Android Studio / VS Code & Android Emulator or physical device)

---

### Step 1: Start the Backend & Seed Sample Exams

1. Open a terminal in the `Backend` folder and install dependencies:
   ```bash
   cd Backend
   npm install
   ```

2. Create a `.env` file inside `Backend/` (excluded from Git):
   ```env
   PORT=5000
   MONGO_URI=your_mongodb_connection_string
   JWT_SECRET=your_random_secret_key
   ```

3. Populate the database with sample tests and start the server:
   ```bash
   npm run seed
   npm run dev
   ```
   The server runs at `http://0.0.0.0:5000`.

---

### Step 2: Run the Flutter Mobile App

1. Open a second terminal in the `Frontend` folder and install Flutter packages:
   ```bash
   cd Frontend
   flutter pub get
   ```

2. **Configure Local Device Connection:**
   * **Android Emulator:** Connects automatically to `http://10.0.2.2:5000/api`.
   * **Physical Android Phone (via USB Debugging):** Forward port `5000` so the phone can reach your local server:
     ```bash
     adb reverse tcp:5000 tcp:5000
     ```

3. Launch the app on your emulator or connected phone:
   ```bash
   flutter run
   ```

4. **Using the App:**
   * Tap **Register** to create a student account (e.g., Name, Email, Password, and Student ID).
   * Explore active tests on the **Home Dashboard** or **Tests** tab, read the instructions, and take a timed MCQ exam.
   * Visit the **Study Material** tab to browse topics and generate a custom 10–15 question self-practice test.

---

## API Overview

All backend responses follow a consistent JSON structure: `{ "success": true, "message": "...", "data": ... }`.

| Module | Base Path | Key Capabilities |
| :--- | :--- | :--- |
| **Auth & Profile** | `/api/auth` | Registration, JWT login, profile updates, password changes |
| **Tests & Practice** | `/api/tests` | Dashboard stats, test search/filters, instructions, custom MCQ generation |
| **Exam & Results** | `/api/attempts` | Start/resume exam, auto-save answers, auto-grade submission, result analysis & history |
