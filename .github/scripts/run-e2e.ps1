# ============================================================
# Spotify Smooth — CI E2E (best-effort): полный сценарий на
# windows-latest с РЕАЛЬНЫМИ Spotify и Spicetify:
#   1. Установка официального Spotify (download.scdn.co).
#   2. Установка Spicetify официальным скриптом (spicetify.app).
#   3. Первый запуск Spotify (создание prefs), закрытие.
#   4. spicetify backup apply.
#   5. Тихая установка SpotifySmooth_Setup.exe -> проверка state.json
#      и config-xpui.ini (current_theme, extensions).
#   6. Удаление -> проверка восстановления.
#   7. Spotify.exe остаётся на месте (клиент не повреждён).
#
# Задание помечено continue-on-error: любая неудача честно фиксируется
# в отчёте E2E-REPORT.md, но не роняет workflow (без реального входа в
# аккаунт и с возможными несовместимыми версиями Spotify результат
# может быть частичным — это отражается в отчёте).
# ============================================================
#Requires -Version 5.1
$ErrorActionPreference = 'Continue'

$repo       = Split-Path (Split-Path $PSScriptRoot)
$exe        = Join-Path $repo 'output\SpotifySmooth_Setup.exe'
$reportPath = Join-Path $repo 'E2E-REPORT.md'
$runLog     = Join-Path $repo 'e2e-run.log'
$script:failCount = 0

Set-Content -Path $reportPath -Encoding utf8 -Value @(
    '# E2E-отчёт: реальный Spotify + Spicetify (windows-latest)',
    ''
    ('Запуск: ' + (Get-Date).ToUniversalTime().ToString('u'))
    ''
    '## Результаты проверок'
    ''
)

function Log {
    param([string]$msg)
    $ts = Get-Date -Format 'HH:mm:ss'
    Write-Host "[$ts] $msg"
    Add-Content -Path $runLog -Value ("[{0}] {1}" -f $ts, $msg) -Encoding utf8
}

function Check {
    param([string]$Id, [string]$Name, [bool]$Pass, [string]$Detail = '')
    if (-not $Pass) { $script:failCount++ }
    $mark = if ($Pass) { 'OK' } else { 'FAIL' }
    $line = if ($Pass) { "- OK $Id — $Name" } else { "- **FAIL** $Id — $Name ($Detail)" }
    Add-Content -Path $reportPath -Value $line -Encoding utf8
    Log ("[$mark] $Id $Name $Detail")
}

# Resolve-SetupLog: если фиксированный /LOG-файл не был создан, берём
# штатный журнал Inno из %TEMP% (SetupLogging=yes / UninstallLogging=yes).
function Resolve-SetupLog {
    param([string]$FixedLog, [datetime]$Since, [string]$Prefix)
    if (Test-Path $FixedLog) { return }
    $cand = Get-ChildItem -Path (Join-Path $env:TEMP ($Prefix + ' Log*.txt')) -ErrorAction SilentlyContinue |
        Where-Object { $_.LastWriteTime -ge $Since } |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 1
    if ($cand) {
        Copy-Item -Path $cand.FullName -Destination $FixedLog -Force
        Log ("LOG_FALLBACK: " + $cand.FullName + " -> " + $FixedLog)
    }
}

# ---------- 1. Официальный Spotify ----------
try {
    Log 'Шаг 1: загрузка официального SpotifySetup.exe...'
    $sp = Join-Path $env:RUNNER_TEMP 'SpotifySetup.exe'
    Invoke-WebRequest -Uri 'https://download.scdn.co/SpotifySetup.exe' -OutFile $sp -UseBasicParsing -TimeoutSec 300
    Log ('Загружен: ' + (Get-Item $sp).Length + ' байт')
    Start-Process $sp -Wait
    $spotifyExe = Join-Path $env:APPDATA 'Spotify\Spotify.exe'
    $deadline = (Get-Date).AddMinutes(8)
    while (-not (Test-Path $spotifyExe) -and (Get-Date) -lt $deadline) { Start-Sleep 5 }
    if (Test-Path $spotifyExe) {
        Log 'Spotify установлен, клиент ожидает первый запуск/автозапуск.'
        # Даём автозапустившемуся клиенту создать prefs.
        $deadline = (Get-Date).AddMinutes(3)
        while (-not (Test-Path (Join-Path $env:APPDATA 'Spotify\prefs')) -and (Get-Date) -lt $deadline) { Start-Sleep 5 }
    }
    Check 'E1' 'Официальный Spotify установлен (Spotify.exe на месте)' (Test-Path $spotifyExe)
    Get-Process Spotify -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep 3
} catch {
    Check 'E1' 'Установка официального Spotify' $false $_.Exception.Message
}

# ---------- 2. Официальный Spicetify ----------
try {
    Log 'Шаг 2: установка Spicetify официальным скриптом (spicetify.app)...'
    iex "& { $(irm https://spicetify.app/install.ps1) }" 2>&1 |
        Out-File (Join-Path $repo 'e2e-spicetify-install.log') -Encoding utf8
    $spice = Join-Path $env:LOCALAPPDATA 'spicetify\spicetify.exe'
    Check 'E2' 'Spicetify установлен (spicetify.exe на месте)' (Test-Path $spice) $spice
    Get-Process Spotify -ErrorAction SilentlyContinue | Stop-Process -Force
} catch {
    Check 'E2' 'Установка Spicetify' $false $_.Exception.Message
}

# ---------- 3. Первый запуск Spotify ----------
try {
    Log 'Шаг 3: первый запуск Spotify (создание prefs), затем закрытие...'
    $prefs = Join-Path $env:APPDATA 'Spotify\prefs'
    if (-not (Test-Path $prefs)) {
        Start-Process (Join-Path $env:APPDATA 'Spotify\Spotify.exe')
        $deadline = (Get-Date).AddMinutes(4)
        while (-not (Test-Path $prefs) -and (Get-Date) -lt $deadline) { Start-Sleep 5 }
        Get-Process Spotify -ErrorAction SilentlyContinue | Stop-Process -Force
        Start-Sleep 5
    }
    Check 'E3' 'prefs создан (Spotify запускался)' (Test-Path $prefs)
} catch {
    Check 'E3' 'Первый запуск Spotify' $false $_.Exception.Message
}

# ---------- 4. spicetify backup apply ----------
try {
    $spice = Join-Path $env:LOCALAPPDATA 'spicetify\spicetify.exe'
    Log 'Шаг 4: spicetify backup apply (до 12 минут)...'
    & $spice backup apply 2>&1 |
        Out-File (Join-Path $repo 'e2e-spice-backup.log') -Encoding utf8
    $code = $LASTEXITCODE
    Check 'E4' 'spicetify backup apply (exit 0)' ($code -eq 0) "exit=$code"
} catch {
    Check 'E4' 'spicetify backup apply' $false $_.Exception.Message
}

# ---------- 5. Установка Spotify Smooth ----------
try {
    Log 'Шаг 5: тихая установка SpotifySmooth_Setup.exe...'
    $log = Join-Path $repo 'e2e-installer.log'
    $t5 = Get-Date
    $p = Start-Process $exe -ArgumentList @('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART','/LOG=' + $log) -Wait -PassThru
    Resolve-SetupLog -FixedLog $log -Since $t5 -Prefix 'Setup'
    Check 'E5' 'Установщик завершился с кодом 0' ($p.ExitCode -eq 0) "exit=$($p.ExitCode)"
    $statePath = Join-Path $env:APPDATA 'SpotifySmooth\state.json'
    Check 'E5.state' 'state.json создан (применение зафиксировано)' (Test-Path $statePath)
    $config = Join-Path $env:APPDATA 'spicetify\config-xpui.ini'
    $cfg = Get-Content $config -Raw -ErrorAction SilentlyContinue
    Check 'E5.theme' 'config-xpui.ini: current_theme = SpotifySmooth' ($null -ne ($cfg | Select-String -Pattern 'current_theme\s*=\s*SpotifySmooth' -Quiet))
    Check 'E5.ext' 'config-xpui.ini: extensions содержит spotifySmooth.js' ($null -ne ($cfg | Select-String -Pattern 'spotifySmooth\.js' -Quiet))
    Check 'E5.files' 'Файлы темы и расширения в каталоге Spicetify' ((Test-Path (Join-Path $env:APPDATA 'spicetify\Themes\SpotifySmooth\user.css')) -and (Test-Path (Join-Path $env:APPDATA 'spicetify\Extensions\spotifySmooth.js')))
} catch {
    Check 'E5' 'Установка Spotify Smooth' $false $_.Exception.Message
}

# ---------- 6. Удаление с восстановлением ----------
try {
    Log 'Шаг 6: тихое удаление с восстановлением Spotify...'
    $unins = Join-Path $env:LOCALAPPDATA 'SpotifySmooth\unins000.exe'
    $log = Join-Path $repo 'e2e-uninstall.log'
    $t6 = Get-Date
    $p = Start-Process $unins -ArgumentList @('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART','/LOG=' + $log) -Wait -PassThru
    Resolve-SetupLog -FixedLog $log -Since $t6 -Prefix 'Uninstall'
    Check 'E6' 'Удаление завершилось с кодом 0' ($p.ExitCode -eq 0) "exit=$($p.ExitCode)"
    Start-Sleep 3
    Check 'E6.app' 'Каталог приложения удалён' (-not (Test-Path (Join-Path $env:LOCALAPPDATA 'SpotifySmooth')))
    Check 'E6.data' 'Данные SpotifySmooth удалены' (-not (Test-Path (Join-Path $env:APPDATA 'SpotifySmooth')))
    Check 'E6.theme' 'Тема удалена из каталога Spicetify' (-not (Test-Path (Join-Path $env:APPDATA 'spicetify\Themes\SpotifySmooth')))
} catch {
    Check 'E6' 'Удаление Spotify Smooth' $false $_.Exception.Message
}

# ---------- 7. Spotify не повреждён ----------
try {
    Check 'E7' 'Spotify.exe остался на месте (клиент не удалён/не повреждён)' (Test-Path (Join-Path $env:APPDATA 'Spotify\Spotify.exe'))
} catch { }

Add-Content -Path $reportPath -Value '' -Encoding utf8
if ($script:failCount -gt 0) {
    Add-Content -Path $reportPath -Value ("**Итог E2E: есть проваленные проверки ({0}). Подробности — в журналах задания.**" -f $script:failCount) -Encoding utf8
    Write-Host ("E2E_RESULT: PARTIAL/FAIL ({0})" -f $script:failCount)
} else {
    Add-Content -Path $reportPath -Value '**Итог E2E: все проверки пройдены на реальном Spotify + Spicetify.**' -Encoding utf8
    Write-Host 'E2E_RESULT: PASS'
}
exit 0
