<#
.SYNOPSIS
    common.psm1 — общая библиотека скриптов Spotify Smooth.

.DESCRIPTION
    Локация Spicetify/Spotify, версии, совместимость, правка
    config-xpui.ini, копирование файлов модификации, журналирование.
    Требования: Windows PowerShell 5.1+ (входит в Windows 10/11).
    Функции не требуют прав администратора: всё работает в
    профиле пользователя.
#>

$script:SmoothDataDir   = Join-Path $env:APPDATA 'SpotifySmooth'
$script:SmoothLogDir    = Join-Path $script:SmoothDataDir 'logs'
$script:SmoothBackupDir = Join-Path $script:SmoothDataDir 'backups'

# ------------------------------------------------------------
# Журналирование
# ------------------------------------------------------------
function Write-SmoothLog {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Message,
        [ValidateSet('INFO', 'WARN', 'ERROR')][string]$Level = 'INFO'
    )
    if (-not (Test-Path $script:SmoothLogDir)) {
        New-Item -ItemType Directory -Path $script:SmoothLogDir -Force | Out-Null
    }
    $file = Join-Path $script:SmoothLogDir ('smooth-' + (Get-Date -Format 'yyyyMMdd') + '.log')
    $line = '{0} [{1}] {2}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Level, $Message
    Add-Content -Path $file -Value $line -Encoding UTF8
    switch ($Level) {
        'WARN'  { Write-Warning $Message }
        'ERROR' { Write-Host $Message -ForegroundColor Red }
        default { Write-Host $Message }
    }
}

# ------------------------------------------------------------
# Доступ к путям Spotify Smooth. Переменные $script: модуля
# НЕ видны вызывающим скриптам (uninstall.ps1, update.ps1),
# поэтому наружу отдаём их через эти функции.
# ------------------------------------------------------------
function Get-SmoothDataDir   { return $script:SmoothDataDir }
function Get-SmoothLogDir    { return $script:SmoothLogDir }
function Get-SmoothBackupDir { return $script:SmoothBackupDir }

# ------------------------------------------------------------
# Поиск и установка Spicetify
# ------------------------------------------------------------
function Find-Spicetify {
    $candidates = @()
    $cmd = Get-Command spicetify -ErrorAction SilentlyContinue
    if ($cmd) { $candidates += $cmd.Source }
    $candidates += @(
        (Join-Path $env:LOCALAPPDATA 'spicetify\spicetify.exe'),
        (Join-Path $env:APPDATA 'spicetify\spicetify.exe')
    )
    foreach ($c in $candidates) {
        if ($c -and (Test-Path $c)) { return $c }
    }
    return $null
}

function Install-Spicetify {
    # Официальный способ установки Spicetify (см. docs/01, раздел
    # «Источники»): https://raw.githubusercontent.com/spicetify/cli/main/install.ps1
    Write-SmoothLog 'Spicetify не найден. Запускаю официальную установку Spicetify (это занимает 1–2 минуты)...'
    $cmd = 'iwr -useb https://raw.githubusercontent.com/spicetify/cli/main/install.ps1 | iex'
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -Command $cmd
    if ($LASTEXITCODE -ne 0) {
        throw 'Официальная установка Spicetify завершилась с ошибкой. Установите Spicetify вручную по https://spicetify.app/docs/getting-started и повторите.'
    }
    # Установщик добавляет себя в PATH пользователя; в текущем
    # процессе переменная ещё не обновлена — ищем по известным путям.
    $path = Find-Spicetify
    if (-not $path) {
        throw 'Spicetify установлен, но не найден. Переустановите Spicetify или укажите путь параметром -SpicetifyPath.'
    }
    Write-SmoothLog "Spicetify установлен: $path"
    return $path
}

function Get-SpicetifyHome {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string]$SpicetifyPath)
    $res = Invoke-Spicetify -SpicetifyPath $SpicetifyPath -Arguments @('-c')
    if ($res.ExitCode -ne 0 -or -not $res.Output -or -not $res.Output[0]) {
        throw 'Не удалось получить путь конфигурации Spicetify (команда spicetify -c).'
    }
    $configPath = ([string]$res.Output[0]).Trim()
    return Split-Path -Parent $configPath
}

function Get-SpicetifyVersion {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string]$SpicetifyPath)
    $res = Invoke-Spicetify -SpicetifyPath $SpicetifyPath -Arguments @('-v')
    if ($res.Output) {
        $m = ([string]($res.Output -join ' ')) -match '(\d+\.\d+\.\d+)'
        if ($m) { return $Matches[1] }
    }
    return $null
}

# ------------------------------------------------------------
# Поиск Spotify
# ------------------------------------------------------------
function Get-SpotifyInfo {
    $candidates = @()
    $reg = Get-ItemProperty -Path 'HKCU:\Software\Spotify' -ErrorAction SilentlyContinue
    if ($reg -and $reg.InstallLocation) {
        $candidates += (Join-Path $reg.InstallLocation 'Spotify.exe')
    }
    $candidates += (Join-Path $env:APPDATA 'Spotify\Spotify.exe')
    foreach ($p in $candidates) {
        if ($p -and (Test-Path $p)) {
            return [pscustomobject]@{
                ExePath = $p
                Version = (Get-Item $p).VersionInfo.ProductVersion
            }
        }
    }
    return $null
}

# ------------------------------------------------------------
# Совместимость (compat.json)
# ------------------------------------------------------------
function Test-SmoothCompatibility {
    [CmdletBinding()]
    param(
        [string]$SpicetifyVersion,
        [string]$SpotifyVersion,
        [Parameter(Mandatory = $true)][string]$CompatJsonPath
    )
    $compat = Get-Content $CompatJsonPath -Raw | ConvertFrom-Json
    $result = [pscustomobject]@{ Level = 'ok'; Reason = '' }

    if ($SpicetifyVersion) {
        try {
            $min = [version]$compat.minSpicetify
            $cur = [version]$SpicetifyVersion
            if ($cur -lt $min) {
                $result.Level = 'block'
                $result.Reason = ('Версия Spicetify {0} ниже минимально поддерживаемой {1}. Обновите Spicetify (spicetify update) и повторите.' -f $cur, $min)
                return $result
            }
        } catch {
            $result.Level = 'warn'
            $result.Reason = "Не удалось разобрать версию Spicetify '$SpicetifyVersion'."
        }
    }

    if ($SpotifyVersion -and $compat.knownBadSpotify) {
        foreach ($bad in @($compat.knownBadSpotify)) {
            if ($SpotifyVersion -eq $bad) {
                $result.Level = 'block'
                $result.Reason = ('Версия Spotify {0} известна как несовместимая с модификацией. Для безопасности Spicetify будет откачен (spicetify restore).' -f $bad)
                return $result
            }
        }
    }

    if ($SpotifyVersion -and $compat.testedSpotify) {
        $found = $false
        foreach ($t in @($compat.testedSpotify)) { if ($SpotifyVersion -eq $t) { $found = $true } }
        if (-not $found) {
            $result.Level = 'warn'
            $result.Reason = ('Spotify {0} не входит в список протестированных версий (см. compat.json). Установка продолжается с предупреждением.' -f $SpotifyVersion)
        }
    }
    return $result
}

# ------------------------------------------------------------
# Работа с config-xpui.ini
# ------------------------------------------------------------
function Get-IniValue {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Section,
        [Parameter(Mandatory = $true)][string]$Key
    )
    if (-not (Test-Path $Path)) { return $null }
    $current = ''
    foreach ($line in @((Get-Content $Path))) {
        $t = $line.Trim()
        if ($t -match '^\[(.+)\]$') { $current = $Matches[1]; continue }
        if ($current -ieq $Section -and $t -imatch ('^' + [regex]::Escape($Key) + '\s*=')) {
            return (($t -split '=', 2)[1]).Trim()
        }
    }
    return $null
}

function Set-IniValue {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Section,
        [Parameter(Mandatory = $true)][string]$Key,
        [Parameter(Mandatory = $true)][AllowEmptyString()][string]$Value
    )
    $out = New-Object System.Collections.Generic.List[string]
    $current = ''
    $found = $false
    $sectionHeaderIndex = -1
    foreach ($line in @((Get-Content $Path))) {
        $t = $line.Trim()
        if ($t -match '^\[(.+)\]$') {
            # выходим из целевой секции: если ключ не был найден — вставляем в её конец
            if ($current -ieq $Section -and -not $found) {
                $out.Add(('{0} = {1}' -f $Key, $Value))
                $found = $true
            }
            $current = $Matches[1]
            if ($current -ieq $Section) { $sectionHeaderIndex = $out.Count }
            $out.Add($line)
            continue
        }
        if ($current -ieq $Section -and $t -imatch ('^' + [regex]::Escape($Key) + '\s*=')) {
            $out.Add(('{0} = {1}' -f $Key, $Value))
            $found = $true
            continue
        }
        $out.Add($line)
    }
    if (-not $found) {
        if ($sectionHeaderIndex -ge 0) {
            $out.Insert($sectionHeaderIndex + 1, ('{0} = {1}' -f $Key, $Value))
        } else {
            $out.Add('[' + $Section + ']')
            $out.Add(('{0} = {1}' -f $Key, $Value))
        }
    }
    $enc = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllLines($Path, $out, $enc)
}

function Add-IniListValue {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Section,
        [Parameter(Mandatory = $true)][string]$Key,
        [Parameter(Mandatory = $true)][string]$Value
    )
    $cur = Get-IniValue -Path $Path -Section $Section -Key $Key
    $items = @()
    if ($cur) { $items = @(($cur -split '[,;]') | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }
    if (@($items) -icontains $Value) { return $false }
    $new = (@($items) + $Value) -join ','
    Set-IniValue -Path $Path -Section $Section -Key $Key -Value $new
    return $true
}

function Remove-IniListValue {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Section,
        [Parameter(Mandatory = $true)][string]$Key,
        [Parameter(Mandatory = $true)][string]$Value
    )
    $cur = Get-IniValue -Path $Path -Section $Section -Key $Key
    if (-not $cur) { return $false }
    $items = @(($cur -split '[,;]') | ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_ -ine $Value })
    if ($items.Count -gt 0) {
        Set-IniValue -Path $Path -Section $Section -Key $Key -Value ($items -join ',')
    } else {
        Set-IniValue -Path $Path -Section $Section -Key $Key -Value ''
    }
    return $true
}

# ------------------------------------------------------------
# Файлы и конфигурация модификации
# ------------------------------------------------------------
function Backup-SmoothConfig {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string]$ConfigPath)
    if (-not (Test-Path $ConfigPath)) { return }
    if (-not (Test-Path $script:SmoothBackupDir)) {
        New-Item -ItemType Directory -Path $script:SmoothBackupDir -Force | Out-Null
    }
    $dest = Join-Path $script:SmoothBackupDir ('config-xpui-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.ini')
    Copy-Item -Path $ConfigPath -Destination $dest -Force
    Write-SmoothLog "Резервная копия конфигурации Spicetify: $dest"
}

function Copy-SmoothFiles {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$SourceRoot,
        [Parameter(Mandatory = $true)][string]$SpicetifyHome
    )
    $themeSrc = Join-Path $SourceRoot 'theme'
    $extSrc   = Join-Path $SourceRoot 'Extensions\spotifySmooth.js'
    if (-not (Test-Path (Join-Path $themeSrc 'user.css'))) { throw "Не найдена тема: $themeSrc" }
    if (-not (Test-Path $extSrc)) { throw "Не найдено расширение: $extSrc" }

    $themeDest = Join-Path $SpicetifyHome 'Themes\SpotifySmooth'
    $extDest   = Join-Path $SpicetifyHome 'Extensions'
    New-Item -ItemType Directory -Path $themeDest, $extDest -Force | Out-Null
    Copy-Item -Path (Join-Path $themeSrc '*') -Destination $themeDest -Recurse -Force
    Copy-Item -Path $extSrc -Destination $extDest -Force
    Write-SmoothLog "Файлы модификации скопированы: $themeDest, $extDest"
    return [pscustomobject]@{ ThemeDir = $themeDest; ExtensionPath = (Join-Path $extDest 'spotifySmooth.js') }
}

# ------------------------------------------------------------
# Состояние установки (state.json)
# ------------------------------------------------------------
function Get-SmoothState {
    $p = Join-Path $script:SmoothDataDir 'state.json'
    if (Test-Path $p) {
        try { return Get-Content $p -Raw | ConvertFrom-Json } catch { return $null }
    }
    return $null
}

function Set-SmoothState {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)]$State)
    if (-not (Test-Path $script:SmoothDataDir)) {
        New-Item -ItemType Directory -Path $script:SmoothDataDir -Force | Out-Null
    }
    $State | ConvertTo-Json -Depth 4 | Set-Content -Path (Join-Path $script:SmoothDataDir 'state.json') -Encoding UTF8
}

# ------------------------------------------------------------
# Запуск spicetify
# ------------------------------------------------------------
function Invoke-Spicetify {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$SpicetifyPath,
        [Parameter(Mandatory = $true)][string[]]$Arguments
    )
    Write-SmoothLog ('Выполняю: spicetify ' + ($Arguments -join ' '))
    $out = & $SpicetifyPath @Arguments 2>&1
    $code = $LASTEXITCODE
    foreach ($line in @($out)) {
        if ($line) { Write-SmoothLog ('  | ' + ([string]$line).TrimEnd()) }
    }
    return [pscustomobject]@{ ExitCode = $code; Output = @($out) }
}

# ------------------------------------------------------------
# Корень исходников
# ------------------------------------------------------------
function Get-SmoothSourceRoot {
    [CmdletBinding()]
    param(
        [string]$Explicit,
        [Parameter(Mandatory = $true)][string]$ScriptRoot
    )
    if ($Explicit) { return $Explicit }
    # Возможные раскладки: <root>\installer\scripts и <root>\scripts
    foreach ($rel in @('..\..', '..')) {
        try {
            $r = (Resolve-Path (Join-Path $ScriptRoot $rel)).Path
        } catch { continue }
        if ((Test-Path (Join-Path $r 'theme\user.css')) -and (Test-Path (Join-Path $r 'Extensions\spotifySmooth.js'))) {
            return $r
        }
    }
    throw 'Не удалось определить корень Spotify Smooth (папки theme и Extensions). Укажите параметр -SmoothSource.'
}

Export-ModuleMember -Function `
    Write-SmoothLog, Find-Spicetify, Install-Spicetify, Get-SpicetifyHome, Get-SpicetifyVersion, `
    Get-SpotifyInfo, Test-SmoothCompatibility, Get-IniValue, Set-IniValue, Add-IniListValue, `
    Remove-IniListValue, Backup-SmoothConfig, Copy-SmoothFiles, Get-SmoothState, Set-SmoothState, `
    Invoke-Spicetify, Get-SmoothSourceRoot, Get-SmoothDataDir, Get-SmoothLogDir, Get-SmoothBackupDir
