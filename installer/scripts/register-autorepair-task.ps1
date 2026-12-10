<#
.SYNOPSIS
    register-autorepair-task.ps1 — регистрация автозадачи
    восстановления Spotify Smooth (ТЗ раздел 7: автоматическое
    повторное применение после обновлений Spotify).

.DESCRIPTION
    Создаёт задачу планировщика Windows, которая при каждом входе
    в систему запускает repair.ps1 -Silent. Repair идемпотентен и
    при отсутствии изменений выполняется за секунды; при несовместимых
    обновлениях Spotify безопасно отключает модификацию.

    Регистрация задачи текущего пользователя может потребовать
    подтверждения Windows (UAC) — при отказе запустите скрипт
    от имени администратора.

.PARAMETER Remove
    Удалить автозадачу вместо создания.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File register-autorepair-task.ps1
    powershell -ExecutionPolicy Bypass -File register-autorepair-task.ps1 -Remove
#>
[CmdletBinding()]
param(
    [switch]$Remove,
    [string]$TaskName = 'Spotify Smooth AutoRepair'
)

$ErrorActionPreference = 'Stop'

if ($Remove) {
    try {
        if (Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue) {
            Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
            Write-Host ("Автозадача '{0}' удалена." -f $TaskName)
        } else {
            Write-Host 'Автозадача не зарегистрирована.'
        }
    } catch {
        Write-Warning ('Не удалось удалить задачу: ' + $_.Exception.Message)
        Write-Host 'Запустите скрипт от имени администратора.'
        exit 1
    }
    exit 0
}

$repairScript = Join-Path $PSScriptRoot 'repair.ps1'
if (-not (Test-Path $repairScript)) {
    Write-Error ('Не найден repair.ps1 рядом со скриптом: ' + $repairScript)
    exit 1
}

try {
    $action = New-ScheduledTaskAction -Execute 'powershell.exe' `
        -Argument ('-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "{0}" -Silent' -f $repairScript)
    $trigger = New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME
    $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable `
        -ExecutionTimeLimit (New-TimeSpan -Minutes 10)
    Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger -Settings $settings `
        -Description 'Spotify Smooth: проверка совместимости и повторное применение модификации после обновлений Spotify.' -Force | Out-Null
    Write-Host ("Автозадача '{0}' зарегистрирована: при входе в систему repair.ps1 проверит совместимость и, если нужно, повторно применит модификацию." -f $TaskName)
    Write-Host 'Удалить автозадачу: register-autorepair-task.ps1 -Remove (или полное удаление Spotify Smooth: uninstall.ps1).'
    exit 0
} catch {
    Write-Warning ('Не удалось зарегистрировать задачу: ' + $_.Exception.Message)
    Write-Host 'Запустите скрипт от имени администратора и повторите. Автозадача необязательна: repair.ps1 можно запускать вручную.'
    exit 1
}
