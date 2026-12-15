#!/usr/bin/env bash
set -euo pipefail

# Serves dist/stampgo.apk over the local Wi-Fi LAN so any Android device
# can download and install it directly from a mobile browser (no USB needed).

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PORT="${1:-8080}"
DIST_APK="${ROOT_DIR}/dist/stampgo.apk"
FALLBACK_APK="${ROOT_DIR}/mobile/build/app/outputs/flutter-apk/app-release.apk"

if [ -f "${DIST_APK}" ]; then
  SERVE_DIR="${ROOT_DIR}/dist"
  APK_NAME="stampgo.apk"
elif [ -f "${FALLBACK_APK}" ]; then
  mkdir -p "${ROOT_DIR}/dist"
  cp "${FALLBACK_APK}" "${DIST_APK}"
  SERVE_DIR="${ROOT_DIR}/dist"
  APK_NAME="stampgo.apk"
else
  echo "ERROR: No se encontró ${DIST_APK}." >&2
  echo "Compilá primero la APK con:" >&2
  echo "  mkdir -p dist && docker run --rm --userns=keep-id --security-opt label=disable -v \"\$PWD/mobile:/workspace/mobile\" -v \"\$PWD/dist:/workspace/dist\" -w /workspace/mobile ghcr.io/cirruslabs/flutter:stable sh -c \"flutter pub get && flutter build apk --release --dart-define=API_BASE_URL=http://<TU_IP_LAN>:8000 && cp build/app/outputs/flutter-apk/app-release.apk /workspace/dist/stampgo.apk\"" >&2
  exit 1
fi

LAN_IP="$(hostname -I 2>/dev/null | awk '{print $1}')"
if [ -z "${LAN_IP}" ]; then
  LAN_IP="127.0.0.1"
fi

URL="http://${LAN_IP}:${PORT}/${APK_NAME}"

echo "============================================================"
echo " StampGo APK · Descarga directa por Wi-Fi (sin cable USB)"
echo "============================================================"
echo " Copia y abrí esta ruta en el navegador de tu teléfono:"
echo ""
echo "   ${URL}"
echo ""
echo " Requisitos:"
echo "  - PC y teléfono en la misma red Wi-Fi."
echo "  - Si usás firewall (Fedora), abrí el puerto ${PORT}:"
echo "      sudo firewall-cmd --add-port=${PORT}/tcp"
echo "  - Presioná Ctrl+C para detener el servidor al terminar."
echo "============================================================"

exec python3 -m http.server "${PORT}" --directory "${SERVE_DIR}"
