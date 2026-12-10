<#
.SYNOPSIS
    install.ps1 — установка Spotify Smooth (применение системы
    анимаций к официальному клиенту Spotify через Spicetify).

.DESCRIPTION
    Сценарий соответствует шагам 1–10 раздела 6 ТЗ. Не требует прав
    администратора. Можно запускать как из исходников, так и из
    каталога установки ({app}\scripts).

.PARAMETER SmoothSource
    Корень проекта (папки theme и Extensions). По умолчанию
    определяется по расположению скрипта.

.PARAMETER SpicetifyPath
    Явный путь к spicetify.exe (если он вне PATH и стандартных мест).

.PARAMETER SkipSpicetifyInstall
    Не устанавливать Spicetify автоматически, если он не найден.

.PARAMETER Force
    Игнорировать предупреждения совместимости (не отменяет блокировку
    для известных несовместимых версий Spotify).

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File install.ps1

.NOTES
    Коды возврата: 0 — успех; 10 — Spotify не найден; 20 —
    несовместимость (блокировка); 30 — ошибка применения; 40 —
    непредвиденная ошибка.
#>
[CmdletBinding()]
param(
    [string]$SmoothSource = '',
    [string]$SpicetifyPath = '',
    [switch]$SkipSpicetifyInstall,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'common.psm1') -Force

function Main {
    Write-Host '=========================================================='
    Write-Host ' Spotify Smooth — установка (v' (Get-SmoothVersion) ')'
    Write-Host '=========================================================='

    # --- Шаг 1–2: проверка официального Spotify -----------------
    $spotify = Get-SpotifyInfo
    if (-not $spotify) {
        Write-SmoothLog 'Официальный Spotify не найден.' 'ERROR'
        Write-Host 'Установите официальный клиент с https://www.spotify.com/download/windows/'
        Write-Host 'и запустите его хотя бы один раз (войдите в аккаунт), затем повторите установку.'
        try {
            Start-Process 'https://www.spotify.com/download/windows/'
        } catch { }
        exit 10
    }
    Write-SmoothLog ("Найден Spotify {0}: {1}" -f $spotify.Version, $spotify.ExePath)

    # Spicetify требует, чтобы клиент запускался хотя бы один раз
    # (см. docs/01, «Источники» — Getting Started Spicetify).
    $prefs = Join-Path $env:APPDATA 'Spotify\prefs'
    if (-not (Test-Path $prefs)) {
        Write-SmoothLog 'Spotify ещё ни разу не запускался (нет файла prefs). Запустите Spotify, войдите в аккаунт и повторите установку.' 'ERROR'
        exit 10
    }

    # --- Шаг 3–4: Spicetify -------------------------------------
    $spice = $null
    if ($SpicetifyPath -and (Test-Path $SpicetifyPath)) {
        $spice = $SpicetifyPath
    } else {
        $spice = Find-Spicetify
        if (-not $spice -and -not $SkipSpicetifyInstall) {
            $spice = Install-Spicetify
        }
    }
    if (-not $spice) {
        Write-SmoothLog 'Spicetify не найден. Установите его по https://spicetify.app/docs/getting-started и повторите, либо не указывайте -SkipSpicetifyInstall.' 'ERROR'
        exit 20
    }
    $spiceVersion = Get-SpicetifyVersion -SpicetifyPath $spice
    Write-SmoothLog ("Найден Spicetify {0}: {1}" -f $spiceVersion, $spice)

    # --- Шаг 5–6: совместимость ---------------------------------
    $compatPath = Join-Path (Get-SmoothSourceRoot -ScriptRoot $PSScriptRoot -Explicit $SmoothSource) 'compat.json'
    if (-not (Test-Path $compatPath)) { $compatPath = Join-Path $PSScriptRoot '..\compat.json' }
    $compat = Test-SmoothCompatibility -SpicetifyVersion $spiceVersion -SpotifyVersion $spotify.Version -CompatJsonPath $compatPath
    switch ($compat.Level) {
        'block' {
            Write-SmoothLog $compat.Reason 'ERROR'
            Write-SmoothLog 'Модификация НЕ применена. Оригинальный Spotify не затронут.' 'ERROR'
            exit 20
        }
        'warn'  {
            if ($Force) {
                Write-SmoothLog ("Предупреждение совместимости проигнорировано (-Force): " + $compat.Reason) 'WARN'
            } else {
                Write-SmoothLog $compat.Reason 'WARN'
            }
        }
        default { Write-SmoothLog 'Проверка совместимости пройдена.' }
    }

    # --- Шаг 7: резервная копия и файлы --------------------------
    $sourceRoot = Get-SmoothSourceRoot -ScriptRoot $PSScriptRoot -Explicit $SmoothSource
    $spiceHome = Get-SpicetifyHome -SpicetifyPath $spice
    $configPath = Join-Path $spiceHome 'config-xpui.ini'
    if (-not (Test-Path $configPath)) {
        # Конфигурация создаётся при первом backup/apply.
        $res = Invoke-Spicetify -SpicetifyPath $spice -Arguments @('backup')
        if ($res.ExitCode -ne 0) {
            Write-SmoothLog 'spicetify backup завершился с ошибкой (см. журнал). Возможные причины: клиент не запускался, установка Spotify повреждена.' 'ERROR'
            exit 30
        }
    }
    Backup-SmoothConfig -ConfigPath $configPath
    Copy-SmoothFiles -SourceRoot $sourceRoot -SpicetifyHome $spiceHome | Out-Null

    # --- Шаг 8: применение системы анимаций ----------------------
    Set-IniValue -Path $configPath -Section 'Setting' -Key 'current_theme' -Value 'SpotifySmooth'
    Set-IniValue -Path $configPath -Section 'Setting' -Key 'inject_css' -Value '1'
    Set-IniValue -Path $configPath -Section 'Setting' -Key 'replace_colors' -Value '0'
    Add-IniListValue -Path $configPath -Section 'AdditionalOptions' -Key 'extensions' -Value 'spotifySmooth.js'

    $res = Invoke-Spicetify -SpicetifyPath $spice -Arguments @('apply')
    if ($res.ExitCode -ne 0) {
        Write-SmoothLog 'spicetify apply завершился с ошибкой. Пробую восстановить и применить заново (restore backup apply по FAQ Spicetify)...' 'WARN'
        Invoke-Spicetify -SpicetifyPath $spice -Arguments @('restore') | Out-Null
        Invoke-Spicetify -SpicetifyPath $spice -Arguments @('backup') | Out-Null
        Copy-SmoothFiles -SourceRoot $sourceRoot -SpicetifyHome $spiceHome | Out-Null
        Set-IniValue -Path $configPath -Section 'Setting' -Key 'current_theme' -Value 'SpotifySmooth'
        Set-IniValue -Path $configPath -Section 'Setting' -Key 'inject_css' -Value '1'
        Set-IniValue -Path $configPath -Section 'Setting' -Key 'replace_colors' -Value '0'
        Add-IniListValue -Path $configPath -Section 'AdditionalOptions' -Key 'extensions' -Value 'spotifySmooth.js'
        $res = Invoke-Spicetify -SpicetifyPath $spice -Arguments @('apply')
        if ($res.ExitCode -ne 0) {
            Write-SmoothLog 'Повторное применение не удалось. Откатываю конфигурацию и восстанавливаю оригинальный Spotify...' 'ERROR'
            Invoke-Spicetify -SpicetifyPath $spice -Arguments @('restore') | Out-Null
            exit 30
        }
    }

    # Проверка результата применения.
    $checksOk = (Test-Path (Join-Path $spiceHome 'Themes\SpotifySmooth\user.css')) -and
                (Test-Path (Join-Path $spiceHome 'Extensions\spotifySmooth.js'))
    if (-not $checksOk) {
        Write-SmoothLog 'Файлы модификации отсутствуют в каталоге Spicetify после применения.' 'ERROR'
        exit 30
    }

    # --- Шаг 9: фиксация состояния -------------------------------
    $state = [pscustomobject]@{
        smoothVersion   = (Get-SmoothVersion)
        spotifyVersion  = $spotify.Version
        spotifyPath     = $spotify.ExePath
        spicetifyPath   = $spice
        spicetifyVersion = $spiceVersion
        spicetifyHome   = $spiceHome
        installedAt     = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
    }
    Set-SmoothState $state

    # --- Шаг 10: итог --------------------------------------------
    Write-Host ''
    Write-Host '==========================================================' -ForegroundColor Green
    Write-Host ' Spotify Smooth установлен.' -ForegroundColor Green
    Write-Host ('  Spotify:          ' + $spotify.Version)
    Write-Host ('  Spicetify:        ' + $spiceVersion)
    Write-Host '  Система анимаций: применена (тема SpotifySmooth + расширение)'
    Write-Host '  Ярлык «Spotify» запускает обновлённый клиент.'
    Write-Host '  Удаление/восстановление: installer\scripts\uninstall.ps1'
    Write-Host '==========================================================' -ForegroundColor Green
    Write-SmoothLog 'Установка успешно завершена.'
    exit 0
}

function Get-SmoothVersion {
    try {
        $v = Join-Path (Get-SmoothSourceRoot -ScriptRoot $PSScriptRoot -Explicit $SmoothSource) 'version.json'
        if (Test-Path $v) { return ((Get-Content $v -Raw | ConvertFrom-Json).version) }
    } catch { }
    return '0.1.0'
}

try {
    Main
} catch {
    Write-SmoothLog ("Непредвиденная ошибка: " + $_.Exception.Message) 'ERROR'
    exit 40
}
