# CI-отчёт: smoke-тесты установщика Spotify Smooth

Запуск: 2026-12-10 20:57:06Z (GitHub Actions, windows-latest)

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
2026-12-10 20:57:06.601   Log opened. (Time zone: UTC+00:00)
2026-12-10 20:57:06.601   Setup version: Inno Setup version 6.7.1
2026-12-10 20:57:06.601   Original Setup EXE: D:\a\spotify-smooth\spotify-smooth\output\SpotifySmooth_Setup.exe
2026-12-10 20:57:06.601   Setup command line: /SL5="$32020A,917828,893952,D:\a\spotify-smooth\spotify-smooth\output\SpotifySmooth_Setup.exe" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /LOG= D:\a\spotify-smooth\spotify-smooth\install-nospotify.log
2026-12-10 20:57:06.601   Windows version: 10.0.26100
2026-12-10 20:57:06.601   Windows architecture: x64 (64-bit)
2026-12-10 20:57:06.604   Machine types supported by system: x86 x64
2026-12-10 20:57:06.604   User privileges: Administrative
2026-12-10 20:57:06.607   Administrative install mode: No
2026-12-10 20:57:06.607   Install mode root key: HKEY_CURRENT_USER
2026-12-10 20:57:06.607   64-bit install mode: No
2026-12-10 20:57:06.607   RedirectionGuard status for current process: Enabled in enforcing mode
2026-12-10 20:57:06.609   Created protected temporary directory: C:\Users\RUNNER~1\AppData\Local\Temp\is-82C72U6LRD.tmp
2026-12-10 20:57:06.671   SS_NO_SPOTIFY: официальный клиент Spotify не найден; установка прервана.
2026-12-10 20:57:06.671   InitializeSetup returned False; aborting.
2026-12-10 20:57:06.671   Got EAbort exception.
2026-12-10 20:57:06.671   Deinitializing Setup.
2026-12-10 20:57:06.673   Log closed.
```

### Лог установки с dummy-Spotify (install-dummy.log)
```text
2026-12-10 20:57:07.615   Installing the file.
2026-12-10 20:57:07.617   Successfully installed the file.
2026-12-10 20:57:07.617   -- File entry --
2026-12-10 20:57:07.617   Dest filename: C:\Users\runneradmin\AppData\Local\SpotifySmooth\scripts\update.ps1
2026-12-10 20:57:07.617   Time stamp of our file: 2026-12-10 20:56:42.000
2026-12-10 20:57:07.617   Installing the file.
2026-12-10 20:57:07.617   Successfully installed the file.
2026-12-10 20:57:07.617   -- File entry --
2026-12-10 20:57:07.617   Dest filename: C:\Users\runneradmin\AppData\Local\SpotifySmooth\compat.json
2026-12-10 20:57:07.617   Time stamp of our file: 2026-12-10 20:56:42.000
2026-12-10 20:57:07.617   Installing the file.
2026-12-10 20:57:07.619   Successfully installed the file.
2026-12-10 20:57:07.619   -- File entry --
2026-12-10 20:57:07.619   Dest filename: C:\Users\runneradmin\AppData\Local\SpotifySmooth\version.json
2026-12-10 20:57:07.619   Time stamp of our file: 2026-12-10 20:56:42.000
2026-12-10 20:57:07.619   Installing the file.
2026-12-10 20:57:07.619   Successfully installed the file.
2026-12-10 20:57:07.619   -- File entry --
2026-12-10 20:57:07.619   Dest filename: C:\Users\runneradmin\AppData\Local\SpotifySmooth\NOTICE.txt
2026-12-10 20:57:07.621   Time stamp of our file: 2026-12-10 20:56:42.000
2026-12-10 20:57:07.621   Installing the file.
2026-12-10 20:57:07.622   Successfully installed the file.
2026-12-10 20:57:07.622   -- File entry --
2026-12-10 20:57:07.622   Dest filename: C:\Users\runneradmin\AppData\Local\SpotifySmooth\README.md
2026-12-10 20:57:07.622   Time stamp of our file: 2026-12-10 20:56:42.000
2026-12-10 20:57:07.622   Installing the file.
2026-12-10 20:57:07.622   Successfully installed the file.
2026-12-10 20:57:07.623   -- File entry --
2026-12-10 20:57:07.623   Dest filename: C:\Users\runneradmin\AppData\Local\SpotifySmooth\CHANGELOG.md
2026-12-10 20:57:07.623   Time stamp of our file: 2026-12-10 20:56:42.000
2026-12-10 20:57:07.623   Installing the file.
2026-12-10 20:57:07.624   Successfully installed the file.
2026-12-10 20:57:07.624   -- Icon entry --
2026-12-10 20:57:07.624   Dest filename: C:\Users\runneradmin\Desktop\Spotify Smooth.lnk
2026-12-10 20:57:07.624   Creating the icon.
2026-12-10 20:57:07.929   Successfully created the icon.
2026-12-10 20:57:07.937   -- Icon entry --
2026-12-10 20:57:07.937   Dest filename: C:\Users\runneradmin\AppData\Roaming\Microsoft\Windows\Start Menu\Spotify Smooth\Spotify (Smooth).lnk
2026-12-10 20:57:07.937   Creating directory: C:\Users\runneradmin\AppData\Roaming\Microsoft\Windows\Start Menu\Spotify Smooth
2026-12-10 20:57:07.941   Creating the icon.
2026-12-10 20:57:07.945   Successfully created the icon.
2026-12-10 20:57:07.949   -- Icon entry --
2026-12-10 20:57:07.949   Dest filename: C:\Users\runneradmin\AppData\Roaming\Microsoft\Windows\Start Menu\Spotify Smooth\Повторно применить модификацию.lnk
2026-12-10 20:57:07.949   Creating the icon.
2026-12-10 20:57:07.965   Successfully created the icon.
2026-12-10 20:57:07.969   -- Icon entry --
2026-12-10 20:57:07.969   Dest filename: C:\Users\runneradmin\AppData\Roaming\Microsoft\Windows\Start Menu\Spotify Smooth\Восстановить оригинальный Spotify.lnk
2026-12-10 20:57:07.969   Creating the icon.
2026-12-10 20:57:07.973   Successfully created the icon.
2026-12-10 20:57:07.977   Saving uninstall information.
2026-12-10 20:57:07.977   Creating new uninstall key: HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Uninstall\{D4B7C2E1-6A3F-4E52-9B18-C7F0A2D53E96}_is1
2026-12-10 20:57:07.977   Writing uninstall key values.
2026-12-10 20:57:07.977   Detected previous administrative 32-bit install? No
2026-12-10 20:57:07.977   Detected previous administrative 64-bit install? No
2026-12-10 20:57:07.984   Installation process succeeded.
2026-12-10 20:57:13.752   SS_INSTALL_PS_EXIT=10
2026-12-10 20:57:13.752   SS_APPLY_NOT_CONFIRMED: install.ps1 завершился без успешного применения (см. журнал).
2026-12-10 20:57:13.752   Need to restart Windows? No
2026-12-10 20:57:13.754   Deinitializing Setup.
2026-12-10 20:57:13.758   Log closed.
```

### Лог удаления (uninstall.log)
```text
2026-12-10 20:57:13.938   Log opened. (Time zone: UTC+00:00)
2026-12-10 20:57:13.938   Setup version: Inno Setup version 6.7.1
2026-12-10 20:57:13.938   Original Uninstall EXE: C:\Users\runneradmin\AppData\Local\SpotifySmooth\unins000.exe
2026-12-10 20:57:13.938   Uninstall DAT: C:\Users\runneradmin\AppData\Local\SpotifySmooth\unins000.dat
2026-12-10 20:57:13.938   Current Uninstall EXE: C:\Users\RUNNER~1\AppData\Local\Temp\is-Q7NO6Z9EXA-uninstall.tmp\_unins.tmp
2026-12-10 20:57:13.938   Uninstall command line: /SECONDPHASE="C:\Users\runneradmin\AppData\Local\SpotifySmooth\unins000.exe" /FIRSTPHASEWND=$30222 /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /LOG= D:\a\spotify-smooth\spotify-smooth\uninstall.log
2026-12-10 20:57:13.940   Windows version: 10.0.26100
2026-12-10 20:57:13.940   Windows architecture: x64 (64-bit)
2026-12-10 20:57:13.940   Machine types supported by system: x86 x64
2026-12-10 20:57:13.940   User privileges: Administrative
2026-12-10 20:57:13.940   Administrative install mode: No
2026-12-10 20:57:13.940   Install mode root key: HKEY_CURRENT_USER
2026-12-10 20:57:13.940   RedirectionGuard status for current process: Enabled in enforcing mode
2026-12-10 20:57:13.940   Cleaning up any residual temporary files from previous Uninstall runs.
2026-12-10 20:57:13.940   Cleanup finished (1 directories found, 1 directories checked, 0 files deleted).
2026-12-10 20:57:13.942   Created protected temporary directory: C:\Users\RUNNER~1\AppData\Local\Temp\is-Z1I4ATL6G5.tmp
2026-12-10 20:57:23.721   SS_UNINSTALL_PS_EXIT=50
2026-12-10 20:57:23.721   Starting the uninstallation process.
2026-12-10 20:57:23.721   Deleting registry key: HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Uninstall\{D4B7C2E1-6A3F-4E52-9B18-C7F0A2D53E96}_is1
2026-12-10 20:57:24.025   Deleting file: C:\Users\runneradmin\AppData\Roaming\Microsoft\Windows\Start Menu\Spotify Smooth\Восстановить оригинальный Spotify.lnk
2026-12-10 20:57:24.041   Deleting file: C:\Users\runneradmin\AppData\Roaming\Microsoft\Windows\Start Menu\Spotify Smooth\Повторно применить модификацию.lnk
2026-12-10 20:57:24.066   Deleting file: C:\Users\runneradmin\AppData\Roaming\Microsoft\Windows\Start Menu\Spotify Smooth\Spotify (Smooth).lnk
2026-12-10 20:57:24.066   Deleting directory: C:\Users\runneradmin\AppData\Roaming\Microsoft\Windows\Start Menu\Spotify Smooth
2026-12-10 20:57:24.081   Deleting file: C:\Users\runneradmin\Desktop\Spotify Smooth.lnk
2026-12-10 20:57:24.081   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\CHANGELOG.md
2026-12-10 20:57:24.081   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\README.md
2026-12-10 20:57:24.081   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\NOTICE.txt
2026-12-10 20:57:24.081   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\version.json
2026-12-10 20:57:24.081   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\compat.json
2026-12-10 20:57:24.081   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\scripts\update.ps1
2026-12-10 20:57:24.081   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\scripts\uninstall.ps1
2026-12-10 20:57:24.081   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\scripts\repair.ps1
2026-12-10 20:57:24.081   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\scripts\register-autorepair-task.ps1
2026-12-10 20:57:24.083   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\scripts\install.ps1
2026-12-10 20:57:24.083   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\scripts\common.psm1
2026-12-10 20:57:24.083   Deleting directory: C:\Users\runneradmin\AppData\Local\SpotifySmooth\scripts
2026-12-10 20:57:24.083   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\Extensions\spotifySmooth.js
2026-12-10 20:57:24.083   Deleting directory: C:\Users\runneradmin\AppData\Local\SpotifySmooth\Extensions
2026-12-10 20:57:24.083   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\theme\user.css
2026-12-10 20:57:24.083   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\theme\color.ini
2026-12-10 20:57:24.083   Deleting directory: C:\Users\runneradmin\AppData\Local\SpotifySmooth\theme
2026-12-10 20:57:24.083   Deleting directory: C:\Users\runneradmin\AppData\Local\SpotifySmooth
2026-12-10 20:57:24.083   Failed to delete directory (145). Will retry later.
2026-12-10 20:57:24.083   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\unins000.dat
2026-12-10 20:57:24.083   Failed to delete the file; it may be in use (32).
2026-12-10 20:57:24.083   Deleting file: C:\Users\runneradmin\AppData\Local\SpotifySmooth\unins000.exe
2026-12-10 20:57:24.083   Failed to delete the file; it may be in use (5).
2026-12-10 20:57:24.083   Deleting directory: C:\Users\runneradmin\AppData\Local\SpotifySmooth
2026-12-10 20:57:24.083   Failed to delete directory (145). Will retry later.
2026-12-10 20:57:24.083   Deleting Uninstall data files.
2026-12-10 20:57:24.083   Creating "_unins-done.tmp" file.
2026-12-10 20:57:24.592   Deleting directory: C:\Users\runneradmin\AppData\Local\SpotifySmooth
2026-12-10 20:57:24.600   Uninstallation process succeeded.
2026-12-10 20:57:24.600   Removed all? Yes
2026-12-10 20:57:24.600   Need to restart Windows? No
2026-12-10 20:57:24.602   Log closed.
```

**Итог: СБОЙ — провалено проверок: 1**
