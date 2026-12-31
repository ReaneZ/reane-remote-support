# REANE MeshNet Remote Support (Linux) v1.2.0

REANE MeshNet Zero-Trust Remote Support v1.2.0 (Linux) — автономный Bash-скрипт для безопасной временной удалённой помощи на Linux-рабочих станциях и серверах. Генерирует 6-значный одноразовый код, запускает x11vnc с файлом паролей 0600 (пароль никогда не попадает в ps), поднимает изолированный sshd без TCP-форвардинга (MaxAuthTries 3), ограничивает доступ правилами iptables строго на узел оператора MeshNet и автоматически зачищает всё по завершении.

## Быстрый запуск
1. Скачайте REANE-Remote-Support-v1.2.0-Linux.zip и распакуйте командой unzip REANE-Remote-Support-v1.2.0-Linux.zip -d reane-support.
2. Выполните bash reane-support/run-remote-support.sh (или напрямую sudo bash reane-support/REANE-Remote-Support.sh).
3. Передайте оператору одноразовый 6-значный код. По нажатию Ctrl+C сеанс и правила iptables удаляются автоматически.

## Проверка подписи и официальная страница
- REANE Trust: https://trust.reane.com.ua/releases.html?app=remote-support-linux
- GitHub: https://github.com/ReaneZ/reane-remote-support
- Лицензия: MIT
- Телеметрия: анонимный счётчик запусков без PII (отключается переменной REANE_NO_TELEMETRY=1)
