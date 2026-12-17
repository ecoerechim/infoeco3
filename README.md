# InfoEco

InfoEco is a Flutter application for recycling cooperatives, their members, and municipalities. The app provides role-based access to cooperative management, members, attendance, materials and collection records, sales and distributions, documents, profile, and events.

## Architecture

- **Client:** Flutter (`lib/features/`, `lib/core/`, and `lib/widgets/`).
- **API:** Java/Spring Boot in the sibling `infoeco-api` repository. Business data is accessed through this API, not directly from Flutter.
- **Identity:** Firebase Authentication. The API validates Firebase ID tokens; the project does not issue its own JWT.
- **Database:** the existing Cloud Firestore project, accessed by the Java API.
- **Files:** Firebase Storage accessed through authenticated API endpoints.

`PREFEITURA`, `COOPERATIVA`, and `COOPERADO` accounts register independently without another account's approval. `ADMIN` accounts are provisioned administratively and cannot be selected in public registration.

## Local development

Install Flutter dependencies in this repository. In a separate terminal, start the Java API from its sibling repository:

```powershell
Set-Location ..\infoeco-api\infoeco-api
.\mvnw.cmd spring-boot:run
```

Then run the Flutter app from this repository:

```powershell
Set-Location ..\infoeco-client
flutter pub get
flutter run --dart-define=API_BASE_URL=http://localhost:8086
```

The API listens on port `8086` by default. Android emulators generally need `http://10.0.2.2:8086` instead of `localhost`. The API requires its Firebase service-account resource and network access to the configured Firebase project. The Storage bucket defaults to `projeto-catadores.firebasestorage.app`; set `FIREBASE_STORAGE_BUCKET` to override it.

Never commit Firebase service-account credentials. Do not call `GET /api/test/ping` as a routine health check: it writes a test document to Firestore and requires an `ADMIN` account.

## Validation

```powershell
flutter test
```

In the API module, run:

```powershell
.\mvnw.cmd test
```

The unit suites pass in the current implementation. A local read-only request to `GET /api/cooperativas/public/list` also returned HTTP 200. This does not verify real Firebase login, authenticated writes, Storage operations, deployed security rules, or legacy-data reconciliation. Track the outstanding work and current results in [`PLAN.md`](PLAN.md); the Java API contracts are documented in [`../infoeco-api/infoeco-api/FRONTEND_BACKEND_REPORT.md`](../infoeco-api/infoeco-api/FRONTEND_BACKEND_REPORT.md).

## Known limitations

- Events cannot be edited and do not send reminders.
- Changing a phone number requires a future Firebase verification flow.
- Financial distributions marked `PAGO` are system records and do not confirm a bank transfer.
- Firebase Authentication, Firestore writes, Storage operations, deployed rules, and legacy-data reconciliation still require validation in a Firebase test project.
