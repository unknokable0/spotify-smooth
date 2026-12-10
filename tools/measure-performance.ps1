<#
.SYNOPSIS
    measure-performance.ps1 — инструмент замеров производительности
    Spotify (ТЗ разделы 4 и 9).

.DESCRIPTION
    Снимает метрики процесса Spotify.exe через равные интервалы и
    сохраняет их в CSV, затем печатает сводку (среднее, p95).

    Честное ограничение (ТЗ раздел 4: «не заявлять об улучшении
    производительности без измерений»): FPS по счётчикам Windows
    без внешних инструментов получить нельзя. Для FPS используйте
    бесплатный PresentMon (github.com/GameTechDev/PresentMon) или
    оверлей GeForce/MSI Afterburner по протоколу из
    docs/05_отчёт_о_тестировании.md. Этот скрипт надёжно
    фиксирует CPU, RAM, число потоков и дескрипторов, а также
    время запуска приложения (режим -MeasureStartup).

.PARAMETER Minutes
    Длительность замера (по умолчанию 5).

.PARAMETER IntervalSeconds
    Интервал выборки (по умолчанию 1).

.PARAMETER OutCsv
    Путь к CSV-файлу результатов.

.PARAMETER MeasureStartup
    Вместо наблюдения: перезапустить Spotify, измерить время до
    появления окна и процесса (секунды с точностью до десятых).

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File measure-performance.ps1 -Minutes 5 -OutCsv .\spotify-perf.csv
    powershell -ExecutionPolicy Bypass -File measure-performance.ps1 -MeasureStartup
#>
[CmdletBinding()]
param(
    [int]$Minutes = 5,
    [int]$IntervalSeconds = 1,
    [string]$OutCsv = '',
    [switch]$MeasureStartup
)

$ErrorActionPreference = 'Stop'
$ProcessName = 'Spotify'

if (-not $OutCsv) {
    $OutCsv = Join-Path (Get-Location) ('spotify-perf-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.csv')
}

function Get-SpotifyProcesses {
    Get-Process -Name $ProcessName -ErrorAction SilentlyContinue
}

if ($MeasureStartup) {
    # --- Замер времени запуска -----------------------------------
    $spotifyExe = Join-Path $env:APPDATA 'Spotify\Spotify.exe'
    if (-not (Test-Path $spotifyExe)) { Write-Error 'Spotify.exe не найден в %APPDATA%\Spotify.'; exit 1 }
    Get-Process -Name $ProcessName -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 3

    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    Start-Process -FilePath $spotifyExe
    $processSeen = $false
    $windowSeen = $false
    while ($sw.Elapsed.TotalSeconds -lt 120) {
        if (-not $processSeen) {
            if (Get-SpotifyProcesses) { $processSeen = $true; $tProc = $sw.Elapsed.TotalSeconds }
        }
        if ($processSeen -and -not $windowSeen) {
            $p = Get-SpotifyProcesses | Where-Object { $_.MainWindowHandle -ne 0 }
            if ($p) { $windowSeen = $true; $tWin = $sw.Elapsed.TotalSeconds; break }
        }
        Start-Sleep -Milliseconds 100
    }
    $sw.Stop()
    Write-Host ('Процесс появился через: ' + $(if ($processSeen) { [math]::Round($tProc, 1) } else { '>120' }) + ' c')
    Write-Host ('Главное окно появилось через: ' + $(if ($windowSeen) { [math]::Round($tWin, 1) } else { '>120' }) + ' c')
    Write-Host 'Повторите замер 5 раз и усредните (см. протокол в docs/05).'
    exit 0
}

# --- Периодическая фиксация метрик ------------------------------
Write-Host ('Замер производительности Spotify: ' + $Minutes + ' мин, интервал ' + $IntervalSeconds + ' c.')
Write-Host 'CSV: ' $OutCsv
Write-Host 'Во время замера выполняйте заранее определённый сценарий (навигация, поиск, переключение треков) — см. docs/05.'

$rows = New-Object System.Collections.Generic.List[object]
$end = (Get-Date).AddMinutes($Minutes)
while ((Get-Date) -lt $end) {
    $procs = Get-SpotifyProcesses
    if ($procs) {
        $ws = ($procs | Measure-Object -Property WorkingSet64 -Sum).Sum / 1MB
        $pm = ($procs | Measure-Object -Property PrivateMemorySize64 -Sum).Sum / 1MB
        $cpu = ($procs | Measure-Object -Property TotalProcessorTime -Sum).TotalSeconds
        $handles = ($procs | Measure-Object -Property HandleCount -Sum).Sum
        $threads = ($procs | Measure-Object -Property Threads -Sum).Sum.Count
        $rows.Add([pscustomobject]@{
            Time        = (Get-Date -Format 'HH:mm:ss')
            Instances   = $procs.Count
            CpuTotalSec = [math]::Round($cpu, 2)
            RamWSMb     = [math]::Round($ws, 1)
            RamPrivateMb= [math]::Round($pm, 1)
            Handles     = $handles
            Threads     = $threads
        })
    } else {
        $rows.Add([pscustomobject]@{
            Time = (Get-Date -Format 'HH:mm:ss'); Instances = 0; CpuTotalSec = ''
            RamWSMb = ''; RamPrivateMb = ''; Handles = ''; Threads = ''
        })
    }
    Start-Sleep -Seconds $IntervalSeconds
}

$rows | Export-Csv -Path $OutCsv -NoTypeInformation -Encoding UTF8

# --- Сводка -------------------------------------------------------
$valid = @($rows | Where-Object { $_.Instances -gt 0 })
Write-Host ''
Write-Host '=== Сводка ==='
if ($valid.Count -gt 1) {
    $first = $valid[0]; $last = $valid[-1]
    $cpuDelta = [double]$last.CpuTotalSec - [double]$first.CpuTotalSec
    $minutesElapsed = ($valid.Count - 1) * $IntervalSeconds / 60.0
    if ($minutesElapsed -gt 0) {
        Write-Host ('Средняя загрузка CPU:    ' + [math]::Round($cpuDelta / $minutesElapsed / 100.0 / [Environment]::ProcessorCount * 1000, 1) + ' % одного ядра (оценка)')
    }
    $rams = @($valid | ForEach-Object { [double]$_.RamWSMb })
    $sorted = $rams | Sort-Object
    $p95 = $sorted[[int][math]::Floor($sorted.Count * 0.95) - 1]
    Write-Host ('RAM (Working Set):       среднее ' + [math]::Round(($rams | Measure-Object -Average).Average, 1) + ' МБ, p95 ' + [math]::Round($p95, 1) + ' МБ, максимум ' + [math]::Round(($rams | Measure-Object -Maximum).Maximum, 1) + ' МБ')
    Write-Host ('Потоков (последний срез): ' + $last.Threads)
    Write-Host ('Дескрипторов:            ' + $last.Handles)
} else {
    Write-Host 'Процесс Spotify не был запущен в течение замера.'
}
Write-Host ('Полные данные: ' + $OutCsv)
Write-Host 'Сравните оригинальный Spotify и Spotify Smooth по одинаковому сценарию (docs/05, раздел «Замеры до/после»).'
