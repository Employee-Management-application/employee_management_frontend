# Employee Management: Frontend (Flutter)

A Flutter web app that lists employees, highlights in green the ones who are active with more than 5 years of service, and lets you add, edit and delete employees.

This repo is the frontend only. The Laravel API is a separate repository: [`employee_management_backend`](https://github.com/Employee-Management-application/employee_management_backend).

## Prerequisites

- **Flutter SDK 3.47.x** (stable channel), which includes Dart 3.13. Check with `flutter --version`.
- **Google Chrome.**
- **The backend**, running on port 8000, to see real data. Follow the backend repo's README: `php artisan migrate:fresh --seed`, then `php artisan serve`. You can skip the backend with fake mode (see below).

## Setup

```
git clone https://github.com/Employee-Management-application/employee_management_frontend.git
cd employee_management_frontend
flutter pub get
```

## Run

| Goal | Command |
|---|---|
| Use the real API at `http://localhost:8000/api` | `flutter run -d chrome` |
| No backend needed (sample data, changes kept in memory until restart) | `flutter run -d chrome --dart-define=USE_FAKE_API=true` |
| API on another machine | `flutter run -d chrome --dart-define=API_BASE_URL=http://<host>:8000/api` |

Settings are passed at build time with `--dart-define`:

| Key | Default | Meaning |
|---|---|---|
| `API_BASE_URL` | `http://localhost:8000/api` | API base URL, without a trailing slash |
| `USE_FAKE_API` | `false` | `true` serves `assets/fixtures/employees.json` instead of calling the API |

To build a static web bundle instead: `flutter build web`. The output is in `build/web/`.

## Tests and checks

```
flutter test
flutter analyze
dart format .
```

## Troubleshooting

- **"Can't reach the server…" in Chrome.** The backend is not running, or the browser blocked the request. Flutter web runs on a random `localhost` port, so every API call is cross-origin and the backend must send CORS headers for `/api/*`. Check the browser console: a CORS error is fixed on the backend, not in this app.
- **Backend on another machine.** Start it with `php artisan serve --host=0.0.0.0` and run the app with `--dart-define=API_BASE_URL=http://<that machine's IP>:8000/api`. Allow port 8000 through the firewall if needed.
- **Old data or highlights look wrong.** Re-seed the backend with `php artisan migrate:fresh --seed`. Its seed dates are relative to the day you seed.
- **Just want to see the UI.** Add `--dart-define=USE_FAKE_API=true`.
