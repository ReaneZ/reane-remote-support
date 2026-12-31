# REANE MeshNet Zero-Trust Remote Support (Windows & Linux)

[![REANE Trust](https://img.shields.io/badge/REANE_Trust-Signed_CMS-10b981?style=for-the-badge)](https://trust.reane.com.ua/releases.html)
[![ClamAV](https://img.shields.io/badge/ClamAV_Enterprise-CLEAN-34d399?style=for-the-badge)](https://trust.reane.com.ua/releases.html)
[![License: MIT](https://img.shields.io/badge/License-MIT-38bdf8?style=for-the-badge)](./LICENSE)

Единый Open-Source репозиторий Zero-Trust агентов разовой удалённой поддержки **REANE MeshNet** для **Windows (v2.6.0)** и **Linux (v1.2.0)**.

## ⬇️ Скачать готовые комплекты

| Платформа | Версия | Основной портал (REANE Trust) | Резервное зеркало (GitHub Releases) | ClamAV | VirusTotal |
|---|---|---|---|---|---|
| **Windows 7/10/11** | `v2.6.0` | [⬇️ Trust ZIP](https://trust.reane.com.ua/api/verification/ecosystem/software/download/VRF-SW-RS2026?format=zip) ([Отчёт](https://trust.reane.com.ua/releases.html?app=remote-support-windows)) | [🐙 GitHub v2.6.0](https://github.com/ReaneZ/reane-remote-support/releases/tag/v2.6.0) | `CLEAN` | [2/60](https://www.virustotal.com/gui/file/e063de917c658e59a736120648d31fe0e43a1b72a0319cd004627db38d6341e4) |
| **Linux (Debian/Ubuntu/Fedora/Arch)** | `v1.2.0` | [⬇️ Trust ZIP](https://trust.reane.com.ua/api/verification/ecosystem/software/download/VRF-SW-RSLNX26?format=zip) ([Отчёт](https://trust.reane.com.ua/releases.html?app=remote-support-linux)) | [🐙 GitHub v1.2.0](https://github.com/ReaneZ/reane-remote-support/releases/tag/v1.2.0) | `CLEAN` | [0/62](https://www.virustotal.com/gui/file/53c3ae15212503689d1daf2da0aa61967307fbe6f042463de8ff16b282c9dcab) |

## 📁 Структура
- `windows/` — `REANE-Remote-Support.bat`, `Run-Remote-Support.cmd`, `Install-REANE-RootCA.cmd`, `SHA256SUMS.txt`
- `linux/` — `REANE-Remote-Support.sh`, `run-remote-support.sh`, `SHA256SUMS.txt`

## 🔒 Приватность
Открытый исходный код по лицензии [MIT](./LICENSE). Лаунчеры поддерживают opt-out телеметрии `REANE_NO_TELEMETRY=1`.
