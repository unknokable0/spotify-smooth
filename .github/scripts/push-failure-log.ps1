# ============================================================
# Spotify Smooth — CI: сохранение диагностики при ошибке.
# Копирует журналы/отчёты в каталог ci/ и отправляет коммитом в main,
# чтобы причину сбоя можно было прочитать без доступа к логам Actions.
# Коммиты от GITHUB_TOKEN не запускают новый workflow (без петель).
# ============================================================
param([string]$Name = 'job')
$ErrorActionPreference = 'Continue'

try {
    git config user.name 'spotify-smooth-ci'
    git config user.email 'actions@users.noreply.github.com'

    New-Item -ItemType Directory -Force ci | Out-Null
    foreach ($f in @(
        'iscc-output.log',
        'install-nospotify.log','install-dummy.log','uninstall.log',
        'e2e-run.log','e2e-spicetify-install.log','e2e-spice-backup.log',
        'e2e-installer.log','e2e-uninstall.log',
        'CI-TEST-REPORT.md','E2E-REPORT.md'
    )) {
        if (Test-Path $f) { Copy-Item $f ("ci\" + $Name + "-" + $f) -Force }
    }

    # Журналы PowerShell-скриптов Spotify Smooth (трассировка install.ps1
    # и uninstall.ps1 — живёт в %APPDATA%\SpotifySmooth\logs)
    $smoothLogs = Join-Path $env:APPDATA 'SpotifySmooth\logs'
    if (Test-Path $smoothLogs) {
        Get-ChildItem $smoothLogs -Filter 'smooth-*.log' -ErrorAction SilentlyContinue | ForEach-Object {
            Copy-Item $_.FullName ("ci\" + $Name + "-smooth-" + $_.Name) -Force
        }
    }

    # Штатные журналы Inno Setup из %TEMP% (SetupLogging/UninstallLogging)
    foreach ($pat in @('Setup Log*.txt', 'Uninstall Log*.txt')) {
        Get-ChildItem -Path (Join-Path $env:TEMP $pat) -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTime -Descending | Select-Object -First 3 | ForEach-Object {
                Copy-Item $_.FullName ("ci\" + $Name + "-" + ($_.Name -replace '[\s#]', '_')) -Force
            }
    }

    git add ci 2>$null
    git diff --cached --quiet
    if ($LASTEXITCODE -eq 0) { Write-Host 'Нет изменений для коммита.'; exit 0 }

    git commit -m ("CI diagnostics: " + $Name + " [skip ci]") 2>$null

    for ($i = 0; $i -lt 3; $i++) {
        git pull --rebase origin main 2>$null
        git push origin HEAD:main 2>$null
        if ($LASTEXITCODE -eq 0) { Write-Host 'Диагностика отправлена в репозиторий.'; break }
        Start-Sleep 5
    }
} catch {
    Write-Host ("Не удалось сохранить диагностику: " + $_.Exception.Message)
}
exit 0
