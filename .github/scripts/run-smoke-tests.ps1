# ============================================================
# Spotify Smooth — CI smoke-тесты установщика (windows-latest).
#
# Проверяется РЕАЛЬНОЕ поведение SpotifySmooth_Setup.exe:
#   A. Тихая установка БЕЗ Spotify -> безопасное прерывание.
#   B. Установка с dummy-файлом Spotify.exe (не настоящий клиент) ->
#      файлы копируются, apply корректно деградирует без prefs.
#   C. Удаление -> каталог приложения и данные удалены,
#      пользовательские файлы не затронуты.
#
# Ограничение честности: реальный Spotify/Spicetify на раннере
# отсутствует, поэтому применение анимаций проверяется отдельно
# в задании e2e-real (см. run-e2e.ps1).
# ============================================================
#Requires -Version 5.1
$ErrorActionPreference = 'Continue'

$repo       = Split-Path (Split-Path $PSScriptRoot)
$exe        = Join-Path $repo 'output\SpotifySmooth_Setup.exe'
$reportPath = Join-Path $repo 'CI-TEST-REPORT.md'
$script:failCount = 0

if (-not (Test-Path $exe)) { throw "EXE не найден: $exe" }

Set-Content -Path $reportPath -Encoding utf8 -Value @(
    '# CI-отчёт: smoke-тесты установщика Spotify Smooth',
    ''
    ('Запуск: ' + (Get-Date).ToUniversalTime().ToString('u') + ' (GitHub Actions, windows-latest)')
    ''
    '## Результаты проверок'
    ''
)

function Add-Check {
    param([string]$Id, [string]$Name, [bool]$Pass, [string]$Detail = '')
    if (-not $Pass) { $script:failCount++ }
    $mark = if ($Pass) { 'PASS' } else { 'FAIL' }
    Write-Host ("[{0}] {1} {2} {3}" -f $mark, $Id, $Name, $Detail)
    $line = if ($Pass) { "- PASS $Id — $Name" } else { "- **FAIL** $Id — $Name ($Detail)" }
    Add-Content -Path $reportPath -Value $line -Encoding utf8
}

function Add-LogExcerpt {
    param([string]$Title, [string]$Path, [int]$Tail = 60)
    Add-Content -Path $reportPath -Value '' -Encoding utf8
    Add-Content -Path $reportPath -Value ("### $Title") -Encoding utf8
    Add-Content -Path $reportPath -Value '```text' -Encoding utf8
    if (Test-Path $Path) {
        Get-Content $Path -Tail $Tail | ForEach-Object {
            Add-Content -Path $reportPath -Value $_ -Encoding utf8
        }
    } else {
        Add-Content -Path $reportPath -Value '(файл журнала отсутствует)' -Encoding utf8
    }
    Add-Content -Path $reportPath -Value '```' -Encoding utf8
}

# Resolve-SetupLog: если фиксированный /LOG-файл не был создан (наблюдено
# на windows-latest при запуске через Start-Process), берём штатный
# журнал Inno из %TEMP% (SetupLogging=yes / UninstallLogging=yes) —
# новейший файл, изменённый после момента запуска ($Since).
function Resolve-SetupLog {
    param([string]$FixedLog, [datetime]$Since, [string]$Prefix)
    if (Test-Path $FixedLog) { return }
    $cand = Get-ChildItem -Path (Join-Path $env:TEMP ($Prefix + ' Log*.txt')) -ErrorAction SilentlyContinue |
        Where-Object { $_.LastWriteTime -ge $Since } |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 1
    if ($cand) {
        Copy-Item -Path $cand.FullName -Destination $FixedLog -Force
        Write-Host ("LOG_FALLBACK: {0} -> {1}" -f $cand.FullName, $FixedLog)
    }
}

# ---------- Чистая среда ----------
foreach ($p in @(
    (Join-Path $env:APPDATA 'Spotify'),
    (Join-Path $env:APPDATA 'SpotifySmooth'),
    (Join-Path $env:LOCALAPPDATA 'SpotifySmooth'),
    (Join-Path $env:APPDATA 'spicetify'),
    (Join-Path $env:LOCALAPPDATA 'spicetify')
)) {
    if (Test-Path $p) { Remove-Item $p -Recurse -Force -ErrorAction SilentlyContinue }
}

# ============================================================
# Тест A: без Spotify — установка должна безопасно прерваться
# ============================================================
Write-Host '=== Тест A: тихая установка без Spotify ==='
$logA = Join-Path $repo 'install-nospotify.log'
$tA = Get-Date
$p = Start-Process -FilePath $exe -ArgumentList @('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART','/LOG=' + $logA) -Wait -PassThru
$codeA = $p.ExitCode
Resolve-SetupLog -FixedLog $logA -Since $tA -Prefix 'Setup'
# Ожидается код 1: прерывание из InitializeSetup(False) до копирования файлов.
# По исходникам Inno Setup 6.7.1 (Setup.Start.pas) в этом пути кастомные
# коды возврата не вызываются — возвращается стандартный код 1.
Add-Check 'A1' 'Установка без Spotify прерывается (ненулевой код)' ($codeA -ne 0) "exit=$codeA"
Add-Check 'A2' 'Код выхода 1 (инициализация прервана: Spotify не найден)' ($codeA -eq 1) "exit=$codeA"
$logA_text = Get-Content $logA -Raw -ErrorAction SilentlyContinue
Add-Check 'A3' 'Журнал содержит маркер SS_NO_SPOTIFY' ($null -ne ($logA_text | Select-String -Pattern 'SS_NO_SPOTIFY' -Quiet))
Add-Check 'A4' 'Каталог приложения не создан' (-not (Test-Path (Join-Path $env:LOCALAPPDATA 'SpotifySmooth')))
Add-Check 'A5' 'Данные SpotifySmooth не созданы' (-not (Test-Path (Join-Path $env:APPDATA 'SpotifySmooth')))
Add-Check 'A6' 'Каталог Spotify не создан установщиком' (-not (Test-Path (Join-Path $env:APPDATA 'Spotify')))

# ============================================================
# Тест B: dummy Spotify.exe — установка файлов и graceful-деградация
# ============================================================
Write-Host '=== Тест B: установка с dummy-Spotify (без prefs/spicetify) ==='
$spotifyDir = Join-Path $env:APPDATA 'Spotify'
New-Item -ItemType Directory -Force $spotifyDir | Out-Null
$dummy = Join-Path $spotifyDir 'Spotify.exe'
Set-Content -Path $dummy -Value 'dummy Spotify stub for CI (not a real client)' -Encoding ascii

$logB = Join-Path $repo 'install-dummy.log'
$tB = Get-Date
$p = Start-Process -FilePath $exe -ArgumentList @('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART','/LOG=' + $logB) -Wait -PassThru
Resolve-SetupLog -FixedLog $logB -Since $tB -Prefix 'Setup'
Add-Check 'B1' 'Установка завершается с кодом 0' ($p.ExitCode -eq 0) "exit=$($p.ExitCode)"

$appDir = Join-Path $env:LOCALAPPDATA 'SpotifySmooth'
foreach ($f in @(
    'theme\user.css','theme\color.ini',
    'Extensions\spotifySmooth.js',
    'scripts\install.ps1','scripts\uninstall.ps1','scripts\common.psm1',
    'scripts\repair.ps1','scripts\update.ps1','scripts\register-autorepair-task.ps1',
    'compat.json','version.json','NOTICE.txt','README.md','CHANGELOG.md'
)) {
    Add-Check ("B.$f") ("файл установлен: {0}" -f $f) (Test-Path (Join-Path $appDir $f))
}
Add-Check 'B.unins000' 'Деинсталлятор unins000.exe создан' (Test-Path (Join-Path $appDir 'unins000.exe'))
Add-Check 'B.userdata' 'Файл Spotify.exe (dummy) не изменён и не удалён' ((Get-Content $dummy -Raw) -match 'dummy')

$logs = Get-ChildItem (Join-Path $env:APPDATA 'SpotifySmooth\logs') -Filter 'smooth-*.log' -ErrorAction SilentlyContinue
$logsText = if ($logs) { ($logs | Get-Content -Raw) -join '' } else { '' }
Add-Check 'B.log' 'install.ps1 запущен и записал журнал' ($null -ne ($logsText | Select-String -Pattern 'prefs' -Quiet))
Add-Check 'B.state' 'state.json не создан (graceful-деградация без prefs)' (-not (Test-Path (Join-Path $env:APPDATA 'SpotifySmooth\state.json')))
Add-Check 'B.spicetify' 'Каталог Spicetify не создавался' (-not (Test-Path (Join-Path $env:APPDATA 'spicetify')))

# ============================================================
# Тест C: удаление — полное восстановление состояния
# ============================================================
Write-Host '=== Тест C: тихое удаление ==='
$unins = Join-Path $appDir 'unins000.exe'
$logC = Join-Path $repo 'uninstall.log'
$tC = Get-Date
$p = Start-Process -FilePath $unins -ArgumentList @('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART','/LOG=' + $logC) -Wait -PassThru
Resolve-SetupLog -FixedLog $logC -Since $tC -Prefix 'Uninstall'
Add-Check 'C1' 'Удаление завершается с кодом 0' ($p.ExitCode -eq 0) "exit=$($p.ExitCode)"
Add-Check 'C2' 'Каталог приложения удалён' (-not (Test-Path $appDir))
Add-Check 'C3' 'Данные SpotifySmooth удалены' (-not (Test-Path (Join-Path $env:APPDATA 'SpotifySmooth')))
Add-Check 'C4' 'dummy Spotify не затронут при удалении' (Test-Path $dummy)

# ---------- Журналы в отчёте ----------
Add-Content -Path $reportPath -Value '' -Encoding utf8
Add-Content -Path $reportPath -Value '## Журналы (фрагменты)' -Encoding utf8
Add-LogExcerpt 'Лог установщика без Spotify (install-nospotify.log)' $logA
Add-LogExcerpt 'Лог установки с dummy-Spotify (install-dummy.log)' $logB
Add-LogExcerpt 'Лог удаления (uninstall.log)' $logC

Add-Content -Path $reportPath -Value '' -Encoding utf8
if ($script:failCount -gt 0) {
    Add-Content -Path $reportPath -Value ("**Итог: СБОЙ — провалено проверок: {0}**" -f $script:failCount) -Encoding utf8
    Write-Host ("SMOKE_RESULT: FAIL ({0})" -f $script:failCount)
    exit 1
} else {
    Add-Content -Path $reportPath -Value '**Итог: все проверки пройдены.**' -Encoding utf8
    Write-Host 'SMOKE_RESULT: PASS'
    exit 0
}
