# THERA Patient — Android development build

Patient workflows use Laravel `/api/v1`, Sanctum device tokens and secure storage.
The Android application ID is `com.thera.patient`. Firebase project: `thera-c1fd1`.
The logo, launcher icon and native splash reuse the original Laravel THERA asset.
iOS work is deferred at the user's request.

The original Hakeem layouts in `HazemAyyad/thera-patient` (`c2a079c`) remain
the design reference: splash/onboarding, three registration steps, home/category
cards, floating navigation, doctor cards/calendar, profile and medication cards.
The THERA symbol reuses the original PNG without modifying its colors. New family,
records and security workflows use Hakeem's existing typography, gradient borders
and buttons. Visual-review captures can be generated with `THERA_UI_REVIEW_DIR`.

## Implemented development workflows

- Registration, sign-in, development phone verification and password recovery,
  profile/health information, password changes, device sessions and optional local unlock.
- Separate patient profiles, guardianship evidence reviewed by administration,
  adult delegation approval and revocation; beneficiaries are shown before actions.
- Verified doctor/service discovery, city/specialty/favorites filters, published ratings,
  appointment availability, booking, rescheduling, cancellation and facility QR check-in.
- Snapshotted prices/payment policies, ten-minute payment holds, isolated simulated
  payments including failure, pending result resolution and retry without duplicate collection.
- Queue state/count, approved clinical timeline, printable document download/share,
  external report source, 30-day doctor consent and immediate authorization checks.
- Personal medication reminders, in-app notifications, FCM device registration and
  moderated reviews after completed visits. Arabic/English interface switching is saved.
  Clinical text and names remain in their source language.

## Local Android run

Apply the additive Laravel migrations first. In Laravel's **local** `.env`, use
`PATIENT_DEVELOPMENT_VERIFICATION=true` and `PATIENT_DEVELOPMENT_PAYMENTS=true`.
The application will show development verification codes. Production never exposes them.
Simulated payments do not create real doctor collection entries.

For an Android emulator:

```powershell
flutter run --dart-define=THERA_API_URL=http://10.0.2.2:8000/api/v1
```

For a USB-connected physical Android device, run Laravel on port 8000 and:

```powershell
adb reverse tcp:8000 tcp:8000
flutter run --dart-define=THERA_API_URL=http://127.0.0.1:8000/api/v1
```

The default URL is `https://thera.dr-bike.shop/public/api/v1`; it preserves `/public`.
The hosted patient backend was updated to `1fa9e9b`, with five patient migrations.
That shared test environment uses `APP_ENV=staging`, `APP_DEBUG=false` and both
patient development flags enabled, as requested. Subsequent local backend changes,
including `add_personal_information_to_patients_table`, require their own deployment.
The USB tunnel above is only needed when selecting the local API address.

## Firebase and notifications

`android/app/google-services.json` contains Android client configuration only.
Never bundle or commit the Firebase Admin service-account private key.
Laravel reads `PATIENT_FCM_PROJECT` and `PATIENT_FCM_SERVICE_ACCOUNT` from its `.env`.
The service-account file is outside the web directory, readable only by its owner.
When patient backend changes are deployed, a queue worker must consume
`patient-notifications`, for example:

```text
php artisan queue:work --queue=patient-notifications,default --tries=3
```

Device notification delivery requires permission and a valid registration token.
Medication reminders use approximate local scheduling and contain generic text.
Open the app to synchronize delegation changes; signing out cancels local reminders.
Push previews contain no patient names or clinical content.

## Validation and remaining release work

```powershell
flutter test
flutter analyze --no-pub lib/core/localization lib/core/services/patient_api.dart lib/core/services/patient_alerts.dart lib/features/patient_account lib/main.dart test
flutter build apk --debug --no-pub --dart-define=THERA_API_URL=http://127.0.0.1:8000/api/v1
```

Run Laravel's feature/full suite with `php artisan test --compact`.
The full Flutter repository also includes legacy prototype screens with existing
analyzer warnings; they are not the patient account entry flow.
The pinned `path_provider_android` override avoids the unavailable NDK 28 installation.
Review this override when the build environment is upgraded.

Before release: deploy and verify the new backend/migrations on a separate test
installation; run the complete journey with doctor/admin and real Android devices;
verify QR, biometrics, downloads, notifications, lost-network retries and both languages.
Real phone verification/password recovery delivery and real payments still need their
providers and approved policies. Production currently rejects development verification
and simulated payments. Release signing, monitoring, backups and a pilot remain required.
The debug APK is a development artifact, not a signed public release.
