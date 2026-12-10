# CI-отчёт: smoke-тесты установщика Spotify Smooth

Запуск: 2026-12-10 19:59:52Z (GitHub Actions, windows-latest)

## Результаты проверок

- PASS A1 — Установка без Spotify прерывается (ненулевой код)
- PASS A2 — Код выхода 1 (инициализация прервана: Spotify не найден)
- **FAIL** A3 — Журнал содержит маркер SS_NO_SPOTIFY ()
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
(файл журнала отсутствует)
```

### Лог установки с dummy-Spotify (install-dummy.log)
```text
(файл журнала отсутствует)
```

### Лог удаления (uninstall.log)
```text
(файл журнала отсутствует)
```

**Итог: СБОЙ — провалено проверок: 2**
