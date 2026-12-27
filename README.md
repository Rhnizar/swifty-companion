# Swifty Companion

A Flutter app that shows 42 students' profiles, using the 42 API (v2).

## Setup

1. Create an application on the 42 intra (Settings > API) with the `public`
   scope and these redirect URIs, one per line:

   ```
   swiftycompanion://callback
   http://127.0.0.1:8087/callback.html
   http://localhost:8087/callback.html
   ```

2. Run `cp .env.example .env`, then put the UID and secret in `.env`.
   This file is ignored by git: never commit it.

## Run

| Where | Command |
|---|---|
| Android | `flutter run --dart-define-from-file=.env` |
| Web (development only) | `bash run_me.sh`, then open http://127.0.0.1:8087 |

Restart the command after changing `.env`.

The 42 API refuses calls made directly by web pages. On the web, Flutter's
development server forwards them (`web_dev_config.yaml`), so a web build hosted
elsewhere would not work.

## Test

`flutter analyze` and `flutter test`
