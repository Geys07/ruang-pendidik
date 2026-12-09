# Recovery R04 — Runtime validation checkpoint
Baseline: 870ce0a513e013e416441a3fdfb332d36b924b50
Build run 48325688367; artifact 16297288180; FIRST_BUILD_PASS.
Status: STATIC_REVIEW_COMPLETE / RUNTIME_BLOCKED / FEATURE_IMPLEMENTATION_HOLD.

## Evidence
- lib/main.dart: Supabase initialization awaited before runApp; anonKey is REDACTED_JWT. Startup and auth not runtime verified.
- lib/screens/splash_screen.dart and wrapper.dart: splash routes to auth stream, then LoginScreen or HomeScreen.
- lib/screens/login_screen.dart: Google OAuth redirect uses original com.galva.dashboard.ruangpendidik://login-callback; diagnostic scaffold does not register it. Missing assets/images/logo_transparent.png referenced.
- pubspec.yaml: image and template directories registered, no Montserrat font declaration; main.dart requests Montserrat.
- lib/services/ai_service.dart: REDACTED_GOOGLE_API_KEY; AI generation not validated.
- lib/database/ai_db_helper.dart: SQLite AI history table creation exists; persistence not exercised.
- lib/screens/home_screen.dart and student_form_screen.dart: direct Supabase reads/writes; backend schema and RLS unverified.
- tools/bootstrap_android.py: separate diagnostic application ID intended, INTERNET/CAMERA permissions; original signing and OAuth configuration not recovered.

## Gate
Do not restore credentials into public Git history. Owner must authorize backend recovery and provide access to a test project or safe configuration mechanism; no production writes. Recover exact missing visual assets or obtain owner approval for alternatives. Verify actual installed package ID, startup, login, navigation, persistence, CRUD on isolated test data, camera, exports and AI; record device/API, logs and screenshots. Test airplane mode separately; offline-first implementation remains HOLD.
No app code, design, assets or backend changed in R04. No emulator/device execution or APK binary inspection performed in this checkpoint. Do not claim runtime pass.
