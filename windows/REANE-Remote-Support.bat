@echo off
chcp 65001 >nul 2>&1
setlocal EnableExtensions EnableDelayedExpansion
title REANE MeshNet — Безопасная удалённая помощь v2.4 (Карантин)

:: ============================================================================
:: REANE MeshNet — Universal Zero-Trust Remote Support Script v2.4
:: Signed by: REANE Code Signing Authority (REANE Ecosystem Trust Root CA)
:: Compatible with: Windows 11, Windows 10, Windows 8.1/7 SP1 (x64 / ARM64 / x86)
:: Security: Explicit informed consent, optional pinned Root CA with consent,
::           6-digit one-time code OR Setup Key, local REANE MSI mirror with
::           mandatory Pinned SHA-256 verification, native NetBird isolated
::           profile ('reane-support'), temporary random 8-char VNC code with
::           backup/restore, strict Windows Firewall (100.76.152.134 ONLY),
::           built-in Express Virus Diagnostics [3], 1-key full cleanup [0].
:: Official docs & policy : https://meshnet.reane.com.ua/mesh-help/remote-support
:: Cryptographic verify   : https://trust.reane.com.ua/verify/VRF-SW-RS2026
:: ============================================================================

set "MGMT_URL=https://access.auth.pu.reane.com.ua"
set "REDEEM_URL=https://meshnet.reane.com.ua/api/remote-support/redeem-code"
set "MIRROR_BASE=https://meshnet.reane.com.ua/static/tools/mirror"
set "RELAY_IP=100.76.152.134"
set "VNC_PORT=5900"
set "FW_RULE=REANE-Remote-Support-VNC"
set "WORK_DIR=%ProgramData%\REANE-Support"
set "STATE_FILE=%WORK_DIR%\state.cmd"
set "NB_DATA_DIR=%ProgramData%\NetBird"
set "TVNC_REG_BAK=%WORK_DIR%\tvnc_backup.reg"
set "NB_TEMP_PROFILE=reane-support"

set "NB_VER=0.84.1"
set "TVNC_VER=2.8.91"

:: Pinned SHA-256 hashes of official ClamAV-verified MSI packages (Supply-Chain Protection!)
set "NB_SHA_AMD64=907FFE976C2BE350B814DE1DF9F5AEA5039D97AEAED1CE3A7C6E2786C2CCE7E8"
set "NB_SHA_ARM64=773903050AD8956BE58C055219CFF6BF187DDB5020C7DF63458DD93E9A17FD58"
set "TVNC_SHA_64=1E62D0C6A61EA0CBE8427C1ED4A926E84C53B0DA85BF97056BD2261A88AC8BF8"
set "TVNC_SHA_32=C01DDB25C8551FAD3181B82E87079D3864914B5854BF4EAAD3BC40D7186F4CA0"

:: Pinned REANE Ecosystem Trust Root CA (verified before optional install!)
set "REANE_CA_URL=https://trust.reane.com.ua/api/verification/ecosystem/ca.crt"
set "REANE_CA_FILE=%WORK_DIR%\reane_ecosystem_root_ca.crt"
set "REANE_CA_THUMB=11E7E4087D771BE3FF4582C8E8045680A966ABDB"
set "REANE_CA_SHA256=75EC24FAE324F957423F6BE531420910BF1F5B1434DB38F6951F74794B14F69C"

:: ----------------------------------------------------------------------------
:: 1. CHECK ADMINISTRATOR PRIVILEGES (AUTO-ELEVATE VIA UAC IF NEEDED)
:: ----------------------------------------------------------------------------
net session >nul 2>&1
if not "%errorlevel%"=="0" (
    echo.
    echo [REANE] Требуются права администратора для безопасной настройки и удаления.
    echo [REANE] Запрашиваем подтверждение UAC...
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath 'cmd.exe' -ArgumentList '/c \"\"%~f0\"\"' -Verb RunAs" >nul 2>&1
    if not "%errorlevel%"=="0" (
        echo.
        echo [ОШИБКА] Нажмите правой кнопкой мыши по файлу REANE-Remote-Support.bat
        echo          и выберите "Запуск от имени администратора".
        echo.
        pause
    )
    exit /b 0
)

if not exist "%WORK_DIR%" mkdir "%WORK_DIR%" >nul 2>&1
icacls "%WORK_DIR%" /inheritance:r /grant:r "*S-1-5-32-544:(OI)(CI)F" /grant:r "*S-1-5-18:(OI)(CI)F" >nul 2>&1

:: Detect CPU architecture (x64 / ARM64 / x86)
set "ARCH=x64"
if /I "%PROCESSOR_ARCHITECTURE%"=="ARM64" set "ARCH=arm64"
if /I "%PROCESSOR_ARCHITEW6432%"=="ARM64" set "ARCH=arm64"
if /I "%PROCESSOR_ARCHITECTURE%"=="x86" (
    if "%PROCESSOR_ARCHITEW6432%"=="" set "ARCH=x86"
)

:: Detect Windows NT version
set "WIN_VER=unknown"
for /f "tokens=2 delims=[]" %%v in ('ver') do set "WIN_VER=%%v"
set "IS_WIN7=0"
echo !WIN_VER! | findstr /C:"6.1." >nul 2>&1 && set "IS_WIN7=1"

:: Locate executables
set "NB_EXE=%ProgramFiles%\NetBird\netbird.exe"
set "TVNC_EXE=%ProgramFiles%\TightVNC\tvnserver.exe"
if not exist "!TVNC_EXE!" if exist "%ProgramFiles(x86)%\TightVNC\tvnserver.exe" set "TVNC_EXE=%ProgramFiles(x86)%\TightVNC\tvnserver.exe"

:: Default state flags
set "CA_WAS_INSTALLED=0"
set "CA_INSTALLED_BY_SCRIPT=0"
set "CA_KEEP_AFTER=0"
set "NB_ORIG_PROFILE="
set "NB_USED_TEMP_PROFILE=0"
set "TVNC_REG_BACKED_UP=0"

:: ----------------------------------------------------------------------------
:: 2. RECOVER PREVIOUS ACTIVE SESSION (E.G. AFTER REBOOT)
:: ----------------------------------------------------------------------------
if exist "%STATE_FILE%" (
    call "%STATE_FILE%"
    cls
    echo ============================================================================
    echo   REANE MeshNet — Обнаружен активный сеанс удалённой помощи
    echo ============================================================================
    echo.
    echo   Если вы перезагружали компьютер или закрывали окно ранее,
    echo   вы можете продолжить сеанс, запустить диагностику [3] или нажать [0].
    echo.
    goto :control_menu
)

:: ----------------------------------------------------------------------------
:: 3. INFORMED CONSENT & SECURITY AGREEMENT
:: ----------------------------------------------------------------------------
cls
echo ============================================================================
echo   REANE MeshNet — БЕЗОПАСНАЯ УДАЛЁННАЯ ПОМОЩЬ v2.4 (КАРАНТИННЫЙ РЕЖИМ)
echo ============================================================================
echo.
echo   Система    : !WIN_VER! ^(!ARCH!^)
echo   Подпись    : REANE Code Signing Authority ^(REANE Trust: VRF-SW-RS2026^)
echo   Паспорт    : https://trust.reane.com.ua/verify/VRF-SW-RS2026
echo   Инструкция : https://meshnet.reane.com.ua/mesh-help/remote-support
echo.
echo   СОГЛАШЕНИЕ И УСЛОВИЯ БЕЗОПАСНОСТИ:
echo   1. На время помощи устанавливаются ^(или временно переключаются^) компоненты
echo      с обязательной проверкой контрольных сумм SHA-256:
echo      - REANE MeshNet ^(NetBird^) — изолированный односторонний карантин;
echo      - TightVNC Server — просмотр экрана со случайным одноразовым кодом.
echo   2. Порт VNC ^(5900^) откроется в Брандмауэре Windows СТРОГО ТОЛЬКО
echo      для защищённого шлюза REANE ^(%RELAY_IP%^). Из Wi-Fi и интернета
echo      порт полностью закрыт.
echo   3. Вы видите все действия специалиста на экране в реальном времени.
echo      Буфер обмена заблокирован на шлюзе ^(DLP^), на экран специалиста
echo      накладывается водяной знак, доступ без вашего 8-значного кода невозможен.
echo   4. В любой момент введите 0 и нажмите Enter — порт закроется мгновенно,
echo      временные компоненты удалятся, а существующие NetBird/TightVNC
echo      автоматически восстановятся в исходное состояние.
echo.
set "CONSENT="
set /p "CONSENT=Введите ДА (или YES) и нажмите Enter для согласия, либо 0 для выхода: "
if /I "!CONSENT!"=="0" exit /b 0
if /I not "!CONSENT!"=="ДА" if /I not "!CONSENT!"=="YES" if /I not "!CONSENT!"=="Y" (
    echo.
    echo [ОТМЕНА] Согласие не подтверждено. Никаких изменений на компьютере не внесено.
    pause
    exit /b 0
)

set "NB_WAS_INSTALLED=0"
if exist "%NB_EXE%" set "NB_WAS_INSTALLED=1"
set "TVNC_WAS_INSTALLED=0"
if exist "%TVNC_EXE%" set "TVNC_WAS_INSTALLED=1"
set "CA_WAS_INSTALLED=0"
certutil -verifystore Root %REANE_CA_THUMB% >nul 2>&1 && set "CA_WAS_INSTALLED=1"

:: ----------------------------------------------------------------------------
:: 3B. OPTIONAL ROOT CA CERTIFICATE CONSENT
:: ----------------------------------------------------------------------------
set "CA_CHOICE=3"
if "!CA_WAS_INSTALLED!"=="1" (
    echo.
    echo [REANE Trust] Корневой сертификат REANE Ecosystem Trust Root CA уже установлен
    echo               на этом ПК ранее ^(после завершения сеанса он удалён НЕ будет^).
    timeout /t 2 /nobreak >nul
) else (
    cls
    echo ============================================================================
    echo   ДОПОЛНИТЕЛЬНОЕ СОГЛАШЕНИЕ — СЕРТИФИКАТ REANE TRUST ^(ОПЦИОНАЛЬНО^)
    echo ============================================================================
    echo.
    echo   Перед началом установки скрипт предлагает установить корневой сертификат
    echo   центра сертификации REANE Trust для проверки официальных сервисов и подписей:
    echo.
    echo   Издатель  : REANE Ecosystem Trust Root CA ^(O=REANE Network, C=UA^)
    echo   SHA-1     : %REANE_CA_THUMB%
    echo   SHA-256   : %REANE_CA_SHA256%
    echo   Источник  : %REANE_CA_URL%
    echo   Паспорт   : https://trust.reane.com.ua/verify/VRF-SW-RS2026
    echo.
    echo   ЮРИДИЧЕСКИЕ УСЛОВИЯ И ГАРАНТИИ БЕЗОПАСНОСТИ:
    echo   - Установка сертификата ПОЛНОСТЬЮ ДОБРОВОЛЬНА. Удалённая помощь работает
    echo     в полном объёме и БЕЗ установки сертификата!
    echo   - Перед добавлением скрипт сверяет криптографический SHA-256 отпечаток
    echo     файла; при любом несовпадении установка сертификата блокируется.
    echo   - При выборе варианта [1] сертификат будет АВТОМАТИЧЕСКИ УДАЛЁН из
    echo     хранилища Windows при нажатии 0 ^(Завершить помощь^).
    echo.
    echo   Согласны ли вы установить корневой сертификат REANE Ecosystem Trust Root CA?
    echo     [1] ДА, согласен — установить ВРЕМЕННО ^(удалить автоматически по [0]^)
    echo     [2] ДА, согласен — установить и ОСТАВИТЬ в системе после сеанса
    echo     [3] НЕТ, не согласен — пропустить ^(рекомендуется, если сомневаетесь^)
    echo.
    set /p "CA_CHOICE=Ваш выбор (1 / 2 / 3, по умолчанию 3 — не устанавливать): "
    if "!CA_CHOICE!"=="" set "CA_CHOICE=3"
)

:: Select mirrored + upstream URLs and Pinned SHA-256 by CPU architecture
set "NB_MSI=%WORK_DIR%\netbird_setup.msi"
set "TVNC_MSI=%WORK_DIR%\tightvnc_setup.msi"

if /I "%ARCH%"=="arm64" (
    set "NB_MIRROR=%MIRROR_BASE%/netbird_%NB_VER%_arm64.msi"
    set "NB_URL=https://github.com/netbirdio/netbird/releases/download/v%NB_VER%/netbird_installer_%NB_VER%_windows_arm64.msi"
    set "NB_EXPECTED_SHA=%NB_SHA_ARM64%"
    set "TVNC_MIRROR=%MIRROR_BASE%/tightvnc_%TVNC_VER%_64bit.msi"
    set "TVNC_URL=https://www.tightvnc.com/download/%TVNC_VER%/tightvnc-%TVNC_VER%-gpl-setup-64bit.msi"
    set "TVNC_EXPECTED_SHA=%TVNC_SHA_64%"
) else if /I "%ARCH%"=="x86" (
    set "NB_MIRROR="
    set "NB_URL="
    set "NB_EXPECTED_SHA="
    set "TVNC_MIRROR=%MIRROR_BASE%/tightvnc_%TVNC_VER%_32bit.msi"
    set "TVNC_URL=https://www.tightvnc.com/download/%TVNC_VER%/tightvnc-%TVNC_VER%-gpl-setup-32bit.msi"
    set "TVNC_EXPECTED_SHA=%TVNC_SHA_32%"
) else (
    set "NB_MIRROR=%MIRROR_BASE%/netbird_%NB_VER%_amd64.msi"
    set "NB_URL=https://github.com/netbirdio/netbird/releases/download/v%NB_VER%/netbird_installer_%NB_VER%_windows_amd64.msi"
    set "NB_EXPECTED_SHA=%NB_SHA_AMD64%"
    set "TVNC_MIRROR=%MIRROR_BASE%/tightvnc_%TVNC_VER%_64bit.msi"
    set "TVNC_URL=https://www.tightvnc.com/download/%TVNC_VER%/tightvnc-%TVNC_VER%-gpl-setup-64bit.msi"
    set "TVNC_EXPECTED_SHA=%TVNC_SHA_64%"
)

if "%IS_WIN7%"=="1" (
    echo.
    echo [ВНИМАНИЕ — Windows 7] Современный клиент NetBird %NB_VER% требует Windows 10/11 ^(64-bit^).
    echo Если установка NetBird завершится ошибкой, ознакомьтесь со справкой:
    echo https://meshnet.reane.com.ua/mesh-help/remote-support
    echo.
)
if /I "%ARCH%"=="x86" (
    if "%NB_WAS_INSTALLED%"=="0" (
        echo.
        echo [ВНИМАНИЕ] Обнаружена 32-битная Windows ^(x86^). Клиент NetBird требует 64-bit Windows.
        pause
        exit /b 1
    )
)

call :save_state

if "!CA_WAS_INSTALLED!"=="0" (
    if "!CA_CHOICE!"=="1" set "CA_KEEP_AFTER=0"
    if "!CA_CHOICE!"=="2" set "CA_KEEP_AFTER=1"
    if "!CA_CHOICE!"=="1" call :install_reane_ca
    if "!CA_CHOICE!"=="2" call :install_reane_ca
    if not "!CA_CHOICE!"=="1" if not "!CA_CHOICE!"=="2" (
        echo.
        echo [REANE Trust] Установка корневого сертификата пропущена по выбору пользователя.
    )
)
call :save_state

:: ----------------------------------------------------------------------------
:: 4. STEP 1 — INSTALL NETBIRD (PINNED SHA-256 MIRROR) OR TEMP NATIVE PROFILE
:: ----------------------------------------------------------------------------
echo.
echo [Шаг 1/4] Подготовка изолированного канала REANE MeshNet ^(NetBird^)...
if "%NB_WAS_INSTALLED%"=="1" (
    call :prepare_netbird_temp_profile
) else (
    echo   - Загрузка проверенного пакета NetBird v%NB_VER% ^(%ARCH%^) с зеркала REANE...
    call :download_verified_msi "%NB_MIRROR%" "%NB_URL%" "%NB_MSI%" "%NB_EXPECTED_SHA%"
    if not "!_MSI_OK!"=="1" (
        echo [ОШИБКА БЕЗОПАСНОСТИ] Не удалось скачать или проверить SHA-256 пакета NetBird!
        goto :cleanup_on_error
    )
    echo   - SHA-256 подтверждён! Тихая установка NetBird ^(15-30 секунд^)...
    msiexec /i "%NB_MSI%" /qn /norestart
    if not exist "%NB_EXE%" (
        echo [ОШИБКА] Установка NetBird не завершилась.
        goto :cleanup_on_error
    )
    sc query NetBird >nul 2>&1 && net start NetBird >nul 2>&1
    timeout /t 2 /nobreak >nul
    echo   - NetBird успешно установлен!
)

:ask_setup_key
echo.
echo ----------------------------------------------------------------------------
echo   Введите 6-значный КОД подключения от специалиста ^(например: 482-915^)
echo   или полный Setup Key и нажмите Enter ^(либо 0 для отмены^):
echo ----------------------------------------------------------------------------
set "USER_CODE="
set /p "USER_CODE=Код подключения: "
set "USER_CODE=!USER_CODE: =!"
if "!USER_CODE!"=="" goto :ask_setup_key
if /I "!USER_CODE!"=="0" goto :do_cleanup

set "SETUP_KEY="
set "CODE_DIGITS=!USER_CODE:-=!"
call :resolve_code_or_key "!USER_CODE!" "!CODE_DIGITS!"
if "!SETUP_KEY!"=="" goto :ask_setup_key

echo.
echo [Шаг 2/4] Подключение к изолированному карантину REANE MeshNet...
"%NB_EXE%" down >nul 2>&1
if "!NB_USED_TEMP_PROFILE!"=="1" (
    "%NB_EXE%" up --profile "%NB_TEMP_PROFILE%" --management-url "%MGMT_URL%" --setup-key "!SETUP_KEY!"
) else (
    "%NB_EXE%" up --management-url "%MGMT_URL%" --setup-key "!SETUP_KEY!"
)
if not "%errorlevel%"=="0" (
    echo.
    echo [ОШИБКА] Не удалось подключиться с этим ключом. Попробуйте снова.
    goto :ask_setup_key
)

timeout /t 4 /nobreak >nul
call :detect_mesh_ip

:: ----------------------------------------------------------------------------
:: 5. STEP 3 — GENERATE RANDOM 8-CHAR VNC CODE & INSTALL/CONFIGURE TIGHTVNC
:: ----------------------------------------------------------------------------
echo.
echo [Шаг 3/4] Подготовка лёгкого защищённого экрана TightVNC v%TVNC_VER%...
call :generate_vnc_code

if "%TVNC_WAS_INSTALLED%"=="1" (
    call :apply_temp_vnc_pass
) else (
    echo   - Загрузка проверенного пакета TightVNC v%TVNC_VER% с зеркала REANE...
    call :download_verified_msi "%TVNC_MIRROR%" "%TVNC_URL%" "%TVNC_MSI%" "%TVNC_EXPECTED_SHA%"
    if not "!_MSI_OK!"=="1" (
        echo [ОШИБКА БЕЗОПАСНОСТИ] Не удалось скачать или проверить SHA-256 пакета TightVNC!
        goto :cleanup_on_error
    )
    echo   - SHA-256 подтверждён! Тихая установка TightVNC в режиме службы Windows...
    msiexec /i "%TVNC_MSI%" /qn /norestart ADDLOCAL="Server" SERVER_REGISTER_AS_SERVICE=1 SERVER_ADD_FIREWALL_EXCEPTION=0 SERVER_ALLOW_SAS=1 SET_USEVNCAUTHENTICATION=1 VALUE_OF_USEVNCAUTHENTICATION=1 SET_PASSWORD=1 VALUE_OF_PASSWORD=!VNC_PASS! SET_ACCEPTHTTPCONNECTIONS=1 VALUE_OF_ACCEPTHTTPCONNECTIONS=0 SET_ALLOWLOOPBACK=0 SET_USECONTROLAUTHENTICATION=1 VALUE_OF_USECONTROLAUTHENTICATION=1 SET_CONTROLPASSWORD=1 VALUE_OF_CONTROLPASSWORD=!VNC_ADMIN!
    timeout /t 2 /nobreak >nul
    net start tvnserver >nul 2>&1
    echo   - TightVNC установлен и запущен как служба Windows!
)

:: ----------------------------------------------------------------------------
:: 6. STEP 4 — STRICT WINDOWS FIREWALL RULE (ONLY 100.76.152.134 -> TCP 5900!)
:: ----------------------------------------------------------------------------
echo.
echo [Шаг 4/4] Настройка строгого правила Брандмауэра Windows...
netsh advfirewall firewall delete rule name="%FW_RULE%" >nul 2>&1
netsh advfirewall firewall add rule name="%FW_RULE%" dir=in action=allow protocol=TCP localport=%VNC_PORT% remoteip=%RELAY_IP% enable=yes >nul 2>&1
echo   - Порт %VNC_PORT%/TCP открыт СТРОГО ТОЛЬКО для шлюза REANE ^(%RELAY_IP%^).

call :save_state

:: ----------------------------------------------------------------------------
:: 7. INTERACTIVE CONTROL CONSOLE
:: ----------------------------------------------------------------------------
:control_menu
call :detect_mesh_ip
set "CA_STATUS_TXT=Не устанавливался (отказ пользователя)"
if "!CA_WAS_INSTALLED!"=="1" set "CA_STATUS_TXT=Был установлен ранее (не трогается)"
if "!CA_INSTALLED_BY_SCRIPT!"=="1" (
    if "!CA_KEEP_AFTER!"=="1" (
        set "CA_STATUS_TXT=Установлен REANE Trust Root CA (сохранится)"
    ) else (
        set "CA_STATUS_TXT=Установлен временно (удалится по [0])"
    )
)
cls
echo ============================================================================
echo   [ГОТОВО] СЕАНС БЕЗОПАСНОЙ УДАЛЁННОЙ ПОМОЩИ REANE MESHNET АКТИВЕН
echo ============================================================================
echo.
echo   ПРОДИКТУЙТЕ СПЕЦИАЛИСТУ ЭТОТ ОДНОРАЗОВЫЙ КОД VNC:
echo   +------------------------------------------------------------------------+
echo   ^|  Карантин Mesh IP : !MESH_IP!
echo   ^|  Код VNC ^(разовый^): !VNC_PASS!
echo   ^|  Порт VNC         : %VNC_PORT% ^(открыт ТОЛЬКО для %RELAY_IP%^)
echo   ^|  Сертификат REANE : !CA_STATUS_TXT!
echo   +------------------------------------------------------------------------+
echo.
echo   Безопасность:
echo   - Вы видите все действия специалиста на экране в реальном времени.
echo   - Буфер обмена заблокирован ^(DLP^), на экран специалиста нанесён водяной знак.
echo   - Не закрывайте это окно до окончания помощи ^(или запустите файл снова^).
echo.
echo   Выберите действие и нажмите Enter:
echo     [1] Обновить и показать Mesh IP / статус ещё раз
echo     [2] Перезапустить службы NetBird и TightVNC ^(если пропала связь^)
echo     [3] Экспресс-диагностика безопасности и проверка на вирусы
echo     [0] ЗАВЕРШИТЬ ПОМОЩЬ — немедленно отключиться и всё очистить/восстановить
echo.
set "ACT="
set /p "ACT=Ваш выбор (0 / 1 / 2 / 3): "
if "!ACT!"=="0" goto :do_cleanup
if "!ACT!"=="1" goto :control_menu
if "!ACT!"=="2" (
    echo.
    echo [REANE] Перезапуск служб NetBird и TightVNC...
    net stop tvnserver >nul 2>&1
    net start tvnserver >nul 2>&1
    net stop NetBird >nul 2>&1
    net start NetBird >nul 2>&1
    timeout /t 3 /nobreak >nul
    goto :control_menu
)
if "!ACT!"=="3" call :virus_diagnostics_menu
goto :control_menu

:: ----------------------------------------------------------------------------
:: 8. COMPLETE SAFE CLEANUP & RESTORE (TRIGGERED BY 0 + ENTER)
:: ----------------------------------------------------------------------------
:cleanup_on_error
echo.
echo [REANE] Выполняется безопасный откат изменений...

:do_cleanup
cls
echo ============================================================================
echo   REANE MeshNet — ЗАВЕРШЕНИЕ ПОМОЩИ И ПОЛНАЯ БЕЗОПАСНАЯ ОЧИСТКА
echo ============================================================================
echo.

echo [1/6] Мгновенное закрытие порта %VNC_PORT% в Брандмауэре Windows...
netsh advfirewall firewall delete rule name="%FW_RULE%" >nul 2>&1

echo [2/6] Остановка экрана TightVNC...
net stop tvnserver >nul 2>&1
taskkill /F /IM tvnserver.exe >nul 2>&1

echo [3/6] Отключение и отзыв карантинного устройства из REANE MeshNet...
call :cleanup_or_restore_netbird

echo [4/6] Удаление временного TightVNC ^(или восстановление исходного пароля^)...
call :cleanup_or_restore_tvnc

echo [5/6] Проверка временного сертификата REANE Ecosystem Trust Root CA...
if "!CA_INSTALLED_BY_SCRIPT!"=="1" (
    if "!CA_WAS_INSTALLED!"=="0" (
        if "!CA_KEEP_AFTER!"=="0" (
            certutil -delstore Root %REANE_CA_THUMB% >nul 2>&1
            echo   - Временный корневой сертификат REANE Trust полностью удалён из Windows.
        ) else (
            echo   - Корневой сертификат REANE Trust оставлен в системе по вашему выбору [2].
        )
    )
) else (
    echo   - Сертификат не устанавливался этим скриптом — изменений в хранилище нет.
)

echo [6/6] Удаление временных файлов сеанса...
if exist "%WORK_DIR%" rmdir /s /q "%WORK_DIR%" >nul 2>&1
if exist "%USERPROFILE%\Desktop\REANE-Security-Report.txt" del /f /q "%USERPROFILE%\Desktop\REANE-Security-Report.txt" >nul 2>&1

echo.
echo ============================================================================
echo   [ГОТОВО] СЕАНС ЗАВЕРШЁН БЕЗОПАСНО!
echo   - Порт %VNC_PORT% закрыт в Брандмауэре Windows.
echo   - Временный карантин и разовый код VNC полностью удалены.
echo   - Если NetBird/TightVNC были установлены ранее — исходный профиль возвращён.
echo ============================================================================
echo.
pause
exit /b 0

:: ============================================================================
:: HELPER SUBROUTINES (ALL TOP-LEVEL FOR 100% CMD.EXE PARSER SAFETY)
:: ============================================================================
:resolve_code_or_key
set "_RAW_IN=%~1"
set "_DIGITS=%~2"
:: Check if exactly 6 digits (short one-time code XXX-XXX)
echo !_DIGITS! | findstr /R "^[0-9][0-9][0-9][0-9][0-9][0-9]$" >nul 2>&1
if "%errorlevel%"=="0" (
    echo.
    echo [REANE] Обмен одноразового 6-значного кода по защищённому каналу HTTPS...
    set "_REDEEM_OUT="
    for /f "usebackq delims=" %%r in (`powershell -NoProfile -ExecutionPolicy Bypass -Command "try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 -bor 3072 } catch {}; try { $b = @{ code = '!_DIGITS!'; hostname = $env:COMPUTERNAME; platform = 'windows' } | ConvertTo-Json -Compress; $r = Invoke-RestMethod -Uri '%REDEEM_URL%' -Method Post -ContentType 'application/json' -Body $b -TimeoutSec 15; if ($r.ok -and $r.setup_key) { Write-Output ('OK:' + $r.setup_key) } else { Write-Output ('ERR:' + $r.detail) } } catch { $msg = $_.Exception.Message; try { $sr = New-Object IO.StreamReader($_.Exception.Response.GetResponseStream()); $j = $sr.ReadToEnd() | ConvertFrom-Json; if ($j.detail) { $msg = $j.detail } } catch {}; Write-Output ('ERR:' + $msg) }" 2^>nul`) do set "_REDEEM_OUT=%%r"
    if "!_REDEEM_OUT:~0,3!"=="OK:" (
        set "SETUP_KEY=!_REDEEM_OUT:~3!"
        echo   - Код подтверждён! Получен одноразовый карантинный ключ подключения.
        exit /b 0
    ) else (
        echo   - [ОШИБКА КОДА] !_REDEEM_OUT:~4!
        echo     Попросите специалиста обновить 6-значный код или передать полный Setup Key.
        set "SETUP_KEY="
        exit /b 1
    )
)
:: Otherwise treat as classic full NetBird Setup Key
set "SETUP_KEY=!_RAW_IN!"
exit /b 0

:download_verified_msi
set "_M_URL=%~1"
set "_U_URL=%~2"
set "_M_OUT=%~3"
set "_M_SHA=%~4"
set "_MSI_OK=0"
if not "%_M_URL%"=="" (
    call :download_file "%_M_URL%" "%_M_OUT%"
    call :verify_file_sha256 "%_M_OUT%" "%_M_SHA%"
    if "!_SHA_OK!"=="1" (
        set "_MSI_OK=1"
        exit /b 0
    )
    if exist "%_M_OUT%" del /f /q "%_M_OUT%" >nul 2>&1
    echo   - Зеркало недоступно или хэш не совпал — пробуем официальный источник...
)
if not "%_U_URL%"=="" (
    call :download_file "%_U_URL%" "%_M_OUT%"
    call :verify_file_sha256 "%_M_OUT%" "%_M_SHA%"
    if "!_SHA_OK!"=="1" (
        set "_MSI_OK=1"
        exit /b 0
    )
    if exist "%_M_OUT%" del /f /q "%_M_OUT%" >nul 2>&1
)
exit /b 1

:verify_file_sha256
set "_VF=%~1"
set "_EXP=%~2"
set "_SHA_OK=0"
if not exist "%_VF%" exit /b 1
set "_GOT_SHA="
for /f "skip=1 delims=" %%h in ('certutil -hashfile "%_VF%" SHA256 2^>nul') do (
    if not defined _GOT_SHA (
        set "_L=%%h"
        set "_L=!_L: =!"
        echo !_L! | findstr /R "^[0-9A-Fa-f][0-9A-Fa-f]" >nul 2>&1 && set "_GOT_SHA=!_L!"
    )
)
if /I "!_GOT_SHA!"=="%_EXP%" (
    set "_SHA_OK=1"
    exit /b 0
)
echo   [БЕЗОПАСНОСТЬ] SHA-256 файла НЕ СОВПАЛ! Файл удалён.
echo     Ожидалось : %_EXP%
echo     Получено  : !_GOT_SHA!
exit /b 1

:virus_diagnostics_menu
cls
echo ============================================================================
echo   REANE MeshNet — ЭКСПРЕСС-ДИАГНОСТИКА БЕЗОПАСНОСТИ И ПРОВЕРКА НА ВИРУСЫ
echo ============================================================================
echo.
echo   Все действия выполняются ЛОКАЛЬНО на этом ПК только по вашему выбору:
echo     [1] Собрать отчёт безопасности ^(автозагрузка, службы, задачи, порты, Defender^)
echo     [2] Запустить быструю проверку Windows Defender ^(Quick Scan^)
echo     [3] Запустить полную проверку Windows Defender ^(Full Scan^)
echo     [4] Скачать и запустить Microsoft Safety Scanner ^(MSERT, официальный^)
echo     [0] Вернуться в главное меню сеанса
echo.
set "_DIAG="
set /p "_DIAG=Выберите действие (0 / 1 / 2 / 3 / 4): "
if "!_DIAG!"=="0" exit /b 0
if "!_DIAG!"=="1" (
    set "_RPT=%USERPROFILE%\Desktop\REANE-Security-Report.txt"
    echo.
    echo [REANE] Сбор отчёта безопасности ^(5 секунд^)...
    powershell -NoProfile -ExecutionPolicy Bypass -Command "$out = @(); $out += '=== REANE MESHNET EXPRESS SECURITY REPORT (' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ') ==='; $out += 'PC: ' + $env:COMPUTERNAME + ' | OS: ' + (Get-CimInstance Win32_OperatingSystem -EA SilentlyContinue).Caption; $out += ''; $out += '--- 1. WINDOWS DEFENDER STATUS ---'; try { $mp = Get-MpComputerStatus -EA Stop; $out += ('RealTimeProtection=' + $mp.RealTimeProtectionEnabled + ' | AntivirusEnabled=' + $mp.AntivirusEnabled + ' | SigUpdated=' + $mp.AntivirusSignatureLastUpdated + ' | QuickScanAgeDays=' + $mp.QuickScanAge) } catch { $out += 'Defender status unavailable (third-party AV or Win7)' }; $out += ''; $out += '--- 2. STARTUP PROGRAMS (HKLM/HKCU Run) ---'; @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run','HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run') | ForEach-Object { $k=$_; try { $p=Get-ItemProperty $k -EA SilentlyContinue; $p.PSObject.Properties | Where-Object { $_.Name -notlike 'PS*' } | ForEach-Object { $out += ($k + ' -> ' + $_.Name + ' = ' + $_.Value) } } catch {} }; $out += ''; $out += '--- 3. NON-MICROSOFT SCHEDULED TASKS (Enabled) ---'; try { Get-ScheduledTask -EA SilentlyContinue | Where-Object { $_.State -ne 'Disabled' -and $_.TaskPath -notlike '\Microsoft\*' } | Select-Object -First 30 | ForEach-Object { $out += ($_.TaskPath + $_.TaskName + ' [' + $_.State + ']') } } catch {}; $out += ''; $out += '--- 4. LISTENING TCP PORTS ---'; try { Get-NetTCPConnection -State Listen -EA SilentlyContinue | Select-Object -First 35 | ForEach-Object { $pn=(Get-Process -Id $_.OwningProcess -EA SilentlyContinue).ProcessName; $out += ($_.LocalAddress + ':' + $_.LocalPort + ' PID=' + $_.OwningProcess + ' (' + $pn + ')') } } catch {}; $out += ''; $out += '--- 5. DISK FREE SPACE ---'; Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Used -ne $null } | ForEach-Object { $out += ($_.Name + ': Free ' + [math]::Round($_.Free/1GB,2) + ' GB / Total ' + [math]::Round(($_.Used+$_.Free)/1GB,2) + ' GB') }; $out | Out-File -Encoding UTF8 -FilePath '%_RPT%'; $out | Select-Object -First 45"
    echo.
    echo [ГОТОВО] Полный отчёт сохранён на Рабочий стол: %_RPT%
    pause
    goto :virus_diagnostics_menu
)
if "!_DIAG!"=="2" (
    echo.
    echo [REANE] Обновление баз и запуск быстрой проверки Windows Defender...
    powershell -NoProfile -ExecutionPolicy Bypass -Command "try { Update-MpSignature -EA SilentlyContinue; Start-MpScan -ScanType QuickScan; Write-Host 'Quick Scan завершён!' } catch { Write-Host 'Не удалось запустить Defender (возможно установлен сторонний антивирус).' }"
    pause
    goto :virus_diagnostics_menu
)
if "!_DIAG!"=="3" (
    echo.
    echo [REANE] Запуск полной проверки Windows Defender ^(может занять 20-60 минут^)...
    powershell -NoProfile -ExecutionPolicy Bypass -Command "try { Update-MpSignature -EA SilentlyContinue; Start-MpScan -ScanType FullScan; Write-Host 'Full Scan завершён!' } catch { Write-Host 'Не удалось запустить Defender.' }"
    pause
    goto :virus_diagnostics_menu
)
if "!_DIAG!"=="4" (
    set "_MSERT=%WORK_DIR%\MSERT.exe"
    echo.
    echo [REANE] Загрузка официального Microsoft Safety Scanner ^(MSERT^)...
    call :download_file "https://go.microsoft.com/fwlink/?LinkId=212732" "%_MSERT%"
    if exist "%_MSERT%" (
        call :verify_microsoft_sig "%_MSERT%"
        if "!_MS_SIG_OK!"=="1" (
            echo   - Цифровая подпись Microsoft подтверждена! Запускаем MSERT...
            start "" "%_MSERT%"
        ) else (
            echo   - [БЕЗОПАСНОСТЬ] Цифровая подпись Microsoft НЕ подтверждена! Файл удалён.
            del /f /q "%_MSERT%" >nul 2>&1
        )
    ) else (
        echo   - [ОШИБКА] Не удалось скачать MSERT.
    )
    pause
    goto :virus_diagnostics_menu
)
goto :virus_diagnostics_menu

:prepare_netbird_temp_profile
echo   - NetBird уже установлен на этом ПК.
sc query NetBird >nul 2>&1 && net start NetBird >nul 2>&1
timeout /t 1 /nobreak >nul
set "NB_ORIG_PROFILE="
for /f "usebackq delims=" %%p in (`powershell -NoProfile -ExecutionPolicy Bypass -Command "$l = & '%NB_EXE%' profile list 2>$null | Where-Object { $_ -match '\*\s*$' } | Select-Object -First 1; if ($l) { ($l -replace '\s+\*\s*$', '').Trim() }" 2^>nul`) do set "NB_ORIG_PROFILE=%%p"
if "!NB_ORIG_PROFILE!"=="" set "NB_ORIG_PROFILE=default"
echo   - Текущий профиль NetBird: "!NB_ORIG_PROFILE!" ^(останется нетронутым!^)
echo   - Создаём отдельный временный карантинный профиль "%NB_TEMP_PROFILE%"...
"%NB_EXE%" down >nul 2>&1
"%NB_EXE%" profile remove "%NB_TEMP_PROFILE%" >nul 2>&1
"%NB_EXE%" profile add "%NB_TEMP_PROFILE%" >nul 2>&1
"%NB_EXE%" profile select "%NB_TEMP_PROFILE%" >nul 2>&1
if "%errorlevel%"=="0" (
    set "NB_USED_TEMP_PROFILE=1"
    call :save_state
    echo   - Временный карантинный профиль "%NB_TEMP_PROFILE%" активирован!
) else (
    echo   - [ВНИМАНИЕ] Не удалось создать отдельный профиль NetBird; используем текущий.
)
exit /b 0

:generate_vnc_code
set "VNC_PASS="
set "VNC_ADMIN="
for /f "usebackq delims=" %%p in (`powershell -NoProfile -ExecutionPolicy Bypass -Command "$c='ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; $rng=[Security.Cryptography.RandomNumberGenerator]::Create(); $b=New-Object byte[] 16; $rng.GetBytes($b); $p1=-join (0..7 | ForEach-Object {$c[$b[$_] %% $c.Length]}); $p2=-join (8..15 | ForEach-Object {$c[$b[$_] %% $c.Length]}); Write-Output ($p1+':'+$p2)" 2^>nul`) do (
    for /f "tokens=1,2 delims=:" %%a in ("%%p") do (
        set "VNC_PASS=%%a"
        set "VNC_ADMIN=%%b"
    )
)
if "!VNC_PASS!"=="" (
    set "VNC_PASS=RN!RANDOM:~0,3!K!RANDOM:~0,2!"
    set "VNC_PASS=!VNC_PASS:~0,8!"
    set "VNC_ADMIN=AD!RANDOM:~0,3!M!RANDOM:~0,2!"
    set "VNC_ADMIN=!VNC_ADMIN:~0,8!"
)
exit /b 0

:apply_temp_vnc_pass
echo   - TightVNC уже установлен на этом ПК.
echo   - Сохраняем резервную копию вашего пароля TightVNC и временно задаём
echo     одноразовый 8-значный код сеанса ^(после [0] ваш пароль восстановится^)...
reg export "HKLM\SOFTWARE\TightVNC\Server" "%TVNC_REG_BAK%" /y >nul 2>&1
if exist "%TVNC_REG_BAK%" (
    set "TVNC_REG_BACKED_UP=1"
    call :save_state
)
set "_VNC_HEX="
for /f "usebackq delims=" %%h in (`powershell -NoProfile -ExecutionPolicy Bypass -Command "$k=[byte[]](0xE8,0x4A,0xD6,0x60,0xC4,0x72,0x1A,0xE0); $raw=[Text.Encoding]::ASCII.GetBytes('!VNC_PASS!'); $buf=New-Object byte[] 8; [Array]::Copy($raw,$buf,[Math]::Min($raw.Length,8)); $des=[Security.Cryptography.DES]::Create(); $des.Mode='ECB'; $des.Padding='None'; $des.Key=$k; $enc=$des.CreateEncryptor().TransformFinalBlock($buf,0,8); -join ($enc | ForEach-Object { $_.ToString('X2') })" 2^>nul`) do set "_VNC_HEX=%%h"
if "!_VNC_HEX!"=="" (
    net start tvnserver >nul 2>&1
    set "VNC_PASS=(ваш текущий пароль TightVNC)"
    exit /b 0
)
net stop tvnserver >nul 2>&1
reg add "HKLM\SOFTWARE\TightVNC\Server" /v UseVncAuthentication /t REG_DWORD /d 1 /f >nul 2>&1
reg add "HKLM\SOFTWARE\TightVNC\Server" /v Password /t REG_BINARY /d !_VNC_HEX! /f >nul 2>&1
net start tvnserver >nul 2>&1
echo   - Временный 8-значный код VNC успешно активирован!
exit /b 0

:cleanup_or_restore_tvnc
if "!TVNC_WAS_INSTALLED!"=="0" (
    if exist "%TVNC_MSI%" (
        msiexec /x "%TVNC_MSI%" /qn /norestart >nul 2>&1
    ) else (
        powershell -NoProfile -ExecutionPolicy Bypass -Command "Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -like '*TightVNC*' } | ForEach-Object { Start-Process msiexec.exe -ArgumentList ('/x ' + $_.PSChildName + ' /qn /norestart') -Wait }" >nul 2>&1
    )
    reg delete "HKLM\SOFTWARE\TightVNC" /f >nul 2>&1
    reg delete "HKCU\SOFTWARE\TightVNC" /f >nul 2>&1
    echo   - TightVNC и временные пароли полностью удалены.
    exit /b 0
)
if "!TVNC_REG_BACKED_UP!"=="1" if exist "%TVNC_REG_BAK%" (
    reg import "%TVNC_REG_BAK%" >nul 2>&1
    echo   - Исходный пароль и настройки вашего TightVNC полностью восстановлены!
) else (
    echo   - TightVNC был установлен до сеанса — сохранён без удаления.
)
net start tvnserver >nul 2>&1
exit /b 0

:cleanup_or_restore_netbird
if not exist "%NB_EXE%" exit /b 0
if "!NB_WAS_INSTALLED!"=="0" (
    "%NB_EXE%" down >nul 2>&1
    "%NB_EXE%" deregister >nul 2>&1
    net stop NetBird >nul 2>&1
    if exist "%NB_MSI%" (
        msiexec /x "%NB_MSI%" /qn /norestart >nul 2>&1
    ) else (
        powershell -NoProfile -ExecutionPolicy Bypass -Command "Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -like '*NetBird*' } | ForEach-Object { Start-Process msiexec.exe -ArgumentList ('/x ' + $_.PSChildName + ' /qn /norestart') -Wait }" >nul 2>&1
    )
    if exist "%NB_DATA_DIR%" rmdir /s /q "%NB_DATA_DIR%" >nul 2>&1
    echo   - NetBird и временные ключи полностью удалены.
    exit /b 0
)
if "!NB_USED_TEMP_PROFILE!"=="1" (
    "%NB_EXE%" down >nul 2>&1
    "%NB_EXE%" deregister >nul 2>&1
    if not "!NB_ORIG_PROFILE!"=="" (
        "%NB_EXE%" profile select "!NB_ORIG_PROFILE!" >nul 2>&1
    )
    "%NB_EXE%" profile remove "%NB_TEMP_PROFILE%" >nul 2>&1
    if not "!NB_ORIG_PROFILE!"=="" (
        "%NB_EXE%" up --profile "!NB_ORIG_PROFILE!" >nul 2>&1
        echo   - Временный карантинный профиль удалён; ваш профиль "!NB_ORIG_PROFILE!" восстановлен!
    )
) else (
    "%NB_EXE%" down >nul 2>&1
    echo   - NetBird был установлен до сеанса — сохранён без удаления.
)
exit /b 0

:install_reane_ca
echo.
echo [REANE Trust] Скачивание корневого сертификата REANE Ecosystem Trust Root CA...
call :download_file "%REANE_CA_URL%" "%REANE_CA_FILE%"
call :verify_file_sha256 "%REANE_CA_FILE%" "%REANE_CA_SHA256%"
if not "!_SHA_OK!"=="1" (
    echo   Установка сертификата заблокирована в целях безопасности.
    del /f /q "%REANE_CA_FILE%" >nul 2>&1
    exit /b 0
)
certutil -addstore -f Root "%REANE_CA_FILE%" >nul 2>&1
if "%errorlevel%"=="0" (
    set "CA_INSTALLED_BY_SCRIPT=1"
    echo   - Корневой сертификат REANE Ecosystem Trust Root CA проверен ^(SHA-256 OK^) и установлен!
) else (
    echo   - [ВНИМАНИЕ] Не удалось импортировать сертификат. Продолжаем без него.
)
del /f /q "%REANE_CA_FILE%" >nul 2>&1
exit /b 0

:download_file
set "_DL_URL=%~1"
set "_DL_OUT=%~2"
if exist "%_DL_OUT%" del /f /q "%_DL_OUT%" >nul 2>&1
powershell -NoProfile -ExecutionPolicy Bypass -Command "try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 -bor 3072 } catch {}; (New-Object Net.WebClient).DownloadFile('%_DL_URL%', '%_DL_OUT%')" >nul 2>&1
if exist "%_DL_OUT%" exit /b 0
where curl.exe >nul 2>&1 && curl.exe -fsSL --retry 2 -o "%_DL_OUT%" "%_DL_URL%" >nul 2>&1
if exist "%_DL_OUT%" exit /b 0
certutil -urlcache -split -f "%_DL_URL%" "%_DL_OUT%" >nul 2>&1
exit /b 0

:detect_mesh_ip
set "MESH_IP=Определяется... (нажмите 1 через 5 сек)"
if not exist "%NB_EXE%" exit /b 0
for /f "usebackq delims=" %%i in (`powershell -NoProfile -ExecutionPolicy Bypass -Command "$out = & '%NB_EXE%' status 2>$null | Out-String; if ($out -match '(100\.\d+\.\d+\.\d+)') { Write-Output $matches[1] }" 2^>nul`) do (
    if not "%%i"=="" set "MESH_IP=%%i"
)
exit /b 0

:save_state
(
    echo set "NB_WAS_INSTALLED=!NB_WAS_INSTALLED!"
    echo set "TVNC_WAS_INSTALLED=!TVNC_WAS_INSTALLED!"
    echo set "NB_ORIG_PROFILE=!NB_ORIG_PROFILE!"
    echo set "NB_USED_TEMP_PROFILE=!NB_USED_TEMP_PROFILE!"
    echo set "TVNC_REG_BACKED_UP=!TVNC_REG_BACKED_UP!"
    echo set "CA_WAS_INSTALLED=!CA_WAS_INSTALLED!"
    echo set "CA_INSTALLED_BY_SCRIPT=!CA_INSTALLED_BY_SCRIPT!"
    echo set "CA_KEEP_AFTER=!CA_KEEP_AFTER!"
    echo set "VNC_PASS=!VNC_PASS!"
    echo set "NB_MSI=!NB_MSI!"
    echo set "TVNC_MSI=!TVNC_MSI!"
) > "%STATE_FILE%"
exit /b 0

:: SIG # Begin signature block
:: MIIM3wYJKoZIhvcNAQcCoIIM0DCCDMwCAQExDzANBglghkgBZQMEAgEFADALBgkq
:: hkiG9w0BBwGgggpQMIIEojCCAoqgAwIBAgIUdCEoYlyzaebGy0C7ysV6LDXAL3ww
:: DQYJKoZIhvcNAQELBQAwazELMAkGA1UEBhMCVUExFjAUBgNVBAoMDVJFQU5FIE5l
:: dHdvcmsxHDAaBgNVBAsME1JFQU5FIFRydXN0IE5ldHdvcmsxJjAkBgNVBAMMHVJF
:: QU5FIEVjb3N5c3RlbSBUcnVzdCBSb290IENBMB4XDTI2MTAyNDExNDkxNVoXDTMx
:: MTAyMzExNTQxNVowdDELMAkGA1UEBhMCVUExFjAUBgNVBAoMDVJFQU5FIE5ldHdv
:: cmsxJTAjBgNVBAsMHFJFQU5FIENvZGUgU2lnbmluZyBBdXRob3JpdHkxJjAkBgNV
:: BAMMHVJFQU5FIE9mZmljaWFsIFJlbGVhc2UgU2lnbmVyMIIBIjANBgkqhkiG9w0B
:: AQEFAAOCAQ8AMIIBCgKCAQEAvMnp8ULgyWh3qQP1YdiECvHPR+f9sZ3rxTMlj2UF
:: Brx84LObTEkl7o4A/6S8ufvJtqJk4kRvYJXEWb6wySf9vKq+U7gVcJWoMOKeoHRm
:: gzNRikenOJ5J+xTixW7hwHP9i02+39LQwB+/ISurwU6EYhZ5xugYgKdNjL4bXysP
:: X8JSThcp/S+tlHKnhIarh59Fz48dxw4AiaYnwALXyGZ2ZumyU86H9vzs4w0ODW6X
:: 5nYOoglpMb2Ae+s1t8lQWxAU4R/Soku8V9Z5Si6IPjZ0BzHNbH/uMilAFxPk2nHi
:: aqPO9lbTb9ckUd+WYuUuBYiPgXUKSkVQ3BZcpDG6Cf7AAQIDAQABozUwMzAOBgNV
:: HQ8BAf8EBAMCB4AwEwYDVR0lBAwwCgYIKwYBBQUHAwMwDAYDVR0TAQH/BAIwADAN
:: BgkqhkiG9w0BAQsFAAOCAgEAxYfvnbBBR7UGAqn9uIBTkZVYj/riLKxhGwf9xovJ
:: SSOaoR/3UScHy22Ih5C3nnWgV8+0b3S2Qjti+q+T2PZT+CjZPILhLp+7TT7xk5Vg
:: A0MMr5EuFMaM0AYsUlZBY+vrTKWN1x+fJxSW6qtDv1r8kAyXx7g6rHSNFpWh+4T1
:: /oj5/OtAxueRrbPR5mEtl03Blyv0OTnagSsKzBuGw3K/tcVs+P21PADD8aNROlps
:: VAWevzUMwbW02s9L8tyDXOUkHc3ry/DERB5KmNbgTm/Yua+IlUVvbWpCRVJ8ZMOx
:: iLSoOHdmXOTBalw7E1zx/vv7T1nBbzIYTaLHAojcXdOZ8WG7XzCuzoBvw2gbqd8a
:: kQYh0yjUt4FkSLH6PvJxC7V3O6yzMp6zZgE41SEST0Dn517FivRECgpd6QPa8fpv
:: lfj4HGpoBQ+5svnBhmx98yaXutETQdmPcMrFSvmuTbcm8KAcHfCQYUSjtkIP3WWE
:: p82NsD6aG/FR+cFF/OADr+g3KnBGckZaGG/GSuN9qC/n4ZO/tJsyhGDMrZf0oo4u
:: QjTTnQTcFHbWo1FXdpITAH0wXgX0eRdI6p4jMJPfTd3gNaTwiZs/LCO8j6LRADxA
:: D7eU8OsiELqK3mZ7RtjoPEq/ZjQd/Xmc6q53MnCIj3ECNRF7r+cVKQOnHmmqXZ+B
:: UcEwggWmMIIDjqADAgECAhRUZ/FS0x2MVxcglF8sFtWvR3RHxDANBgkqhkiG9w0B
:: AQsFADBrMQswCQYDVQQGEwJVQTEWMBQGA1UECgwNUkVBTkUgTmV0d29yazEcMBoG
:: A1UECwwTUkVBTkUgVHJ1c3QgTmV0d29yazEmMCQGA1UEAwwdUkVBTkUgRWNvc3lz
:: dGVtIFRydXN0IFJvb3QgQ0EwHhcNMjYxMDE3MDgyOTU1WhcNMzYxMDE0MDgzNDU1
:: WjBrMQswCQYDVQQGEwJVQTEWMBQGA1UECgwNUkVBTkUgTmV0d29yazEcMBoGA1UE
:: CwwTUkVBTkUgVHJ1c3QgTmV0d29yazEmMCQGA1UEAwwdUkVBTkUgRWNvc3lzdGVt
:: IFRydXN0IFJvb3QgQ0EwggIiMA0GCSqGSIb3DQEBAQUAA4ICDwAwggIKAoICAQDP
:: 24QM6wdsBj2pD8paMf04X8EHNL2NUIN0Ccanv8gdsuyywlc12hIjJq4LQ8g6rUuK
:: gKTDluRrpjTA0vwrz0KhnyqYTf42V+lybrnZHWnBzr13HZfeYnuoEAhB9lMWBpaQ
:: DcnOQLi42/BVB0nsGDDuDbtvBRDZfLofpe/N/F9WbiL8hMtAsr4uDUNBc2Cau3Vj
:: v9U8cIqtu+O3MC5opEvt4qM1PMYklXdDm+Sr1nW5nfL8i9ct2/0IXoKWGC5eVd1x
:: SHyZqAogzvqDdmIFx+L5tJkrFXR5Jvq+Dn/te2qgYs52J9Eu07o5yO59c6ZKSYsN
:: wubXkff6oP4Wohe1YvuQ5fBMaeE0vqu7dUSsjqReGRfPO7kpAidwe4Ornsud7BIs
:: /PlTc57heTwHvfvY8XR/RDx7i9WxbmkvH8WaiJ6Hf5oHZVEeiKLG/UEymIDKa/J2
:: BggUsOADEvOhV8NOViMeFcugL/BcKo9ekBb1NAdSx5Czl7wEFOL7mBNDWjSkUzW7
:: uZtBXW8eTUMJqKNXgcv3Nomz6g5HNqVVs8NocnmUCbWdSgmSQEMuSv5dp/epDivp
:: gaYjxwz70C6clcBUuWPbyAwwECxcBh3JFojc1QutBHnxS0EPIa/e7n060GXQ4sGe
:: ao/QkkLoSDaTBEYhMCvx9nn3I8Oo3LLS3KRaEsekbwIDAQABo0IwQDAPBgNVHRMB
:: Af8EBTADAQH/MA4GA1UdDwEB/wQEAwIBhjAdBgNVHQ4EFgQUEgAewy37m2q25xCo
:: VTaWf4aFfoIwDQYJKoZIhvcNAQELBQADggIBABh74xrsKI/Np+bzb07aK92ZGKeS
:: jQXKkeTdJo4EszlrjTr0qFW6L7yK7tWBO+eJcj1yFckg+gciahBYOBKRGv0nWPcu
:: cwMOwo/MUSd9aoe2DkV75LKkRfVCk6NvlqQKW9EOkEinsBhx3NRJtBcurJfXb1Xn
:: wJT1KSXR/kOn5IsLkYiM43agK7JtQ443dHEac9YDedg5SGRAap0njPimHwvIXOEk
:: XPRncHUatQjlLNJRbjl4GIYvPO7vV7QjbO3+Kg+XGS/j4pox83a6U3cS/mEvT0Cc
:: LTLCYLVJNwNu3erRlSBXGWRjHn0TwautQ73TCIP7Hde5V46Y1XPw25A0dNo+SjRy
:: 87iUqVNoh0daFpBt2dSw4NebtMgGJUAAYtyLOFljj63ewDztVNb5d+Wvk+p+Y7y1
:: TZLfIA5vHIIcbBaW8mUVDTcGFEB4gRmz7snsQlBN5QeBwkIRBVN1f9+vIUNZiIwy
:: R3THBvsjnQvVVkDGWafjpRqNMSV9wzhO9kQQj2mavssPSUPMja5gcfdwsuMe9bdS
:: /5dvqF3NdVWQv15HXBFUzWrbNsvj9KiQJJtG/7DiWJ2d237N35zSwFBPdAldJOVY
:: A8WUOnYnuETqX/Kdszd5T15t+rUgoos/dS8Beyms+fU8jS37pgDMPXELz9Dnuikl
:: 2Dg6QIIRMUW3d6ktMYICUzCCAk8CAQEwgYMwazELMAkGA1UEBhMCVUExFjAUBgNV
:: BAoMDVJFQU5FIE5ldHdvcmsxHDAaBgNVBAsME1JFQU5FIFRydXN0IE5ldHdvcmsx
:: JjAkBgNVBAMMHVJFQU5FIEVjb3N5c3RlbSBUcnVzdCBSb290IENBAhR0IShiXLNp
:: 5sbLQLvKxXosNcAvfDANBglghkgBZQMEAgEFAKCBoTAYBgkqhkiG9w0BCQMxCwYJ
:: KoZIhvcNAQcBMBwGCSqGSIb3DQEJBTEPFw0yNjEyMDIyMzE1MzRaMC8GCSqGSIb3
:: DQEJBDEiBCA25B6/Z9I+AEBLOPoYVLSQPD1kPKJuSs/usl/G5lf5TjA2BgkqhkiG
:: 9w0BCQ8xKTAnMAsGCWCGSAFlAwQBKjALBglghkgBZQMEARYwCwYJYIZIAWUDBAEC
:: MA0GCSqGSIb3DQEBAQUABIIBAAXr63Lht3J9I/zNITvRh0q8FQ6HbQXoFNUtG2pK
:: TjmHhEVlE7021p/uBP19ZBEGHzPBYbthIzqhX5/bogxPvFWdWAsmk29e7NEphIkO
:: pMli5+8VMksvsONvzElW6fj5D+AmwVeyfK14wIaKcYDstUCpai6YVFNl50dgDDUC
:: HmCl2hJ4OMOG5DAS98Edm+3fMw/4YWyRDObSr95OKfwFgN6WRY1kwG1KMGTuFUhR
:: s94j2nhmIc7Te1oeCdIkXJBYO+PsrtwcUzAraiVUIwngcXD9JO+1Mv6dlD17ghdW
:: bTRwOKctFWeJxUIkgF+G+oA3QPC94Jkf2K70zOgBvfVO9+Q=
:: SIG # End signature block
