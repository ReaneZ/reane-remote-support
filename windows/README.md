# REANE MeshNet Remote Support (Windows) v2.6.0

REANE MeshNet Zero-Trust Remote Support v2.6.0 (Windows) — защищённый скрипт удалённой помощи без постоянного доступа. Создаёт изолированную рабочую папку (ACL только SYSTEM/Admin), использует одноразовый 6-значный код (HMAC-SHA256), проверяет SHA-256 и цифровую подпись загружаемых компонентов, поднимает временный сеанс исключительно поверх зашифрованного туннеля NetBird и полностью удаляет все временные файлы и службы по завершении.

## Быстрый запуск
1. Скачайте REANE-Remote-Support-v2.6.0-Windows.zip и распакуйте архив.
2. Запустите Run-Remote-Support.cmd (или напрямую REANE-Remote-Support.bat) от имени администратора.
3. Сообщите специалисту поддержки одноразовый 6-значный код сеанса. После завершения нажмите [0] для полной очистки.

## Проверка подписи и официальная страница
- REANE Trust: https://trust.reane.com.ua/releases.html?app=remote-support-windows
- GitHub: https://github.com/ReaneZ/reane-remote-support
- Лицензия: MIT
- Телеметрия: анонимный счётчик запусков без PII (отключается переменной REANE_NO_TELEMETRY=1)
