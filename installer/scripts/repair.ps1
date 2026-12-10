<#
.SYNOPSIS
    repair.ps1 — проверка и восстановление Spotify Smooth
    (ТЗ разделы 7–8: реакция на обновления Spotify).

.DESCRIPTION
    Запускается вручную или по автозадаче (register-autorepair-task.ps1).

    Логика:
    - Если версия Spotify не менялась — просто повторно применяет
      файлы модификации (идемпотентный ремонт).
    - Если Spotify обновился:
        * несовместимая (известно плохая) версия — безопасно ОТКЛЮЧАЕТ
          модификацию (spicetify restore), не ломая клиент;
        * непротестированная версия — предупреждает и повторно
          применяет модификацию (CSS-слой деградирует безопасно);
        * совместимая — повторно применяет модификацию.
    - Если Spicetify слишком стар — сначала пробует spicetify update.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File repair.ps1 -Silent
#>
[CmdletBinding()]
param(
    [switch]$Silent,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'common.psm1') -Force

function Invoke-SafeDisable {
    # Безопасное отключение: вернуть клиент к оригиналу, снять
    # модификацию, ничего не сломать (ТЗ раздел 7).
    param([string]$SpicetifyPath, [string]$Reason)
    Write-SmoothLog ('Безопасное отключение Spotify Smooth: ' + $Reason) 'WARN'
    try {
        Invoke-Spicetify -SpicetifyPath $SpicetifyPath -Arguments @('restore') | Out-Null
        $spiceHome = Get-SpicetifyHome -SpicetifyPath $SpicetifyPath
        $themeDir = Join-Path $spiceHome 'Themes\SpotifySmooth'
        if (Test-Path $themeDir) { Remove-Item $themeDir -Recurse -Force }
        $extFile = Join-Path $spiceHome 'Extensions\spotifySmooth.js'
        if (Test-Path $extFile) { Remove-Item $extFile -Force }
        $configPath = Join-Path $spiceHome 'config-xpui.ini'
        if (Test-Path $configPath) {
            Remove-IniListValue -Path $configPath -Section 'AdditionalOptions' -Key 'extensions' -Value 'spotifySmooth.js'
            Invoke-Spicetify -SpicetifyPath $SpicetifyPath -Arguments @('apply') | Out-Null
        }
        Write-SmoothLog 'Модификация отключена, Spotify работает в оригинальном виде. Обновления модификации появятся в репозитории проекта.'
    } catch {
        Write-SmoothLog ('Ошибка безопасного отключения: ' + $_.Exception.Message) 'ERROR'
    }
}

function Invoke-Reapply {
    # Повторное применение файлов модификации (идемпотентно).
    param([string]$SpicetifyPath, [string]$SourceRoot)
    $spiceHome = Get-SpicetifyHome -SpicetifyPath $SpicetifyPath
    Copy-SmoothFiles -SourceRoot $SourceRoot -SpicetifyHome $spiceHome | Out-Null
    $configPath = Join-Path $spiceHome 'config-xpui.ini'
    if (-not (Test-Path $configPath)) { Invoke-Spicetify -SpicetifyPath $SpicetifyPath -Arguments @('backup') | Out-Null }
    Set-IniValue -Path $configPath -Section 'Setting' -Key 'current_theme' -Value 'SpotifySmooth'
    Set-IniValue -Path $configPath -Section 'Setting' -Key 'inject_css' -Value '1'
    Set-IniValue -Path $configPath -Section 'Setting' -Key 'replace_colors' -Value '0'
    Add-IniListValue -Path $configPath -Section 'AdditionalOptions' -Key 'extensions' -Value 'spotifySmooth.js'
    $res = Invoke-Spicetify -SpicetifyPath $SpicetifyPath -Arguments @('apply')
    return ($res.ExitCode -eq 0)
}

function Main {
    Write-SmoothLog '=== Spotify Smooth: проверка и восстановление ==='

    $state = Get-SmoothState
    if (-not $state) {
        Write-SmoothLog 'Spotify Smooth не установлен (state.json отсутствует). Запустите install.ps1.' 'WARN'
        exit 0
    }

    $spice = Find-Spicetify
    if (-not $spice -and $state.spicetifyPath -and (Test-Path $state.spicetifyPath)) { $spice = $state.spicetifyPath }
    if (-not $spice) {
        Write-SmoothLog 'Spicetify не найден. Если модификация работала ранее — возможно, Spicetify удалён. Установите Spicetify и повторите.' 'WARN'
        exit 0
    }

    # Spicetify устарел? Пробуем обновить.
    $spiceVersion = Get-SpicetifyVersion -SpicetifyPath $spice
    $compatPath = Join-Path $PSScriptRoot '..\compat.json'
    if (-not (Test-Path $compatPath)) { $compatPath = Join-Path $PSScriptRoot '..\..\compat.json' }
    $compat = Test-SmoothCompatibility -SpicetifyVersion $spiceVersion -SpotifyVersion $null -CompatJsonPath $compatPath
    if ($compat.Level -eq 'block') {
        Write-SmoothLog 'Версия Spicetify ниже поддерживаемой. Пробую spicetify update...' 'WARN'
        Invoke-Spicetify -SpicetifyPath $spice -Arguments @('update') | Out-Null
        $spiceVersion = Get-SpicetifyVersion -SpicetifyPath $spice
        $compat = Test-SmoothCompatibility -SpicetifyVersion $spiceVersion -SpotifyVersion $null -CompatJsonPath $compatPath
        if ($compat.Level -eq 'block') {
            Invoke-SafeDisable -SpicetifyPath $spice -Reason $compat.Reason
            exit 0
        }
    }

    # Обновился ли Spotify с момента установки?
    $spotify = Get-SpotifyInfo
    $currentSpotify = if ($spotify) { $spotify.Version } else { $null }
    $installedSpotify = $state.spotifyVersion
    $versionChanged = ($installedSpotify -and $currentSpotify -and ($installedSpotify -ne $currentSpotify))

    if ($versionChanged) {
        Write-SmoothLog ("Версия Spotify изменилась: было {0}, стало {1}." -f $installedSpotify, $currentSpotify) 'WARN'
        $c = Test-SmoothCompatibility -SpicetifyVersion $spiceVersion -SpotifyVersion $currentSpotify -CompatJsonPath $compatPath
        switch ($c.Level) {
            'block' {
                Invoke-SafeDisable -SpicetifyPath $spice -Reason $c.Reason
                exit 0
            }
            'warn' {
                Write-SmoothLog $c.Reason 'WARN'
                if (-not $Force) {
                    Write-SmoothLog 'Повторное применение будет выполнено: CSS-слой при несовпадении селекторов деградирует безопасно (анимации просто исчезнут, Spotify не пострадает).' 'INFO'
                }
            }
            default { Write-SmoothLog 'Новая версия Spotify совместима.' }
        }
    } else {
        Write-SmoothLog 'Версия Spotify не изменилась. Выполняется идемпотентный ремонт.'
    }

    # Источник файлов: каталог установки ({app}\..\..) или репозиторий.
    try {
        $sourceRoot = Get-SmoothSourceRoot -ScriptRoot $PSScriptRoot -Explicit ''
    } catch {
        $sourceRoot = ''
    }
    if (-not $sourceRoot) {
        Write-SmoothLog 'Файлы модификации не найдены рядом со скриптом; обновите установку через update.ps1 или повторную установку.' 'ERROR'
        exit 50
    }

    $ok = Invoke-Reapply -SpicetifyPath $spice -SourceRoot $sourceRoot
    if ($ok) {
        # Обновить зафиксированную версию Spotify в состоянии.
        $state.spotifyVersion = $currentSpotify
        $state.lastRepairedAt = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
        Set-SmoothState $state
        Write-SmoothLog 'Спотифай Smooth применён успешно.' 'INFO'
        exit 0
    } else {
        Write-SmoothLog 'spicetify apply не удался. Пробую восстановить клиент (безопасный режим).' 'ERROR'
        Invoke-SafeDisable -SpicetifyPath $spice -Reason 'Не удалось применить модификацию (ошибка apply).'
        exit 50
    }
}

try {
    Main
} catch {
    Write-SmoothLog ('Ошибка восстановления: ' + $_.Exception.Message) 'ERROR'
    exit 50
}
