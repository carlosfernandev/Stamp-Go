#!/usr/bin/env bash
set -euo pipefail

# StampGo · compilación reproducible de stampgo.apk (STG-16, P01).
#
# Uso:
#   API_BASE_URL=https://tu-servidor        ./scripts/build-apk.sh
#   API_BASE_URL=http://192.168.1.67:8000   ./scripts/build-apk.sh   # LAN local
#
# La URL del servidor viaja inyectada al compilar (--dart-define); nunca
# va quemada como IP en el código. El resultado queda en dist/stampgo.apk
# (ignorado por git; la publicación formal es la Release de STG-19).
# Requiere Flutter en PATH y Android SDK (`flutter doctor` en verde).

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
API_BASE_URL="${API_BASE_URL:?API_BASE_URL es obligatorio (URL http(s) del stampgo-api)}"

cd "${ROOT_DIR}/mobile"
flutter pub get
flutter build apk --release --dart-define=API_BASE_URL="${API_BASE_URL}"

mkdir -p "${ROOT_DIR}/dist"
cp build/app/outputs/flutter-apk/app-release.apk "${ROOT_DIR}/dist/stampgo.apk"
echo "APK lista: ${ROOT_DIR}/dist/stampgo.apk"
ls -lh "${ROOT_DIR}/dist/stampgo.apk"
