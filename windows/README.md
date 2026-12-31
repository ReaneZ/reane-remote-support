# REANE MeshNet Remote Support (Windows) v2.6.0

REANE MeshNet Zero-Trust Remote Support v2.6.0 (Windows) — защищённый скрипт удалённой помощи без постоянного доступа. Создаёт изолированную рабочую папку (ACL только SYSTEM/Admin), использует одноразовый 6-значный код (HMAC-SHA256), проверяет SHA-256 и цифровую подпись загружаемых компонентов, поднимает временный сеанс исключительно поверх зашифрованного туннеля NetBird и полностью удаляет все временные файлы и службы по завершении.

## Защита целостности REANE Trust
Каждый запуск автоматически проверяет цифровую подпись Authenticode/PKCS#7, наличие корневого сертификата REANE Root CA и совпадение SHA-256 с официальным релизом. При модификации файла запуск блокируется с предупреждением.

- Официальная страница: https://trust.reane.com.ua/releases.html?app=remote-support-windows
- GitHub: https://github.com/ReaneZ/reane-remote-support
- Лицензия: MIT
