# Rentiko App

Rentiko is an event and equipment rental management mobile application built with Flutter.

---

## 🚀 Environment Flavors

The project supports two flavors: **Staging** and **Production**.

| Environment    | Flavor       | Entry Point                | Base URL                            | App Name        | Application ID                |
| -------------- | ------------ | -------------------------- | ----------------------------------- | --------------- | ----------------------------- |
| **Staging**    | `staging`    | `lib/main_staging.dart`    | `https://staging-api.myrentiko.com` | Rentiko Staging | `com.example.rentiko.staging` |
| **Production** | `production` | `lib/main_production.dart` | `https://api.myrentiko.com`         | Rentiko         | `com.example.rentiko`         |

---

## 🛠️ Build Commands

### 1. Staging Builds

#### Run in Debug Mode:

```bash
flutter run -t lib/main_staging.dart --flavor staging
```

#### Build Release APK:

```bash
flutter build apk --release --flavor staging -t lib/main_staging.dart
```

#### Build Release APK (Split per ABI - Smaller size):

```bash
flutter build apk --release --flavor staging -t lib/main_staging.dart --split-per-abi

app-arm64-v8a-staging-release.apk
```

#### Build Release App Bundle (AAB):

```bash
flutter build appbundle --release --flavor staging -t lib/main_staging.dart
```

_Output Location (APK):_ `build/app/outputs/flutter-apk/app-staging-release.apk`  
_Output Location (AAB):_ `build/app/outputs/bundle/stagingRelease/app-staging-release.aab`

---

### 2. Production Builds

#### Run in Debug Mode:

```bash
flutter run -t lib/main_production.dart --flavor production
```

#### Build Release APK:

```bash
flutter build apk --release --flavor production -t lib/main_production.dart
```

#### Build Release APK (Split per ABI - Smaller size):

```bash
flutter build apk --release --flavor production -t lib/main_production.dart --split-per-abi
```

#### Build Release App Bundle (AAB - Play Store Upload):

```bash
flutter build appbundle --release --flavor production -t lib/main_production.dart
```

_Output Location (APK):_ `build/app/outputs/flutter-apk/app-production-release.apk`  
_Output Location (AAB):_ `build/app/outputs/bundle/productionRelease/app-production-release.aab`

---

## 🎨 Launcher Icons Generation

To update launcher icons per environment:

```bash
# Staging App Icon
dart run flutter_launcher_icons -f flutter_launcher_icons-staging.yaml

# Production App Icon
dart run flutter_launcher_icons -f flutter_launcher_icons-production.yaml
```

---

## 🧹 Maintenance & Clean Build

If you face any build or caching issues, run:

```bash
flutter clean
flutter pub get
```

git checkout main
git merge development
git push origin main
git checkout development
