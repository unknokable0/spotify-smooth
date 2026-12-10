<#
.SYNOPSIS
    uninstall.ps1 — полное удаление Spotify Smooth и восстановление
    оригинального состояния Spotify (ТЗ раздел 6).

.DESCRIPTION
    - Восстанавливает исходный config-xpui.ini из самой ранней
      резервной копии (состояние до первой установки Spotify Smooth).
    - Выполняет spicetify restore + apply (файлы клиента возвращаются
      из штатной резервной копии Spicetify).
    - Удаляет файлы темы SpotifySmooth и расширения spotifySmooth.js.
    - Удаляет состояние, журналы и резервные копии Spotify Smooth
      (можно сохранить журналы: -KeepLogs).
    - Пользовательские данные Spotify (библиотека, плейлисты,
      учётная запись, prefs) НЕ затрагиваются ни при каком сценарии.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File uninstall.ps1
#>
[CmdletBinding()]
param(
    [switch]$Silent,
    [switch]$KeepLogs
)

$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'common.psm1') -Force

$TaskName = 'Spotify Smooth AutoRepair'

function Main {
    Write-Host '=========================================================='
    Write-Host ' Spotify Smooth — удаление и восстановление Spotify'
    Write-Host '=========================================================='

    $smoothDataDir   = Get-SmoothDataDir
    $smoothBackupDir = Get-SmoothBackupDir

    $state = Get-SmoothState
    $spice = Find-Spicetify
    if (-not $spice -and $state -and $state.spicetifyPath -and (Test-Path $state.spicetifyPath)) {
        $spice = $state.spicetifyPath
    }

    if ($spice) {
        $spiceHome = Get-SpicetifyHome -SpicetifyPath $spice
        $configPath = Join-Path $spiceHome 'config-xpui.ini'

        # 1. Восстановить исходную конфигурацию Spicetify (до нас),
        #    если наша резервная копия существует.
        $backups = @(Get-ChildItem -Path $smoothBackupDir -Filter 'config-xpui-*.ini' -ErrorAction SilentlyContinue |
            Sort-Object Name)
        if ($backups.Count -gt 0 -and (Test-Path $configPath)) {
            Copy-Item -Path $backups[0].FullName -Destination $configPath -Force
            Write-SmoothLog ('Конфигурация Spicetify восстановлена из копии: ' + $backups[0].Name)
        } elseif (Test-Path $configPath) {
            # Копий нет (например, удаление вручную) — вернуть настройки
            # в безопасное состояние по умолчанию.
            Set-IniValue -Path $configPath -Section 'Setting' -Key 'current_theme' -Value 'Spotify'
            Set-IniValue -Path $configPath -Section 'Setting' -Key 'inject_css' -Value '0'
            Set-IniValue -Path $configPath -Section 'Setting' -Key 'replace_colors' -Value '0'
            Remove-IniListValue -Path $configPath -Section 'AdditionalOptions' -Key 'extensions' -Value 'spotifySmooth.js'
            Write-SmoothLog 'Резервных копий конфигурации нет; настройки возвращены к значениям по умолчанию.'
        }

        # 2. Вернуть оригинальные файлы клиента (штатный механизм Spicetify).
        $backupDir = Join-Path $spiceHome 'Backup'
        if (Test-Path $backupDir) {
            $res = Invoke-Spicetify -SpicetifyPath $spice -Arguments @('restore')
            if ($res.ExitCode -ne 0) {
                Write-SmoothLog 'spicetify restore завершился с ошибкой. Файлы клиента могли остаться с темой; проверьте запуск Spotify.' 'WARN'
            } else {
                Write-SmoothLog 'Оригинальные файлы клиента Spotify восстановлены (spicetify restore).'
            }
        } else {
            Write-SmoothLog 'Штатная резервная копия Spicetify отсутствует — файлы клиента не изменялись или уже восстановлены.'
        }

        # 3. Удалить файлы Spotify Smooth.
        $themeDir = Join-Path $spiceHome 'Themes\SpotifySmooth'
        if (Test-Path $themeDir) { Remove-Item -Path $themeDir -Recurse -Force }
        $extFile = Join-Path $spiceHome 'Extensions\spotifySmooth.js'
        if (Test-Path $extFile) { Remove-Item -Path $extFile -Force }
        Write-SmoothLog 'Файлы Spotify Smooth удалены из каталога Spicetify.'

        # 4. Пересобрать клиент с восстановленной конфигурацией.
        if (Test-Path $configPath) {
            Invoke-Spicetify -SpicetifyPath $spice -Arguments @('apply') | Out-Null
        }
    } else {
        Write-SmoothLog 'Spicetify не найден — удалять в каталоге Spicetify нечего; Spotify остаётся оригинальным.'
    }

    # 5. Убрать автозадачу восстановления, если регистрировалась.
    try {
        if (Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue) {
            Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
            Write-SmoothLog 'Автозадача восстановления удалена.'
        }
    } catch {
        Write-SmoothLog ('Не удалось удалить автозадачу (недостаточно прав): ' + $_.Exception.Message) 'WARN'
    }

    Write-SmoothLog 'Удаление Spotify Smooth завершено.'

    # 6. Данные Spotify Smooth (состояние, журналы, копии конфига).
    #    Удаляются последними, чтобы журналирование выше не пересоздало каталог.
    if (Test-Path $smoothDataDir) {
        if ($KeepLogs) {
            Get-ChildItem $smoothDataDir -Exclude 'logs' |
                Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
        } else {
            # До 5 попыток: антивирус/индексатор Windows могут кратко
            # удерживать только что записанные журналы.
            for ($i = 0; $i -lt 5 -and (Test-Path $smoothDataDir); $i++) {
                Remove-Item -Path $smoothDataDir -Recurse -Force -ErrorAction SilentlyContinue
                if (Test-Path $smoothDataDir) { Start-Sleep -Milliseconds 400 }
            }
        }
    }
    if (Test-Path $smoothDataDir) {
        $left = @(Get-ChildItem $smoothDataDir -Recurse -Force -ErrorAction SilentlyContinue |
            Select-Object -ExpandProperty FullName)
        Write-SmoothLog ('Каталог данных не удалён полностью после повторных попыток; остались: ' + ($left -join '; ')) 'WARN'
    }

    Write-Host ''
    Write-Host '==========================================================' -ForegroundColor Green
    Write-Host ' Spotify Smooth полностью удалён.' -ForegroundColor Green
    Write-Host ' Spotify восстановлен до оригинального состояния.'
    Write-Host ' Пользовательские данные Spotify (библиотека, плейлисты,' -ForegroundColor Green
    Write-Host ' учётная запись) не затрагивались.' -ForegroundColor Green
    Write-Host '==========================================================' -ForegroundColor Green
    exit 0
}

try {
    Main
} catch {
    Write-SmoothLog ('Ошибка удаления: ' + $_.Exception.Message) 'ERROR'
    Write-Host 'Если Spotify не запускается, выполните вручную: spicetify restore backup apply (см. docs/03, раздел «Проблемы»).'
    exit 50
}
