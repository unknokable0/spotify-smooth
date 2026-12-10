# CI-отчёт: smoke-тесты установщика Spotify Smooth

Запуск: 2026-12-10 21:16:46Z (GitHub Actions, windows-latest)

## Результаты проверок

- PASS A1 — Установка без Spotify прерывается (ненулевой код)
- PASS A2 — Код выхода 1 (инициализация прервана: Spotify не найден)
- PASS A3 — Журнал содержит маркер SS_NO_SPOTIFY
- PASS A4 — Каталог приложения не создан
- PASS A5 — Данные SpotifySmooth не созданы
- PASS A6 — Каталог Spotify не создан установщиком
- PASS B1 — Установка завершается с кодом 0
- PASS B.theme\user.css — файл установлен: theme\user.css
- PASS B.theme\color.ini — файл установлен: theme\color.ini
- PASS B.Extensions\spotifySmooth.js — файл установлен: Extensions\spotifySmooth.js
- PASS B.scripts\install.ps1 — файл установлен: scripts\install.ps1
- PASS B.scripts\uninstall.ps1 — файл установлен: scripts\uninstall.ps1
- PASS B.scripts\common.psm1 — файл установлен: scripts\common.psm1
- PASS B.scripts\repair.ps1 — файл установлен: scripts\repair.ps1
- PASS B.scripts\update.ps1 — файл установлен: scripts\update.ps1
- PASS B.scripts\register-autorepair-task.ps1 — файл установлен: scripts\register-autorepair-task.ps1
- PASS B.compat.json — файл установлен: compat.json
- PASS B.version.json — файл установлен: version.json
- PASS B.NOTICE.txt — файл установлен: NOTICE.txt
- PASS B.README.md — файл установлен: README.md
- PASS B.CHANGELOG.md — файл установлен: CHANGELOG.md
- PASS B.unins000 — Деинсталлятор unins000.exe создан
- PASS B.userdata — Файл Spotify.exe (dummy) не изменён и не удалён
- PASS B.log — install.ps1 запущен и записал журнал
- PASS B.state — state.json не создан (graceful-деградация без prefs)
- PASS B.spicetify — Каталог Spicetify не создавался
- PASS C1 — Удаление завершается с кодом 0
- PASS C2 — Каталог приложения удалён
- **FAIL** C3 — Данные SpotifySmooth удалены ()
- PASS C4 — dummy Spotify не затронут при удалении

## Журналы (фрагменты)

### Лог установщика без Spotify (install-nospotify.log)
```text
2026-12-10 21:16:47.464   Log opened. (Time zone: UTC+00:00)
2026-12-10 21:16:47.464   Setup version: Inno Setup version 6.7.1
2026-12-10 21:16:47.464   Original Setup EXE: D:\a\spotify-smooth\spotify-smooth\output\SpotifySmooth_Setup.exe
2026-12-10 21:16:47.464   Setup command line: /SL5="$20208,917824,893952,D:\a\spotify-smooth\spotify-smooth\output\SpotifySmooth_Setup.exe" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /LOG= D:\a\spotify-smooth\spotify-smooth\install-nospotify.log
2026-12-10 21:16:47.464   Windows version: 10.0.26100
2026-12-10 21:16:47.464   Windows architecture: x64 (64-bit)
2026-12-10 21:16:47.466   Machine types supported by system: x86 x64
2026-12-10 21:16:47.466   User privileges: Administrative
2026-12-10 21:16:47.468   Administrative install mode: No
2026-12-10 21:16:47.468   Install mode root key: HKEY_CURRENT_USER
2026-12-10 21:16:47.468   64-bit install mode: No
2026-12-10 21:16:47.468   RedirectionGuard status for current process: Enabled in enforcing mode
2026-12-10 21:16:47.470   Created protected temporary directory: C:\Users\RUNNER~1\AppData\Local\Temp\is-0DZ9L6DKTR.tmp
2026-12-10 21:16:47.559   SS_NO_SPOTIFY: официальный клиент Spotify не найден; установка прервана.
2026-12-10 21:16:47.559   InitializeSetup returned False; aborting.
2026-12-10 21:16:47.559   Got EAbort exception.
2026-12-10 21:16:47.559   Deinitializing Setup.
2026-12-10 21:16:47.593   Log closed.
```

### Лог установки с dummy-Spotify (install-dummy.log)
```text
2026-12-10 21:16:51.578   Installing the file.
2026-12-10 21:16:51.578   Successfully installed the file.
2026-12-10 21:16:51.578   -- File entry --
2026-12-10 21:16:51.578   Dest filename: C:\Users\runneradmin\AppData\Local\SpotifySmooth\scripts\update.ps1
2026-12-10 21:16:51.578   Time stamp of our file: 2026-12-10 21:16:16.000
2026-12-10 21:16:51.578   Installing the file.
2026-12-10 21:16:51.580   Successfully installed the file.
2026-12-10 21:16:51.580   -- File entry --
2026-12-10 21:16:51.580   Dest filename: C:\Users\runneradmin\AppData\Local\SpotifySmooth\compat.json
2026-12-10 21:16:51.580   Time stamp of our file: 2026-12-10 21:16:16.000
2026-12-10 21:16:51.580   Installing the file.
2026-12-10 21:16:51.580   Successfully installed the file.
2026-12-10 21:16:51.580   -- File entry --
2026-12-10 21:16:51.580   Dest filename: C:\Users\runneradmin\AppData\Local\SpotifySmooth\version.json
2026-12-10 21:16:51.580   Time stamp of our file: 2026-12-10 21:16:16.000
2026-12-10 21:16:51.580   Installing the file.
2026-12-10 21:16:51.582   Successfully installed the file.
2026-12-10 21:16:51.582   -- File entry --
2026-12-10 21:16:51.582   Dest filename: C:\Users\runneradmin\AppData\Local\SpotifySmooth\NOTICE.txt
2026-12-10 21:16:51.582   Time stamp of our file: 2026-12-10 21:16:16.000
2026-12-10 21:16:51.582   Installing the file.
2026-12-10 21:16:51.582   Successfully installed the file.
2026-12-10 21:16:51.582   -- File entry --
2026-12-10 21:16:51.582   Dest filename: C:\Users\runneradmin\AppData\Local\SpotifySmooth\README.md
2026-12-10 21:16:51.582   Time stamp of our file: 2026-12-10 21:16:16.000
2026-12-10 21:16:51.582   Installing the file.
2026-12-10 21:16:51.582   Successfully installed the file.
2026-12-10 21:16:51.582   -- File entry --
2026-12-10 21:16:51.582   Dest filename: C:\Users\runneradmin\AppData\Local\SpotifySmooth\CHANGELOG.md
2026-12-10 21:16:51.584   Time stamp of our file: 2026-12-10 21:16:16.000
2026-12-10 21:16:51.584   Installing the file.
2026-12-10 21:16:51.584   Successfully installed the file.
2026-12-10 21:16:51.584   -- Icon entry --
2026-12-10 21:16:51.584   Dest filename: C:\Users\runneradmin\Desktop\Spotify Smooth.lnk
2026-12-10 21:16:51.584   Creating the icon.
2026-12-10 21:16:52.407   Successfully created the icon.
2026-12-10 21:16:52.413   -- Icon entry --
2026-12-10 21:16:52.415   Dest filename: C:\Users\runneradmin\AppData\Roaming\Microsoft\Windows\Start Menu\Spotify Smooth\Spotify (Smooth).lnk
2026-12-10 21:16:52.415   Creating directory: C:\Users\runneradmin\AppData\Roaming\Microsoft\Windows\Start Menu\Spotify Smooth
2026-12-10 21:16:52.419   Creating the icon.
2026-12-10 21:16:52.422   Successfully created the icon.
2026-12-10 21:16:52.426   -- Icon entry --
2026-12-10 21:16:52.426   Dest filename: C:\Users\runneradmin\AppData\Roaming\Microsoft\Windows\Start Menu\Spotify Smooth\Повторно применить модификацию.lnk
2026-12-10 21:16:52.426   Creating the icon.
2026-12-10 21:16:52.444   Successfully created the icon.
2026-12-10 21:16:52.446   -- Icon entry --
2026-12-10 21:16:52.446   Dest filename: C:\Users\runneradmin\AppData\Roaming\Microsoft\Windows\Start Menu\Spotify Smooth\Восстановить оригинальный Spotify.lnk
2026-12-10 21:16:52.446   Creating the icon.
2026-12-10 21:16:52.450   Successfully created the icon.
2026-12-10 21:16:52.452   Saving uninstall information.
2026-12-10 21:16:52.454   Creating new uninstall key: HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Uninstall\{D4B7C2E1-6A3F-4E52-9B18-C7F0A2D53E96}_is1
2026-12-10 21:16:52.454   Writing uninstall key values.
2026-12-10 21:16:52.454   Detected previous administrative 32-bit install? No
2026-12-10 21:16:52.454   Detected previous administrative 64-bit install? No
2026-12-10 21:16:52.915   Installation process succeeded.
2026-12-10 21:17:02.682   SS_INSTALL_PS_EXIT=10
2026-12-10 21:17:02.683   SS_APPLY_NOT_CONFIRMED: install.ps1 завершился без успешного применения (см. журнал).
2026-12-10 21:17:02.683   Need to restart Windows? No
2026-12-10 21:17:02.684   Deinitializing Setup.
2026-12-10 21:17:02.688   Log closed.
```

### Лог удаления (uninstall.log)
```text
2026-12-10 21:17:02.864   Log opened. (Time zone: UTC+00:00)
2026-12-10 21:17:02.864   Setup version: Inno Setup version 6.7.1
2026-12-10 21:17:02.864   Original Uninstall EXE: C:\Users\runneradmin\AppData\Local\SpotifySmooth\unins000.exe
2026-12-10 21:17:02.864   Uninstall DAT: C:\Users\runneradmin\AppData\Local\SpotifySmooth\unins000.dat
2026-12-10 21:17:02.864   Current Uninstall EXE: C:\Users\RUNNER~1\AppData\Local\Temp\is-9V2S1EHV4H-uninstall.tmp\_unins.tmp
2026-12-10 21:17:02.864   Uninstall command line: /SECONDPHASE="C:\Users\runneradmin\AppData\Local\SpotifySmooth\unins000.exe" /FIRSTPHASEWND=$40206 /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /LOG= D:\a\spotify-smooth\spotify-smooth\uninstall.log
2026-12-10 21:17:02.866   Windows version: 10.0.26100
2026-12-10 21:17:02.866   Windows architecture: x64 (64-bit)
2026-12-10 21:17:02.866   Machine types supported by system: x86 x64
2026-12-10 21:17:02.866   User privileges: Administrative
2026-12-10 21:17:02.866   Administrative install mode: No
2026-12-10 21:17:02.866   Install mode root key: HKEY_CURRENT_USER
2026-12-10 21:17:02.866   RedirectionGuard status for current process: Enabled in enforcing mode
2026-12-10 21:17:02.866   Cleaning up any residual temporary files from previous Uninstall runs.
2026-12-10 21:17:02.866   Cleanup finished (1 directories found, 1 directories checked, 0 files deleted).
2026-12-10 21:17:02.866   Created protected temporary directory: C:\Users\RUNNER~1\AppData\Local\Temp\is-2OREYDBJ35.tmp
2026-12-10 21:17:13.911   SS_UNINSTALL_PS_EXIT=50
2026-12-10 21:17:13.911   Starting the uninstallation process.
2026-12-10 21:17:13.911   Deleting registry key: HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Uninstall\{D4B7C2E1-6A3F-4E52-9B18-C7F0A2D53E96}_is1
2026-12-10 21:17:14.266   Deleting file: C:\Users\runneradmin\AppData\Roaming\Microsoft\Windows\Start Menu\Spotify Smooth\Восстановить оригинальный Spotify.lnk
2026-12-10 21:17:14.284   Deleting file: C:\Users\runneradmin\AppData\Roaming\Microsoft\Windows\Start Menu\Spotify Smooth\Повторно применить модификацию.lnk
2026-12-10 21:17:14.308   Deleting file: C:\Users\runneradmin\AppData\Roaming\Microsoft\Windows\Start Menu\Spotify Smooth\Spotify (Smooth).lnk
2026-12-10 21:17:14.308   Deleting directory: C:\Users\runneradmin\AppData\Roaming\Microsoft\Windows\Start Menu\Spotify Smooth
2026-12-10 21:17:14.322   Deleting file: C:\Users\runneradmin\Desktop\Spotify Smooth.lnk
2026-12-10 21:17:14.324   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\CHANGELOG.md
2026-12-10 21:17:14.324   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\README.md
2026-12-10 21:17:14.324   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\NOTICE.txt
2026-12-10 21:17:14.324   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\version.json
2026-12-10 21:17:14.324   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\compat.json
2026-12-10 21:17:14.324   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\scripts\update.ps1
2026-12-10 21:17:14.324   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\scripts\uninstall.ps1
2026-12-10 21:17:14.325   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\scripts\repair.ps1
2026-12-10 21:17:14.325   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\scripts\register-autorepair-task.ps1
2026-12-10 21:17:14.325   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\scripts\install.ps1
2026-12-10 21:17:14.326   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\scripts\common.psm1
2026-12-10 21:17:14.326   Deleting directory: C:\Users\runneradmin\AppData\Local\SpotifySmooth\scripts
2026-12-10 21:17:14.326   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\Extensions\spotifySmooth.js
2026-12-10 21:17:14.326   Deleting directory: C:\Users\runneradmin\AppData\Local\SpotifySmooth\Extensions
2026-12-10 21:17:14.326   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\theme\user.css
2026-12-10 21:17:14.326   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\theme\color.ini
2026-12-10 21:17:14.326   Deleting directory: C:\Users\runneradmin\AppData\Local\SpotifySmooth\theme
2026-12-10 21:17:14.326   Deleting directory: C:\Users\runneradmin\AppData\Local\SpotifySmooth
2026-12-10 21:17:14.326   Failed to delete directory (145). Will retry later.
2026-12-10 21:17:14.326   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\unins000.dat
2026-12-10 21:17:14.326   Failed to delete the file; it may be in use (32).
2026-12-10 21:17:14.326   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\unins000.exe
2026-12-10 21:17:14.326   Failed to delete the file; it may be in use (5).
2026-12-10 21:17:14.326   Deleting directory: C:\Users\runneradmin\AppData\Local\SpotifySmooth
2026-12-10 21:17:14.326   Failed to delete directory (145). Will retry later.
2026-12-10 21:17:14.326   Deleting Uninstall data files.
2026-12-10 21:17:14.326   Creating "_unins-done.tmp" file.
2026-12-10 21:17:14.835   Deleting directory: C:\Users\runneradmin\AppData\Local\SpotifySmooth
2026-12-10 21:17:14.841   Uninstallation process succeeded.
2026-12-10 21:17:14.841   Removed all? Yes
2026-12-10 21:17:14.841   Need to restart Windows? No
2026-12-10 21:17:14.843   Log closed.
```

**Итог: СБОЙ — провалено проверок: 1**
