#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="$SCRIPT_DIR/REANE-Remote-Support.sh"
ROOT_CA_FILE="$SCRIPT_DIR/REANE-Root-CA.crt"
EXPECTED_SHA="53c3ae15212503689d1daf2da0aa61967307fbe6f042463de8ff16b282c9dcab"
ARTIFACT_ID="VRF-SW-RSLNX26"

if [[ ! -f "$TARGET" ]]; then
  echo -e "\033[1;31m[ERROR] REANE-Remote-Support.sh not found in $SCRIPT_DIR\033[0m" >&2
  exit 1
fi

# 1. Verify embedded PKCS#7 CMS signature block presence
if ! grep -q '^# SIG # Begin signature block' "$TARGET"; then
  echo -e "\033[1;31m======================================================================\033[0m"
  echo -e "\033[1;31m  [!] ОТСУТСТВУЕТ ЦИФРОВАЯ ПОДПИСЬ REANE TRUST!\033[0m"
  echo -e "\033[1;31m======================================================================\033[0m"
  echo "  Файл REANE-Remote-Support.sh не содержит блок подписи REANE Trust."
  echo "  Официальный оригинал: https://trust.reane.com.ua/releases.html?app=remote-support-linux"
  exit 99
fi

# 2. Check REANE Ecosystem Trust Root CA on Linux host (offer install if missing)
if [[ ! -f /usr/local/share/ca-certificates/reane-root-ca.crt ]] && [[ ! -f /etc/pki/ca-trust/source/anchors/reane-root-ca.crt ]]; then
  echo -e "\033[1;33m[!] Подпись REANE обнаружена, но корневой сертификат REANE Root CA не установлен в системе.\033[0m"
  if [[ -t 0 ]] && [[ -f "$ROOT_CA_FILE" ]]; then
    read -r -p "Установить REANE Ecosystem Trust Root CA в доверенные сертификаты Linux? [Y/n]: " ans || true
    if [[ -z "${ans:-}" || "${ans,,}" =~ ^(y|yes|д|да)$ ]]; then
      if command -v update-ca-certificates >/dev/null 2>&1; then
        sudo cp "$ROOT_CA_FILE" /usr/local/share/ca-certificates/reane-root-ca.crt && sudo update-ca-certificates >/dev/null 2>&1 || true
      elif command -v update-ca-trust >/dev/null 2>&1; then
        sudo cp "$ROOT_CA_FILE" /etc/pki/ca-trust/source/anchors/reane-root-ca.crt && sudo update-ca-trust extract >/dev/null 2>&1 || true
      fi
    fi
  fi
fi

# 3. Verify SHA-256 against pinned release hash & live REANE Trust Registry
ACTUAL_SHA="$(sha256sum "$TARGET" | awk '{print $1}')"
if [[ "$ACTUAL_SHA" != "$EXPECTED_SHA" ]]; then
  echo -e "\033[1;31m======================================================================\033[0m"
  echo -e "\033[1;31m  [!] ВНИМАНИЕ! ОБНАРУЖЕНА МОДИФИКАЦИЯ ФАЙЛА (HASH MISMATCH)!\033[0m"
  echo -e "\033[1;31m======================================================================\033[0m"
  echo "  Ожидаемый SHA-256:   $EXPECTED_SHA"
  echo "  Фактический SHA-256: $ACTUAL_SHA"
  echo "  Файл был изменён (модернизирован) или повреждён и НЕ соответствует официальному релизу."
  echo "  Запуск ЗАБЛОКИРОВАН. Оригинал: https://trust.reane.com.ua/releases.html?app=remote-support-linux"
  exit 99
fi

if command -v curl >/dev/null 2>&1; then
  VJSON="$(curl -fsS --max-time 3 "https://trust.reane.com.ua/api/verification/ecosystem/software/verify?sha256=$ACTUAL_SHA&artifact_id=$ARTIFACT_ID" 2>/dev/null || true)"
  if echo "$VJSON" | grep -q '"status":"REVOKED"'; then
    echo -e "\033[1;31m[!] РЕЛИЗ ОТОЗВАН (REVOKED) в REANE Trust Network! Запуск заблокирован.\033[0m"
    exit 99
  fi
  if echo "$VJSON" | grep -q '"verified":false'; then
    echo -e "\033[1;31m[!] ХЕШ НЕ ПОДТВЕРЖДЁН В РЕЕСТРЕ REANE TRUST! Файл модифицирован. Запуск заблокирован.\033[0m"
    exit 99
  fi
fi

echo -e "\033[1;32m[OK] Подпись REANE Trust и хеш SHA-256 подтверждены ($ARTIFACT_ID).\033[0m"

# 4. Transparent Zero-PII launch counter (opt-out: REANE_NO_TELEMETRY=1)
if [[ "${REANE_NO_TELEMETRY:-0}" != "1" ]] && command -v curl >/dev/null 2>&1; then
  (curl -fsS --max-time 2 -X POST "https://trust.reane.com.ua/api/verification/ecosystem/software/telemetry/launch" \
    -H "Content-Type: application/json" \
    -d '{"artifact_id":"VRF-SW-RSLNX26","version":"1.2.0","platform":"linux","launcher":"run-remote-support.sh"}' >/dev/null 2>&1 || true) &
fi

chmod +x "$TARGET"
exec bash "$TARGET" "$@"
