<#
.SYNOPSIS
    update.ps1 — независимая система обновлений Spotify Smooth
    (ТЗ раздел 7).

.DESCRIPTION
    - Сравнивает установленную версию с версией в удалённом
      репозитории проекта (version.json).
    - При наличии новой версии скачивает релизный ZIP из
      GitHub Releases, проверяет целостность (SHA-256).
    - Создаёт резервную копию текущих файлов модификации.
    - Применяет новую версию (install.ps1 из распакованного архива).
    - При сбое автоматически откатывается к предыдущей версии.

    Обновления Spotify НЕ блокируются и НЕ подменяются: этот скрипт
    обновляет только файлы Spotify Smooth.

.PARAMETER RepoUrl
    URL репозитория проекта, например https://github.com/user/spotify-smooth.
    По умолчанию берётся из version.json (repoUrl).

.PARAMETER Branch
    Ветка с version.json (по умолчанию main).

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File update.ps1 -CheckOnly
    powershell -ExecutionPolicy Bypass -File update.ps1

.NOTES
    Коды возврата: 0 — успешно/обновлений нет; 50 — ошибка обновления
    (с автоматическим откатом); 60 — не настроен репозиторий.
#>
[CmdletBinding()]
param(
    [string]$RepoUrl = '',
    [string]$Branch = 'main',
    [switch]$CheckOnly,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'common.psm1') -Force

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

function Get-RepoParts {
    param([Parameter(Mandatory = $true)][string]$Url)
    $u = $Url.TrimEnd('/')
    if ($u -match '^https://github\.com/([^/]+)/([^/]+?)(\.git)?$') {
        return [pscustomobject]@{ Owner = $Matches[1]; Repo = $Matches[2]; Raw = ('https://raw.githubusercontent.com/{0}/{1}' -f $Matches[1], $Matches[2]); Api = ('https://api.github.com/repos/{0}/{1}' -f $Matches[1], $Matches[2]) }
    }
    throw ('URL репозитория не распознан: ' + $Url)
}

function Main {
    # --- Определяем адрес репозитория ---------------------------
    if (-not $RepoUrl) {
        $candidates = @(
            (Join-Path $script:SmoothDataDir 'version.json'),
            (Join-Path $PSScriptRoot '..\..\version.json'),
            (Join-Path $PSScriptRoot '..\version.json')
        )
        foreach ($c in $candidates) {
            if (Test-Path $c) {
                $meta = Get-Content $c -Raw | ConvertFrom-Json
                if ($meta.repoUrl) { $RepoUrl = $meta.repoUrl; break }
            }
        }
    }
    if (-not $RepoUrl -or $RepoUrl -eq 'REPLACE_WITH_YOUR_REPO_URL') {
        Write-SmoothLog 'Адрес репозитория не настроен. Укажите -RepoUrl https://github.com/<user>/<repo> или заполните repoUrl в version.json при сборке релиза (см. docs/04).' 'ERROR'
        exit 60
    }
    $repo = Get-RepoParts -Url $RepoUrl

    # --- Текущая версия -----------------------------------------
    $state = Get-SmoothState
    $localVersion = $null
    if ($state -and $state.smoothVersion) { $localVersion = $state.smoothVersion }
    if (-not $localVersion) { $localVersion = '0.0.0' }
    Write-SmoothLog ("Установленная версия Spotify Smooth: " + $localVersion)

    # --- Удалённая версия ---------------------------------------
    $remoteUrl = ('{0}/{1}/version.json' -f $repo.Raw, $Branch)
    try {
        $remote = Invoke-RestMethod -Uri $remoteUrl -UseBasicParsing
    } catch {
        Write-SmoothLog ('Не удалось получить ' + $remoteUrl + ' : ' + $_.Exception.Message) 'ERROR'
        exit 50
    }
    Write-SmoothLog ('Последняя версия в репозитории: ' + $remote.version)

    $lv = [version]'0.0.0'; $rv = [version]'0.0.0'
    try { $lv = [version]$localVersion } catch { }
    try { $rv = [version]$remote.version } catch { }

    if ($rv -le $lv) {
        Write-SmoothLog 'Обновление не требуется: установлена последняя версия.'
        exit 0
    }
    if ($CheckOnly) {
        Write-SmoothLog ('Доступна новая версия: ' + $remote.version + '. Запустите update.ps1 без -CheckOnly для обновления.')
        exit 0
    }

    # --- Скачивание релизного архива ----------------------------
    $tmp = Join-Path $env:TEMP ('SpotifySmooth-update-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $tmp -Force | Out-Null
    try {
        $release = Invoke-RestMethod -Uri ($repo.Api + '/releases/latest') -UseBasicParsing
        $asset = $null
        foreach ($a in @($release.assets)) {
            if ($a.name -like ('*{0}*.zip' -f $remote.version) -or $a.name -like '*.zip') { $asset = $a; break }
        }
        if (-not $asset) { throw 'В последнем релизе не найден ZIP-архив.' }

        $zipPath = Join-Path $tmp $asset.name
        Write-SmoothLog ('Скачиваю релиз: ' + $asset.name)
        Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $zipPath -UseBasicParsing

        # --- Проверка целостности (ТЗ раздел 7) -----------------
        if ($remote.archiveSha256) {
            $hash = (Get-FileHash -Path $zipPath -Algorithm SHA256).Hash.ToLower()
            if ($hash -ne $remote.archiveSha256.ToLower()) {
                throw ('Проверка целостности архива не пройдена. Ожидалось: ' + $remote.archiveSha256 + ', получено: ' + $hash)
            }
            Write-SmoothLog 'Проверка целостности (SHA-256) пройдена.'
        } elseif ($Force) {
            Write-SmoothLog 'archiveSha256 не задан в version.json — проверка целостности пропущена (-Force).' 'WARN'
        } else {
            throw 'В version.json релиза не задан archiveSha256. Обновление отклонено (проверка целостности невозможна). Запустите с -Force, чтобы пропустить.'
        }

        # --- Распаковка ------------------------------------------
        $extract = Join-Path $tmp 'extract'
        Expand-Archive -Path $zipPath -DestinationPath $extract -Force
        if (-not (Test-Path (Join-Path $extract 'theme\user.css'))) { throw 'В архиве не найдена тема (theme/user.css). Архив повреждён или имеет неверную структуру.' }

        # --- Резервная копия текущих файлов ----------------------
        $spice = Find-Spicetify
        if (-not $spice -and $state) { $spice = $state.spicetifyPath }
        $backupDir = Join-Path $script:SmoothBackupDir ('smooth-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
        if ($spice -and (Test-Path $spice)) {
            $spiceHome = Get-SpicetifyHome -SpicetifyPath $spice
            New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
            $prevTheme = Join-Path $spiceHome 'Themes\SpotifySmooth'
            if (Test-Path $prevTheme) { Copy-Item $prevTheme (Join-Path $backupDir 'Themes') -Recurse -Force }
            $prevExt = Join-Path $spiceHome 'Extensions\spotifySmooth.js'
            if (Test-Path $prevExt) { Copy-Item $prevExt (Join-Path $backupDir 'Extensions') -Recurse -Force }
            Write-SmoothLog ('Резервная копия предыдущей версии: ' + $backupDir)
        }

        # --- Применение новой версии -----------------------------
        Write-SmoothLog 'Применяю новую версию Spotify Smooth...'
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $extract 'installer\scripts\install.ps1') -SmoothSource $extract -Force
        if ($LASTEXITCODE -ne 0) { throw ('Установка новой версии завершилась с кодом ' + $LASTEXITCODE) }

        Write-SmoothLog ('Обновление до версии ' + $remote.version + ' выполнено успешно.')
        exit 0
    } catch {
        Write-SmoothLog ('Обновление не удалось: ' + $_.Exception.Message) 'ERROR'
        Write-SmoothLog ('Откат к предыдущей версии. Резервная копия: ' + $backupDir) 'WARN'
        if ($spice -and (Test-Path $spice) -and (Test-Path $backupDir)) {
            try {
                $spiceHome = Get-SpicetifyHome -SpicetifyPath $spice
                if (Test-Path (Join-Path $backupDir 'Themes')) {
                    Copy-Item (Join-Path $backupDir 'Themes\*') (Join-Path $spiceHome 'Themes\SpotifySmooth') -Recurse -Force
                }
                if (Test-Path (Join-Path $backupDir 'Extensions')) {
                    Copy-Item (Join-Path $backupDir 'Extensions\*') (Join-Path $spiceHome 'Extensions') -Recurse -Force
                }
                Invoke-Spicetify -SpicetifyPath $spice -Arguments @('apply') | Out-Null
                Write-SmoothLog 'Откат выполнен: предыдущая версия Spotify Smooth снова активна.'
            } catch {
                Write-SmoothLog ('Ошибка отката: ' + $_.Exception.Message + ' Выполните repair.ps1 или reinstall.') 'ERROR'
            }
        }
        exit 50
    } finally {
        if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
    }
}

try {
    Main
} catch {
    Write-SmoothLog ('Непредвиденная ошибка обновления: ' + $_.Exception.Message) 'ERROR'
    exit 50
}
