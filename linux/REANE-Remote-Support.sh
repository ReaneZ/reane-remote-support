#!/usr/bin/env bash
# ============================================================================
# REANE MeshNet — Universal Zero-Trust Remote Support Script for Linux v1.1
# Signed by: REANE Code Signing Authority (REANE Ecosystem Trust Root CA)
# Supports: Ubuntu / Debian / Fedora / RHEL / Arch (Servers SSH & Desktops VNC)
# Official docs & policy : https://meshnet.reane.com.ua/mesh-help/remote-support
# Cryptographic verify   : https://trust.reane.com.ua/verify/VRF-SW-RSLNX26
# ============================================================================
set -euo pipefail

MGMT_URL="https://access.auth.pu.reane.com.ua"
REDEEM_URL="https://meshnet.reane.com.ua/api/remote-support/redeem-code"
RELAY_IP="100.76.152.134"
REANE_CA_URL="https://trust.reane.com.ua/api/verification/ecosystem/ca.crt"
REANE_CA_SHA256="75ec24fae324f957423f6be531420910bf1f5b1434db38f6951f74794b14f69c"
NB_TEMP_PROFILE="reane-support"
WORK_DIR="/var/run/reane-support"
SSH_PORT=2222
VNC_PORT=5900
TEMP_USER="reane_rs"

if [[ "${EUID}" -ne 0 ]]; then
  echo "[REANE] Требуются права root (sudo). Перезапускаем через sudo..."
  exec sudo -E bash "$0" "$@"
fi

mkdir -p "$WORK_DIR"
chmod 700 "$WORK_DIR"

NB_WAS_INSTALLED=0
command -v netbird >/dev/null 2>&1 && NB_WAS_INSTALLED=1
NB_ORIG_PROFILE=""
NB_USED_TEMP_PROFILE=0
CA_INSTALLED=0
CA_KEEP=0
CA_DEST=""
MODE="linux_ssh"
SSHD_PID=""
VNC_PID=""
CREATED_USER=0
FW_PORT=""
CLEANED=0

cleanup() {
  [[ "$CLEANED" -eq 1 ]] && return 0
  CLEANED=1
  echo ""
  echo "============================================================================"
  echo "  REANE MeshNet — ЗАВЕРШЕНИЕ ПОМОЩИ И БЕЗОПАСНАЯ ОЧИСТКА (Linux)"
  echo "============================================================================"
  if [[ -n "$FW_PORT" ]]; then
    iptables -D INPUT -p tcp --dport "$FW_PORT" -s "$RELAY_IP" -j ACCEPT 2>/dev/null || true
    iptables -D INPUT -p tcp --dport "$FW_PORT" -j DROP 2>/dev/null || true
    echo "  [1/5] Порт $FW_PORT закрыт в iptables."
  fi
  if [[ -n "$SSHD_PID" ]]; then
    kill "$SSHD_PID" 2>/dev/null || true
    echo "  [2/5] Временный SSH-сервер остановлен."
  fi
  if [[ -n "$VNC_PID" ]]; then
    kill "$VNC_PID" 2>/dev/null || true
    echo "  [2/5] Временный VNC-сервер остановлен."
  fi
  if [[ "$CREATED_USER" -eq 1 ]]; then
    pkill -9 -u "$TEMP_USER" 2>/dev/null || true
    userdel -r "$TEMP_USER" 2>/dev/null || true
    echo "  [3/5] Временный пользователь $TEMP_USER удалён."
  fi
  if command -v netbird >/dev/null 2>&1; then
    netbird down >/dev/null 2>&1 || true
    netbird deregister >/dev/null 2>&1 || true
    if [[ "$NB_WAS_INSTALLED" -eq 1 && "$NB_USED_TEMP_PROFILE" -eq 1 ]]; then
      [[ -n "$NB_ORIG_PROFILE" ]] && netbird profile select "$NB_ORIG_PROFILE" >/dev/null 2>&1 || true
      netbird profile remove "$NB_TEMP_PROFILE" >/dev/null 2>&1 || true
      [[ -n "$NB_ORIG_PROFILE" ]] && netbird up --profile "$NB_ORIG_PROFILE" >/dev/null 2>&1 || true
      echo "  [4/5] Карантинный профиль удалён; ваш профиль NetBird ($NB_ORIG_PROFILE) восстановлен."
    elif [[ "$NB_WAS_INSTALLED" -eq 0 ]]; then
      systemctl stop netbird 2>/dev/null || true
      echo "  [4/5] Временный карантин NetBird отключён и отозван."
    fi
  fi
  if [[ "$CA_INSTALLED" -eq 1 && "$CA_KEEP" -eq 0 && -n "$CA_DEST" ]]; then
    rm -f "$CA_DEST"
    command -v update-ca-certificates >/dev/null 2>&1 && update-ca-certificates >/dev/null 2>&1 || true
    command -v update-ca-trust >/dev/null 2>&1 && update-ca-trust >/dev/null 2>&1 || true
    echo "  [5/5] Временный корневой сертификат REANE Trust удалён."
  fi
  rm -rf "$WORK_DIR"
  echo "============================================================================"
  echo "  [ГОТОВО] СЕАНС ЗАВЕРШЁН БЕЗОПАСНО!"
  echo "============================================================================"
}
trap cleanup EXIT INT TERM

clear
echo "============================================================================"
echo "  REANE MeshNet — БЕЗОПАСНАЯ УДАЛЁННАЯ ПОМОЩЬ ДЛЯ LINUX v1.1 (КАРАНТИН)"
echo "============================================================================"
echo "  Хост       : $(hostname) ($(uname -srm))"
echo "  Подпись    : REANE Code Signing Authority (REANE Trust: VRF-SW-RSLNX26)"
echo "  Паспорт    : https://trust.reane.com.ua/verify/VRF-SW-RSLNX26"
echo "  Инструкция : https://meshnet.reane.com.ua/mesh-help/remote-support"
echo ""
echo "  СОГЛАШЕНИЕ И УСЛОВИЯ БЕЗОПАСНОСТИ:"
echo "  1. Устанавливается/переключается изолированный карантинный профиль NetBird."
echo "  2. Временный порт (2222 Web-SSH или 5900 Web-VNC) открывается в iptables"
echo "     СТРОГО ТОЛЬКО для шлюза REANE ($RELAY_IP)."
echo "  3. В любой момент введите 0 + Enter (или Ctrl+C) — порт закроется,"
echo "     временный пользователь/пароль и карантин удалятся автоматически."
echo ""
read -r -p "Введите ДА (или YES) для согласия, либо 0 для выхода: " CONSENT
if [[ "${CONSENT^^}" != "ДА" && "${CONSENT^^}" != "YES" && "${CONSENT^^}" != "Y" ]]; then
  echo "[ОТМЕНА] Согласие не подтверждено."
  CLEANED=1
  exit 0
fi

# Optional Root CA consent
echo ""
echo "Установить корневой сертификат REANE Ecosystem Trust Root CA (опционально)?"
echo "  SHA-256: $REANE_CA_SHA256"
echo "  [1] ДА — временно (удалить автоматически при выходе)"
echo "  [2] ДА — установить и оставить"
echo "  [3] НЕТ — пропустить (по умолчанию)"
read -r -p "Ваш выбор (1/2/3): " CA_CH
if [[ "$CA_CH" == "1" || "$CA_CH" == "2" ]]; then
  TMP_CA="$WORK_DIR/reane_ca.crt"
  curl --proto '=https' --tlsv1.2 -fsSL "$REANE_CA_URL" -o "$TMP_CA"
  GOT_SHA=$(sha256sum "$TMP_CA" | awk '{print $1}')
  if [[ "${GOT_SHA,,}" == "$REANE_CA_SHA256" ]]; then
    if [[ -d /usr/local/share/ca-certificates ]]; then
      CA_DEST="/usr/local/share/ca-certificates/reane-trust-root-ca.crt"
      cp "$TMP_CA" "$CA_DEST"
      update-ca-certificates >/dev/null 2>&1 || true
    elif [[ -d /etc/pki/ca-trust/source/anchors ]]; then
      CA_DEST="/etc/pki/ca-trust/source/anchors/reane-trust-root-ca.crt"
      cp "$TMP_CA" "$CA_DEST"
      update-ca-trust >/dev/null 2>&1 || true
    fi
    CA_INSTALLED=1
    [[ "$CA_CH" == "2" ]] && CA_KEEP=1
    echo "  - Корневой сертификат REANE Trust проверен (SHA-256 OK) и установлен."
  else
    echo "  [БЕЗОПАСНОСТЬ] SHA-256 сертификата не совпал — установка заблокирована!"
  fi
fi

# Install or switch NetBird
if [[ "$NB_WAS_INSTALLED" -eq 1 ]]; then
  NB_ORIG_PROFILE=$(netbird profile list 2>/dev/null | awk '/\*$/ {sub(/[[:space:]]*\*$/, ""); print; exit}' || true)
  [[ -z "$NB_ORIG_PROFILE" ]] && NB_ORIG_PROFILE="default"
  echo "[Шаг 1/3] NetBird уже установлен (текущий профиль: $NB_ORIG_PROFILE)."
  netbird down >/dev/null 2>&1 || true
  netbird profile remove "$NB_TEMP_PROFILE" >/dev/null 2>&1 || true
  netbird profile add "$NB_TEMP_PROFILE" >/dev/null 2>&1 || true
  if netbird profile select "$NB_TEMP_PROFILE" >/dev/null 2>&1; then
    NB_USED_TEMP_PROFILE=1
    echo "  - Временный профиль $NB_TEMP_PROFILE активирован."
  fi
else
  echo "[Шаг 1/3] Установка официального клиента NetBird..."
  curl --proto '=https' --tlsv1.2 -fsSL https://pkgs.netbird.io/install.sh | sh
fi

# Ask 6-digit code or full Setup Key
SETUP_KEY=""
while [[ -z "$SETUP_KEY" ]]; do
  echo ""
  read -r -p "Введите 6-значный код подключения (например 482-915) или Setup Key (0 — выход): " RAW_CODE
  RAW_CODE="${RAW_CODE// /}"
  [[ "$RAW_CODE" == "0" ]] && exit 0
  DIGITS="${RAW_CODE//-/}"
  if [[ "$DIGITS" =~ ^[0-9]{6}$ ]]; then
    RESP=$(curl --proto '=https' --tlsv1.2 -sS -X POST "$REDEEM_URL" -H "Content-Type: application/json" \
      -d "{\"code\":\"$DIGITS\",\"hostname\":\"$(hostname)\",\"platform\":\"linux\"}" || true)
    SETUP_KEY=$(python3 -c 'import sys,json; d=json.loads(sys.stdin.read() or "{}"); print(d.get("setup_key",""))' <<< "$RESP" 2>/dev/null || true)
    SRV_PLAT=$(python3 -c 'import sys,json; d=json.loads(sys.stdin.read() or "{}"); print(d.get("platform",""))' <<< "$RESP" 2>/dev/null || true)
    if [[ -z "$SETUP_KEY" ]]; then
      ERR=$(python3 -c 'import sys,json; d=json.loads(sys.stdin.read() or "{}"); print(d.get("detail","Неверный или истёкший код"))' <<< "$RESP" 2>/dev/null || echo "Ошибка обмена кода")
      echo "  [ОШИБКА] $ERR"
    else
      [[ "$SRV_PLAT" == "linux_vnc" ]] && MODE="linux_vnc" || MODE="linux_ssh"
      echo "  - Код подтверждён! Режим: $MODE"
    fi
  else
    SETUP_KEY="$RAW_CODE"
    echo "Выберите режим доступа: [1] Консоль Web-SSH (:2222)  [2] Экран Web-VNC (:5900)"
    read -r -p "Ваш выбор (1/2, по умолчанию 1): " M_CH
    [[ "$M_CH" == "2" ]] && MODE="linux_vnc" || MODE="linux_ssh"
  fi
done

echo "[Шаг 2/3] Подключение к изолированному карантину REANE MeshNet..."
if [[ "$NB_USED_TEMP_PROFILE" -eq 1 ]]; then
  netbird up --profile "$NB_TEMP_PROFILE" --management-url "$MGMT_URL" --setup-key "$SETUP_KEY"
else
  netbird up --management-url "$MGMT_URL" --setup-key "$SETUP_KEY"
fi
sleep 3
MESH_IP=$(netbird status 2>/dev/null | grep -oE '100\.[0-9]+\.[0-9]+\.[0-9]+' | head -n1 || echo "Определяется...")

# Generate random 8-char password
PASS=$(tr -dc 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789' </dev/urandom | head -c 8)

if [[ "$MODE" == "linux_vnc" ]]; then
  echo "[Шаг 3/3] Запуск временного экрана VNC (порт $VNC_PORT строго для $RELAY_IP)..."
  FW_PORT=$VNC_PORT
  iptables -I INPUT 1 -p tcp --dport "$VNC_PORT" -j DROP
  iptables -I INPUT 1 -p tcp --dport "$VNC_PORT" -s "$RELAY_IP" -j ACCEPT
  if command -v x11vnc >/dev/null 2>&1; then
    x11vnc -storepasswd "$PASS" "$WORK_DIR/vncpass" >/dev/null 2>&1 && chmod 600 "$WORK_DIR/vncpass"
    x11vnc -display "${DISPLAY:-:0}" -rfbport "$VNC_PORT" -rfbauth "$WORK_DIR/vncpass" -forever -shared -noxdamage >/dev/null 2>&1 &
    VNC_PID=$!
  else
    echo "[ВНИМАНИЕ] Установите x11vnc (sudo apt install x11vnc) и запустите снова, либо используйте режим Web-SSH."
    exit 1
  fi
  CRED_LABEL="Код VNC (разовый) : $PASS (порт $VNC_PORT)"
else
  echo "[Шаг 3/3] Запуск временного изолированного SSH (порт $SSH_PORT строго для $RELAY_IP)..."
  FW_PORT=$SSH_PORT
  userdel -r "$TEMP_USER" 2>/dev/null || true
  useradd -m -s /bin/bash "$TEMP_USER"
  echo "${TEMP_USER}:${PASS}" | chpasswd
  CREATED_USER=1
  ssh-keygen -t ed25519 -f "$WORK_DIR/ssh_host_ed25519_key" -N "" >/dev/null 2>&1
  cat > "$WORK_DIR/sshd.conf" <<EOF
Port $SSH_PORT
ListenAddress 0.0.0.0
HostKey $WORK_DIR/ssh_host_ed25519_key
PermitRootLogin no
PasswordAuthentication yes
PubkeyAuthentication no
AllowUsers $TEMP_USER
AllowTcpForwarding no
X11Forwarding no
PermitTunnel no
GatewayPorts no
MaxAuthTries 3
ClientAliveInterval 60
ClientAliveCountMax 5
PidFile $WORK_DIR/sshd.pid
EOF
  iptables -I INPUT 1 -p tcp --dport "$SSH_PORT" -j DROP
  iptables -I INPUT 1 -p tcp --dport "$SSH_PORT" -s "$RELAY_IP" -j ACCEPT
  /usr/sbin/sshd -f "$WORK_DIR/sshd.conf" -D >/dev/null 2>&1 &
  SSHD_PID=$!
  CRED_LABEL="Логин Web-SSH     : $TEMP_USER  |  Пароль: $PASS  (порт $SSH_PORT)"
fi

while true; do
  clear
  echo "============================================================================"
  echo "  [ГОТОВО] СЕАНС БЕЗОПАСНОЙ УДАЛЁННОЙ ПОМОЩИ REANE MESHNET АКТИВЕН (Linux)"
  echo "============================================================================"
  echo ""
  echo "  ПРОДИКТУЙТЕ СПЕЦИАЛИСТУ ЭТИ ДАННЫЕ:"
  echo "  +------------------------------------------------------------------------+"
  echo "  |  Карантин Mesh IP  : $MESH_IP"
  echo "  |  $CRED_LABEL"
  echo "  |  Защита Firewall   : ТОЛЬКО шлюз REANE ($RELAY_IP)"
  echo "  +------------------------------------------------------------------------+"
  echo ""
  echo "  [0] ЗАВЕРШИТЬ ПОМОЩЬ и полностью всё удалить (или Ctrl+C)"
  read -r -p "Ваш выбор (0 для выхода): " ACT
  [[ "$ACT" == "0" ]] && exit 0
done

# SIG # Begin signature block
# MIIM3wYJKoZIhvcNAQcCoIIM0DCCDMwCAQExDzANBglghkgBZQMEAgEFADALBgkq
# hkiG9w0BBwGgggpQMIIEojCCAoqgAwIBAgIUdCEoYlyzaebGy0C7ysV6LDXAL3ww
# DQYJKoZIhvcNAQELBQAwazELMAkGA1UEBhMCVUExFjAUBgNVBAoMDVJFQU5FIE5l
# dHdvcmsxHDAaBgNVBAsME1JFQU5FIFRydXN0IE5ldHdvcmsxJjAkBgNVBAMMHVJF
# QU5FIEVjb3N5c3RlbSBUcnVzdCBSb290IENBMB4XDTI2MTAyNDExNDkxNVoXDTMx
# MTAyMzExNTQxNVowdDELMAkGA1UEBhMCVUExFjAUBgNVBAoMDVJFQU5FIE5ldHdv
# cmsxJTAjBgNVBAsMHFJFQU5FIENvZGUgU2lnbmluZyBBdXRob3JpdHkxJjAkBgNV
# BAMMHVJFQU5FIE9mZmljaWFsIFJlbGVhc2UgU2lnbmVyMIIBIjANBgkqhkiG9w0B
# AQEFAAOCAQ8AMIIBCgKCAQEAvMnp8ULgyWh3qQP1YdiECvHPR+f9sZ3rxTMlj2UF
# Brx84LObTEkl7o4A/6S8ufvJtqJk4kRvYJXEWb6wySf9vKq+U7gVcJWoMOKeoHRm
# gzNRikenOJ5J+xTixW7hwHP9i02+39LQwB+/ISurwU6EYhZ5xugYgKdNjL4bXysP
# X8JSThcp/S+tlHKnhIarh59Fz48dxw4AiaYnwALXyGZ2ZumyU86H9vzs4w0ODW6X
# 5nYOoglpMb2Ae+s1t8lQWxAU4R/Soku8V9Z5Si6IPjZ0BzHNbH/uMilAFxPk2nHi
# aqPO9lbTb9ckUd+WYuUuBYiPgXUKSkVQ3BZcpDG6Cf7AAQIDAQABozUwMzAOBgNV
# HQ8BAf8EBAMCB4AwEwYDVR0lBAwwCgYIKwYBBQUHAwMwDAYDVR0TAQH/BAIwADAN
# BgkqhkiG9w0BAQsFAAOCAgEAxYfvnbBBR7UGAqn9uIBTkZVYj/riLKxhGwf9xovJ
# SSOaoR/3UScHy22Ih5C3nnWgV8+0b3S2Qjti+q+T2PZT+CjZPILhLp+7TT7xk5Vg
# A0MMr5EuFMaM0AYsUlZBY+vrTKWN1x+fJxSW6qtDv1r8kAyXx7g6rHSNFpWh+4T1
# /oj5/OtAxueRrbPR5mEtl03Blyv0OTnagSsKzBuGw3K/tcVs+P21PADD8aNROlps
# VAWevzUMwbW02s9L8tyDXOUkHc3ry/DERB5KmNbgTm/Yua+IlUVvbWpCRVJ8ZMOx
# iLSoOHdmXOTBalw7E1zx/vv7T1nBbzIYTaLHAojcXdOZ8WG7XzCuzoBvw2gbqd8a
# kQYh0yjUt4FkSLH6PvJxC7V3O6yzMp6zZgE41SEST0Dn517FivRECgpd6QPa8fpv
# lfj4HGpoBQ+5svnBhmx98yaXutETQdmPcMrFSvmuTbcm8KAcHfCQYUSjtkIP3WWE
# p82NsD6aG/FR+cFF/OADr+g3KnBGckZaGG/GSuN9qC/n4ZO/tJsyhGDMrZf0oo4u
# QjTTnQTcFHbWo1FXdpITAH0wXgX0eRdI6p4jMJPfTd3gNaTwiZs/LCO8j6LRADxA
# D7eU8OsiELqK3mZ7RtjoPEq/ZjQd/Xmc6q53MnCIj3ECNRF7r+cVKQOnHmmqXZ+B
# UcEwggWmMIIDjqADAgECAhRUZ/FS0x2MVxcglF8sFtWvR3RHxDANBgkqhkiG9w0B
# AQsFADBrMQswCQYDVQQGEwJVQTEWMBQGA1UECgwNUkVBTkUgTmV0d29yazEcMBoG
# A1UECwwTUkVBTkUgVHJ1c3QgTmV0d29yazEmMCQGA1UEAwwdUkVBTkUgRWNvc3lz
# dGVtIFRydXN0IFJvb3QgQ0EwHhcNMjYxMDE3MDgyOTU1WhcNMzYxMDE0MDgzNDU1
# WjBrMQswCQYDVQQGEwJVQTEWMBQGA1UECgwNUkVBTkUgTmV0d29yazEcMBoGA1UE
# CwwTUkVBTkUgVHJ1c3QgTmV0d29yazEmMCQGA1UEAwwdUkVBTkUgRWNvc3lzdGVt
# IFRydXN0IFJvb3QgQ0EwggIiMA0GCSqGSIb3DQEBAQUAA4ICDwAwggIKAoICAQDP
# 24QM6wdsBj2pD8paMf04X8EHNL2NUIN0Ccanv8gdsuyywlc12hIjJq4LQ8g6rUuK
# gKTDluRrpjTA0vwrz0KhnyqYTf42V+lybrnZHWnBzr13HZfeYnuoEAhB9lMWBpaQ
# DcnOQLi42/BVB0nsGDDuDbtvBRDZfLofpe/N/F9WbiL8hMtAsr4uDUNBc2Cau3Vj
# v9U8cIqtu+O3MC5opEvt4qM1PMYklXdDm+Sr1nW5nfL8i9ct2/0IXoKWGC5eVd1x
# SHyZqAogzvqDdmIFx+L5tJkrFXR5Jvq+Dn/te2qgYs52J9Eu07o5yO59c6ZKSYsN
# wubXkff6oP4Wohe1YvuQ5fBMaeE0vqu7dUSsjqReGRfPO7kpAidwe4Ornsud7BIs
# /PlTc57heTwHvfvY8XR/RDx7i9WxbmkvH8WaiJ6Hf5oHZVEeiKLG/UEymIDKa/J2
# BggUsOADEvOhV8NOViMeFcugL/BcKo9ekBb1NAdSx5Czl7wEFOL7mBNDWjSkUzW7
# uZtBXW8eTUMJqKNXgcv3Nomz6g5HNqVVs8NocnmUCbWdSgmSQEMuSv5dp/epDivp
# gaYjxwz70C6clcBUuWPbyAwwECxcBh3JFojc1QutBHnxS0EPIa/e7n060GXQ4sGe
# ao/QkkLoSDaTBEYhMCvx9nn3I8Oo3LLS3KRaEsekbwIDAQABo0IwQDAPBgNVHRMB
# Af8EBTADAQH/MA4GA1UdDwEB/wQEAwIBhjAdBgNVHQ4EFgQUEgAewy37m2q25xCo
# VTaWf4aFfoIwDQYJKoZIhvcNAQELBQADggIBABh74xrsKI/Np+bzb07aK92ZGKeS
# jQXKkeTdJo4EszlrjTr0qFW6L7yK7tWBO+eJcj1yFckg+gciahBYOBKRGv0nWPcu
# cwMOwo/MUSd9aoe2DkV75LKkRfVCk6NvlqQKW9EOkEinsBhx3NRJtBcurJfXb1Xn
# wJT1KSXR/kOn5IsLkYiM43agK7JtQ443dHEac9YDedg5SGRAap0njPimHwvIXOEk
# XPRncHUatQjlLNJRbjl4GIYvPO7vV7QjbO3+Kg+XGS/j4pox83a6U3cS/mEvT0Cc
# LTLCYLVJNwNu3erRlSBXGWRjHn0TwautQ73TCIP7Hde5V46Y1XPw25A0dNo+SjRy
# 87iUqVNoh0daFpBt2dSw4NebtMgGJUAAYtyLOFljj63ewDztVNb5d+Wvk+p+Y7y1
# TZLfIA5vHIIcbBaW8mUVDTcGFEB4gRmz7snsQlBN5QeBwkIRBVN1f9+vIUNZiIwy
# R3THBvsjnQvVVkDGWafjpRqNMSV9wzhO9kQQj2mavssPSUPMja5gcfdwsuMe9bdS
# /5dvqF3NdVWQv15HXBFUzWrbNsvj9KiQJJtG/7DiWJ2d237N35zSwFBPdAldJOVY
# A8WUOnYnuETqX/Kdszd5T15t+rUgoos/dS8Beyms+fU8jS37pgDMPXELz9Dnuikl
# 2Dg6QIIRMUW3d6ktMYICUzCCAk8CAQEwgYMwazELMAkGA1UEBhMCVUExFjAUBgNV
# BAoMDVJFQU5FIE5ldHdvcmsxHDAaBgNVBAsME1JFQU5FIFRydXN0IE5ldHdvcmsx
# JjAkBgNVBAMMHVJFQU5FIEVjb3N5c3RlbSBUcnVzdCBSb290IENBAhR0IShiXLNp
# 5sbLQLvKxXosNcAvfDANBglghkgBZQMEAgEFAKCBoTAYBgkqhkiG9w0BCQMxCwYJ
# KoZIhvcNAQcBMBwGCSqGSIb3DQEJBTEPFw0yNjEyMDIyMzE1MzVaMC8GCSqGSIb3
# DQEJBDEiBCBy13ERzMT1ZIDQaXdGVBwaPH8Utu24nOfQrDW3RWoGJzA2BgkqhkiG
# 9w0BCQ8xKTAnMAsGCWCGSAFlAwQBKjALBglghkgBZQMEARYwCwYJYIZIAWUDBAEC
# MA0GCSqGSIb3DQEBAQUABIIBAHse+XIK9vRKu5nrj7PFaVXsrmsQqd71NVJvC0pX
# 7UZbY3YBX7XhPDZ/wQY2W3Nn8wjWxakOzuyVwETFSTr1ggTWl4ZzS/owYCvivmFb
# pYuwSmXlXMc/B3rfMIYk8ZfhGRI0mFyt/6UjchBnx2eq9A7aLxjwFG+TH8gL/X1j
# ojOT8JwhjwnvlxR778VZEiiVYOj4TrNa3sKtpX5zKZJUMYRyT8MMC6XY7d8i/f6n
# ez0fRj8jlK1GWLvoHx5Tbd5XoxVvF4pS0gJ1m0qfvnyhola5c+bgzcbq7cGtG4iF
# iMdAHkzg+OIQjkwkQ2ljtJb+x/8SeLtwpbjR8Rmgk5JJ7yo=
# SIG # End signature block
