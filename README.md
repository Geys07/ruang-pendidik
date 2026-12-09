# Ruang Pendidik — Recovery checkpoint REC-01
Recovered original Dart source text from the APK Flutter Kernel source table, not decompiled approximations. 68/68 package paths found; all internal package imports resolve. 10 application assets and 10 Android launcher images extracted. Original SHA-256 and working-copy hashes in recovery_manifest.json. Two files have credential placeholders (main.dart, services/ai_service.dart); rotate exposed AI key and review Supabase configuration. No backend contacted. No UI or feature changes made.

## Not yet a buildable project
Original pubspec.yaml, pubspec.lock, Android Gradle project, signing keys, user data and backend schema are not recovered. Flutter/Dart SDK unavailable in current environment. Dependency list below is a candidate only; no compile or runtime tests performed. Missing referenced asset: assets/images/logo_transparent.png. Montserrat is requested in main.dart but not present in APK font manifest. Do not silently replace assets or fonts. Original app version text: 1.0.0. Android Gradle plugin metadata: 8.11.1.

## Next checkpoint
Reconstruct project scaffolding and dependency versions; verify original visual behavior and feature parity, then migrate local data. Preserve original installed application and data. Do not uninstall or overwrite it. A different signing key may prevent in-place update. Implementation of feature changes remains HOLD.
