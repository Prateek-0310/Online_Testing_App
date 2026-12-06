# Online Testing App

Backend API for an online testing application. It provides user registration and login, test and study-material listings, practice-test generation, exam attempts, and results.

## Requirements

- Node.js and npm
- MongoDB, either a local instance or MongoDB Atlas

## Setup

From the project root, install the backend dependencies:

```powershell
cd Backend
npm install
```

Create `Backend\.env` with your MongoDB connection string and a private JWT signing secret:

```env
MONGO_URI=mongodb://127.0.0.1:27017/online_testing_app
JWT_SECRET=replace-with-a-long-random-secret
PORT=5000
```

Use your MongoDB Atlas connection string for `MONGO_URI` if you are using Atlas. Keep `.env` private; it is excluded from Git. Do not publish real credentials or signing secrets.

## Run the API

From the `Backend` directory:

```powershell
npm run dev
```

The server uses port `5000` by default, or the value of `PORT` if set. Check that it is running by opening `http://localhost:5000/`.

## Seed sample tests

From the `Backend` directory:

```powershell
npm run seed
```

**Warning:** seeding deletes all existing documents in the `tests` collection before inserting the sample tests.

## Authentication

Register with `POST /api/auth/register` using a JSON body containing `name`, `email`, `password`, and `studentId`, or log in with `POST /api/auth/login`. Both endpoints return a token in the response JSON at `data.token`.

For protected routes, send the token in the request header:

```http
Authorization: Bearer <token>
```

## API routes

All routes below are relative to `http://localhost:5000`. Routes other than registration and login require a bearer token.

### Authentication

| Method | Route | Description |
| --- | --- | --- |
| POST | `/api/auth/register` | Register a user |
| POST | `/api/auth/login` | Log in |
| GET | `/api/auth/profile` | Get the current user's profile |
| PATCH | `/api/auth/profile` | Update profile or notification settings |
| PATCH | `/api/auth/change-password` | Change password |

### Tests

| Method | Route | Description |
| --- | --- | --- |
| GET | `/api/tests/dashboard` | Get dashboard summary and active/upcoming tests |
| GET | `/api/tests` | List and filter available tests |
| GET | `/api/tests/study-materials` | List study materials |
| POST | `/api/tests/practice/generate` | Generate a practice test |
| GET | `/api/tests/:id/instructions` | Get test instructions |

### Attempts and results

| Method | Route | Description |
| --- | --- | --- |
| POST | `/api/attempts/start/:testId` | Start or resume an attempt |
| PATCH | `/api/attempts/:attemptId/answer` | Save an answer |
| POST | `/api/attempts/:attemptId/submit` | Submit and grade an attempt |
| GET | `/api/attempts/:attemptId/result` | Get results and question review |
| GET | `/api/attempts/history/all` | Get completed test history |

API responses use a JSON envelope with `success`, `message`, and `data` fields.
