# REANE MeshNet Remote Support (Linux) v1.2.0

REANE MeshNet Zero-Trust Remote Support v1.2.0 (Linux) — автономный Bash-скрипт для безопасной временной удалённой помощи на Linux-рабочих станциях и серверах. Генерирует 6-значный одноразовый код, запускает x11vnc с файлом паролей 0600 (пароль никогда не попадает в ps), поднимает изолированный sshd без TCP-форвардинга (MaxAuthTries 3), ограничивает доступ правилами iptables строго на узел оператора MeshNet и автоматически зачищает всё по завершении.

## Защита целостности REANE Trust
Каждый запуск автоматически проверяет цифровую подпись Authenticode/PKCS#7, наличие корневого сертификата REANE Root CA и совпадение SHA-256 с официальным релизом. При модификации файла запуск блокируется с предупреждением.

- Официальная страница: https://trust.reane.com.ua/releases.html?app=remote-support-linux
- GitHub: https://github.com/ReaneZ/reane-remote-support
- Лицензия: MIT
