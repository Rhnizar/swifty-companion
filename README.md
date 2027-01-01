# Swifty Companion

A Flutter app that shows 42 students' profiles, using the 42 API (v2).

## Setup

1. Create an application on the 42 intra (Settings > API) with the `public`
   scope. The redirect URI isn't used, so any valid address works.

2. Run `cp .env.example .env`, then put the UID and secret in `.env`.
   This file is ignored by git: never commit it.

## Run

| Where | Command |
|---|---|
| Android | `flutter run --dart-define-from-file=.env` |
| Android APK | `bash build_apk.sh`, then install `build/app/outputs/flutter-apk/app-release.apk` |
| Web (development only) | `bash run_me.sh`, then open http://127.0.0.1:8080 |

Restart the command after changing `.env`.

The 42 API refuses calls made directly by web pages. On the web, Flutter's
development server forwards them (`web_dev_config.yaml`), so a web build hosted
elsewhere would not work.

## How it gets data

The app requests one access token with its UID and secret (OAuth2 client
credentials flow), reuses it for every search, and replaces it when it expires.

## Test

`flutter analyze` and `flutter test`
