# GeGoK12 Teacher Android app

Flutter rebuild of the installed GeGoK12 teacher app. The initial flow follows the existing app's school-domain QR setup, teacher mobile-number/password login, then the teacher dashboard and module routes.

## Configuration

Set the server origin and optional school branding at build time:

```powershell
flutter run --dart-define=API_BASE_URL=https://gegok12.home.arpa --dart-define=SCHOOL_PRIMARY_COLOR=315CE2 --dart-define=SCHOOL_ACCENT_COLOR=315CE2 --dart-define=SCHOOL_LOGO_URL=
```

The app also reads the `domain_name` from the school QR payload. That scanned domain replaces the configured base URL for that installation. API paths are relative to the origin and live in the API client/repository layer.

`SCHOOL_PRIMARY_COLOR`, `SCHOOL_ACCENT_COLOR`, and `SCHOOL_LOGO_URL` are optional defaults. A school-details response can override the logo and, when the API supplies them, the colors. The bundled `assets/default_school_logo.png` is the fallback logo.

Use `--dart-define=USE_SAMPLE_DATA=true` to enable local demo data for screens that have no records on the server.

## API contract found on the VM

- Public setup: `GET /api/school/info`
- Teacher login: `POST /api/teacher/login` with `email` (the server field used for the teacher mobile number), `password`, `device_id`, and `device_name`
- Authenticated session: Sanctum bearer token
- Teacher profile and school: `GET /api/teacher/myinfo`, `GET /api/teacher/school/details`
- Homework: `GET /api/teacher/homeworks`, `POST /api/teacher/homework/add`
- Homework class and subject choices: `GET /api/teacher/assignment/standardLinklist`, then `GET /api/teacher/assignment/subjectlist/{standardLink_id}`
- Assignments: `GET /api/teacher/assignments`, `GET /api/teacher/assignments/completed`, `POST /api/teacher/assignment/add`

Other known teacher paths are centralized in `lib/core/app_services.dart`. Timetable is currently a premium screen in the installed app; exam and video-room routes need endpoint confirmation before they can be connected to this Laravel server.
## Build

With Flutter and the Android SDK installed, build a release APK with:

```powershell
flutter build apk --release --dart-define=API_BASE_URL=https://your-school-domain --dart-define=SCHOOL_PRIMARY_COLOR=315CE2 --dart-define=SCHOOL_ACCENT_COLOR=315CE2
```

The app source is in this repository root. Build output and local Flutter caches are excluded by `.gitignore`.
