; ============================================================
; Spotify Smooth 0.1.0 — установщик (Inno Setup 6)
;
; Ключевые решения:
;   - установка в профиль пользователя (права администратора
;     НЕ требуются; Spotify также ставится в профиль);
;   - установщик НЕ содержит клиент Spotify: он проверяет наличие
;     официального Spotify и при отсутствии предлагает загрузить
;     его с официального сайта (ТЗ раздел 6, шаг 4);
;   - вся логика установки/удаления — в PowerShell-скриптах
;     (installer/scripts), Inno отвечает за интерфейс и файлы;
;   - русский интерфейс (штатный Russian.isl Inno Setup).
; ============================================================

#define SmoothVersion "0.1.0"
#define SmoothAppName "Spotify Smooth"

[Setup]
AppId={{D4B7C2E1-6A3F-4E52-9B18-C7F0A2D53E96}
AppName={#SmoothAppName}
AppVersion={#SmoothVersion}
AppVerName={#SmoothAppName} {#SmoothVersion}
AppPublisher=Spotify Smooth (независимый проект модификации анимаций)
; Приложение — в %LocalAppData% (данные/журналы/копии — в %AppData%,
; их пути задаёт common.psm1). Каталоги не пересекаются.
DefaultDirName={localappdata}\SpotifySmooth
DisableDirPage=yes
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
OutputDir=bin
OutputBaseFilename=SpotifySmooth_Setup
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
UninstallDisplayName={#SmoothAppName} (модификация анимаций Spotify)
UninstallDisplayIcon={code:GetSpotifyExe}
ChangesEnvironment=no
; Журналирование Setup/Uninstall всегда включено: штатный журнал Inno
; попадает в %TEMP% (файлы "Setup Log*.txt" / "Uninstall Log*.txt");
; параметр /LOG при запуске задаёт фиксированный путь вместо TEMP.
; Нужно для диагностики установки/удаления (см. docs/03, раздел
; «Проблемы» и CI smoke-тесты).
SetupLogging=yes
UninstallLogging=yes

[Languages]
Name: "ru"; MessagesFile: "compiler:Languages\Russian.isl"

[Files]
Source: "..\theme\*"; DestDir: "{app}\theme"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\Extensions\*"; DestDir: "{app}\Extensions"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "scripts\*"; DestDir: "{app}\scripts"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\compat.json"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\version.json"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\NOTICE.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\README.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\CHANGELOG.md"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
; Ярлыки создаются только при найденном Spotify (InitializeSetup
; прерывает установку, если клиент отсутствует).
Name: "{userdesktop}\Spotify Smooth"; Filename: "{code:GetSpotifyExe}"; Comment: "Запустить Spotify с системой плавных анимаций Spotify Smooth"
Name: "{userstartmenu}\Spotify Smooth\Spotify (Smooth)"; Filename: "{code:GetSpotifyExe}"; Comment: "Запустить Spotify с системой плавных анимаций Spotify Smooth"
Name: "{userstartmenu}\Spotify Smooth\Повторно применить модификацию"; Filename: "powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\scripts\repair.ps1"""; Comment: "Проверить совместимость и повторно применить Spotify Smooth"
Name: "{userstartmenu}\Spotify Smooth\Восстановить оригинальный Spotify"; Filename: "powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\scripts\uninstall.ps1"""; Comment: "Полностью удалить Spotify Smooth и восстановить оригинальный Spotify"

; Применение системы анимаций выполняется в [Code] (CurStepChanged,
; ssPostInstall) — см. ниже. Здесь остаётся только запуск Spotify.
[Run]
Filename: "{code:GetSpotifyExe}"; Description: "Запустить Spotify"; Flags: nowait postinstall skipifsilent runasoriginaluser

; Восстановление оригинального Spotify выполняется из [Code]
; (CurUninstallStepChanged) ДО удаления файлов: [UninstallRun] в Inno
; срабатывает после удаления, когда uninstall.ps1 уже отсутствует.
[UninstallDelete]
Type: filesandordirs; Name: "{app}"

[Code]
var
  SpotifyExe: string;

{ Путь к оригинальному Spotify.exe — определяется до начала установки. }
function GetSpotifyExe(Param: string): string;
begin
  Result := SpotifyExe;
end;

function DetectSpotify(): Boolean;
var
  loc: string;
begin
  Result := False;
  SpotifyExe := '';

  { Стандартное место установки Spotify на Windows — профиль пользователя. }
  loc := ExpandConstant('{userappdata}\Spotify\Spotify.exe');
  if FileExists(loc) then begin
    SpotifyExe := loc;
    Result := True;
    Exit;
  end;

  { Реестр: HKCU\Software\Spotify -> InstallLocation. }
  if RegQueryStringValue(HKEY_CURRENT_USER, 'Software\Spotify', 'InstallLocation', loc) then begin
    if (loc <> '') and (loc[Length(loc)] <> '\') then
      loc := loc + '\';
    loc := loc + 'Spotify.exe';
    if FileExists(loc) then begin
      SpotifyExe := loc;
      Result := True;
    end;
  end;
end;

function InitializeSetup(): Boolean;
var
  psExe: string;
  ErrorCode: Integer;
begin
  Result := False;

  psExe := ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe');
  if not FileExists(psExe) then begin
    MsgBox('Windows PowerShell не найден. Spotify Smooth требует Windows 10/11 с PowerShell 5.1.', mbError, MB_OK);
    Exit;
  end;

  if not DetectSpotify() then begin
    if WizardSilent() then begin
      { Беззвучный режим: установка безопасно прекращается ДО копирования
        файлов. Возврат False из InitializeSetup даёт стандартный код Inno
        1 (Setup failed to initialize): по исходникам Inno Setup 6.7.1
        (Setup.Start.pas/Setup.MainFunc.pas) в этом пути кастомные коды
        возврата не вызываются. Маркер ниже — для диагностики по /LOG. }
      Log('SS_NO_SPOTIFY: официальный клиент Spotify не найден; установка прервана.');
      Exit;
    end;
    if MsgBox('Официальный клиент Spotify не найден на этом компьютере.' + #13#10 + #13#10 +
              'Spotify Smooth не содержит Spotify: он улучшает анимации уже установленного официального клиента.' + #13#10 +
              'Открыть официальный сайт загрузки Spotify сейчас?' + #13#10 +
              '(После установки Spotify запустите его один раз и затем снова запустите этот установщик.)',
              mbConfirmation, MB_YESNO) = IDYES then
      ShellExec('open', 'https://www.spotify.com/download/windows/', '', '', SW_SHOWNORMAL, ewNoWait, ErrorCode);
    Exit;
  end;

  Result := True;
end;

{ Применение анимаций — ПОСЛЕ копирования файлов. Скрипт выполняется
  скрыто; его код возврата не влияет на успешность установки: при
  отсутствии Spicetify/prefs он корректно завершается и всё
  фиксирует в журнале %APPDATA%\SpotifySmooth\logs. }
procedure CurStepChanged(CurStep: TSetupStep);
var
  ps, app, statePath: string;
  rc: Integer;
begin
  if CurStep = ssPostInstall then begin
    app := ExpandConstant('{app}');
    ps := ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe');
    Exec(ps,
      '-NoProfile -ExecutionPolicy Bypass -File "' + app + '\scripts\install.ps1" -SmoothSource "' + app + '"',
      '', SW_HIDE, ewWaitUntilTerminated, rc);
    Log('SS_INSTALL_PS_EXIT=' + IntToStr(rc));
    statePath := ExpandConstant('{userappdata}') + '\SpotifySmooth\state.json';
    if FileExists(statePath) then
      Log('SS_APPLY_OK')
    else begin
      Log('SS_APPLY_NOT_CONFIRMED: install.ps1 завершился без успешного применения (см. журнал).');
      if not WizardSilent() then
        MsgBox('Файлы Spotify Smooth скопированы, но автоматическое применение анимаций не завершилось' + #13#10 +
               '(например, Spicetify ещё не установлен или Spotify ни разу не запускался).' + #13#10 +
               'Подробности — в журнале %APPDATA%\SpotifySmooth\logs.' + #13#10 +
               'Позже выполните «Повторно применить модификацию» из меню «Пуск».', mbInformation, MB_OK);
    end;
  end;
end;

{ Восстановление оригинального Spotify — ДО удаления файлов (spicetify
  restore + удаление файлов модификации из каталога Spicetify). }
procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  ps, script: string;
  rc: Integer;
begin
  if CurUninstallStep = usUninstall then begin
    script := ExpandConstant('{app}\scripts\uninstall.ps1');
    if FileExists(script) then begin
      ps := ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe');
      Exec(ps, '-NoProfile -ExecutionPolicy Bypass -File "' + script + '" -Silent',
        '', SW_HIDE, ewWaitUntilTerminated, rc);
      Log('SS_UNINSTALL_PS_EXIT=' + IntToStr(rc));
    end;
  end;
end;
