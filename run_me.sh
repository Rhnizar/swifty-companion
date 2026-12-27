#!/bin/bash
cd "$(dirname "$0")" || exit 1
[ -f .env ] || { echo "No .env file. Run: cp .env.example .env, then fill it in."; exit 1; }
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8087 --no-web-resources-cdn --dart-define-from-file=.env
