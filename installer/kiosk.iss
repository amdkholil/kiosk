#define AppName "AREA31 Kiosk"
#define AppPublisher "AREA31"
#define AppExeName "rebuild_flutter.exe"

#ifndef AppVersion
  #define AppVersion "1.0.0"
#endif
#ifndef AppVersionWin
  #define AppVersionWin "1.0.0.0"
#endif
#ifndef AppBuild
  #define AppBuild "1"
#endif
#ifndef SourceDir
  #define SourceDir "..\build\windows\x64\runner\Release"
#endif
#ifndef OutputDir
  #define OutputDir "..\dist"
#endif

[Setup]
AppId={{1AF4B017-1FE9-4078-9EAC-9433503AB869}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher={#AppPublisher}
AppPublisherURL=https://area31.id/
DefaultDirName={autopf}\AREA31 Kiosk
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
PrivilegesRequired=admin
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir={#OutputDir}
OutputBaseFilename=AREA31-Kiosk-Setup-{#AppVersion}
SetupIconFile=..\windows\runner\resources\app_icon.ico
UninstallDisplayName={#AppName}
UninstallDisplayIcon={app}\{#AppExeName}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
VersionInfoVersion={#AppVersionWin}
VersionInfoCompany={#AppPublisher}
VersionInfoDescription={#AppName} Installer
VersionInfoProductName={#AppName}
VersionInfoProductVersion={#AppVersion}
VersionInfoProductTextVersion={#AppVersion} build {#AppBuild}
SetupLogging=yes
CloseApplications=yes
RestartApplications=no

[Languages]
Name: "indonesian"; MessagesFile: "Indonesian.isl"

[Tasks]
Name: "startup"; Description: "Jalankan kiosk otomatis saat login"; GroupDescription: "Opsi tambahan:"; Flags: checkedonce

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Excludes: "config\kiosk_config.json"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "config-tool.ps1"; DestDir: "{tmp}"; Flags: dontcopy

[Icons]
Name: "{group}\AREA31 Kiosk"; Filename: "{app}\{#AppExeName}"; WorkingDir: "{app}"; Comment: "Aplikasi kiosk AREA31"
Name: "{commonstartup}\AREA31 Kiosk"; Filename: "{app}\{#AppExeName}"; WorkingDir: "{app}"; Tasks: startup

[Run]
Filename: "{app}\{#AppExeName}"; Description: "Jalankan AREA31 Kiosk"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
Type: filesandordirs; Name: "{app}\config"
Type: dirifempty; Name: "{app}"

[Code]
var
  ConfigPage: TInputQueryWizardPage;
  OptionsPage: TInputOptionWizardPage;
  ConfigReadFailed: Boolean;
  ConfigOverwriteConfirmed: Boolean;
  PrefillLoaded: Boolean;

function RunConfigTool(const Mode, ConfigPath, IniPath: String; var ResultCode: Integer): Boolean;
var
  PowerShell: String;
  Params: String;
begin
  PowerShell := ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe');
  Params := '-NoProfile -ExecutionPolicy Bypass -File "' +
    ExpandConstant('{tmp}\config-tool.ps1') + '" ' + Mode +
    ' -Path "' + ConfigPath + '" -IniPath "' + IniPath + '"';
  Result := Exec(PowerShell, Params, '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
  Result := Result and (ResultCode = 0);
  Log('config-tool ' + Mode + ' exit=' + IntToStr(ResultCode));
end;

procedure LoadPreviousConfig(const BaseDir: String);
var
  ConfigPath: String;
  IniPath: String;
  ResultCode: Integer;
begin
  if PrefillLoaded then
    exit;
  PrefillLoaded := True;

  Log('LoadPreviousConfig base=' + BaseDir);
  ConfigPath := AddBackslash(BaseDir) + 'config\kiosk_config.json';
  IniPath := ExpandConstant('{tmp}\kiosk_config_values.ini');
  Log('Config lama: ' + ConfigPath);
  if not FileExists(ConfigPath) then
    exit;

  if RunConfigTool('read', ConfigPath, IniPath, ResultCode) and FileExists(IniPath) then
  begin
    ConfigPage.Values[0] := GetIniString('config', 'crm_base_url', '', IniPath);
    ConfigPage.Values[1] := GetIniString('config', 'username', '', IniPath);
    ConfigPage.Values[2] := GetIniString('config', 'password', '', IniPath);
    ConfigPage.Values[3] := GetIniString('config', 'scanner_port', '', IniPath);
    ConfigPage.Values[4] := GetIniString('config', 'camera_index', '0', IniPath);
    OptionsPage.Values[0] := GetIniString('config', 'fullscreen', '1', IniPath) <> '0';
    OptionsPage.Values[1] := GetIniString('config', 'manual_entry_enabled', '1', IniPath) <> '0';
    OptionsPage.Values[2] := GetIniString('config', 'manual_entry_visible', '0', IniPath) <> '0';
    Log('Config prefill berhasil');
  end
  else
  begin
    ConfigReadFailed := True;
    Log('Config prefill gagal');
    SuppressibleMsgBox(
      'Config lama tidak dapat dibaca. Nilai default akan dipakai; ' +
      'config lama hanya ditimpa setelah Anda mengonfirmasi di halaman berikutnya.',
      mbError, MB_OK, IDOK);
  end;
end;

procedure InitializeWizard;
begin
  ConfigPage := CreateInputQueryPage(
    wpSelectDir,
    'Konfigurasi Kiosk',
    'Isi konfigurasi perangkat',
    'Nilai ini akan disimpan ke config\kiosk_config.json di folder instalasi.');
  ConfigPage.Add('CRM Base URL:', False);
  ConfigPage.Add('Username:', False);
  ConfigPage.Add('Password:', True);
  ConfigPage.Add('Scanner Port (mis. COM7):', False);
  ConfigPage.Add('Camera Index:', False);

  OptionsPage := CreateInputOptionPage(
    ConfigPage.ID,
    'Opsi Kiosk',
    'Pengaturan tambahan',
    'Pilih opsi yang sesuai untuk perangkat ini.',
    False,
    False);
  OptionsPage.Add('Fullscreen');
  OptionsPage.Add('Izinkan input kode manual');
  OptionsPage.Add('Tampilkan input kode manual (debug)');

  ConfigPage.Values[0] := '';
  ConfigPage.Values[1] := '';
  ConfigPage.Values[2] := '';
  ConfigPage.Values[3] := '';
  ConfigPage.Values[4] := '0';
  OptionsPage.Values[0] := True;
  OptionsPage.Values[1] := True;
  OptionsPage.Values[2] := False;

  ExtractTemporaryFile('config-tool.ps1');
end;

function NextButtonClick(CurPageID: Integer): Boolean;
var
  Url: String;
  UserName: String;
  Password: String;
  CameraIndex: Integer;
begin
  Result := True;
  // Halaman wizard tidak ditampilkan pada mode senyap; config dimuat dan
  // divalidasi di CurStepChanged(ssInstall) saat direktori aplikasi sudah siap.
  if WizardSilent() then
    exit;
  if CurPageID = wpSelectDir then
  begin
    LoadPreviousConfig(WizardDirValue);
    exit;
  end;

  if not PrefillLoaded then
    LoadPreviousConfig(WizardDirValue);

  if CurPageID <> ConfigPage.ID then
    exit;

  Url := Trim(ConfigPage.Values[0]);
  UserName := Trim(ConfigPage.Values[1]);
  Password := ConfigPage.Values[2];

  if (Url = '') or
     ((Copy(Lowercase(Url), 1, 7) <> 'http://') and
      (Copy(Lowercase(Url), 1, 8) <> 'https://')) then
  begin
    SuppressibleMsgBox(
      'CRM Base URL wajib diisi dan harus diawali http:// atau https://.',
      mbError, MB_OK, IDOK);
    Result := False;
    exit;
  end;

  if ((UserName = '') and (Password <> '')) or
     ((UserName <> '') and (Password = '')) then
  begin
    SuppressibleMsgBox(
      'Username dan password harus diisi bersama atau dikosongkan bersama.',
      mbError, MB_OK, IDOK);
    Result := False;
    exit;
  end;

  CameraIndex := StrToIntDef(Trim(ConfigPage.Values[4]), -1);
  if CameraIndex < 0 then
  begin
    SuppressibleMsgBox(
      'Camera Index harus berupa angka 0 atau lebih.', mbError, MB_OK, IDOK);
    Result := False;
    exit;
  end;

  if ConfigReadFailed and (not ConfigOverwriteConfirmed) then
  begin
    if SuppressibleMsgBox(
      'Config lama tidak dapat dibaca. Lanjutkan dan timpa config lama dengan nilai baru?',
      mbConfirmation, MB_YESNO, IDNO) <> IDYES then
    begin
      Result := False;
      exit;
    end;
    ConfigOverwriteConfirmed := True;
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  ConfigPath: String;
  IniPath: String;
  ResultCode: Integer;
  FullscreenValue: String;
  ManualEntryValue: String;
  ManualEntryVisibleValue: String;
begin
  if CurStep <> ssInstall then
    exit;

  LoadPreviousConfig(ExpandConstant('{app}'));

  ConfigPath := ExpandConstant('{app}\config\kiosk_config.json');
  IniPath := ExpandConstant('{tmp}\kiosk_config_values.ini');
  Log('Menulis config: ' + ConfigPath);

  FullscreenValue := '0';
  if OptionsPage.Values[0] then
    FullscreenValue := '1';
  ManualEntryValue := '0';
  if OptionsPage.Values[1] then
    ManualEntryValue := '1';
  ManualEntryVisibleValue := '0';
  if OptionsPage.Values[2] then
    ManualEntryVisibleValue := '1';

  ForceDirectories(ExpandConstant('{app}\config'));
  SetIniString('config', 'crm_base_url', Trim(ConfigPage.Values[0]), IniPath);
  SetIniString('config', 'username', Trim(ConfigPage.Values[1]), IniPath);
  SetIniString('config', 'password', ConfigPage.Values[2], IniPath);
  SetIniString('config', 'scanner_port', Trim(ConfigPage.Values[3]), IniPath);
  SetIniString('config', 'camera_index', Trim(ConfigPage.Values[4]), IniPath);
  SetIniString('config', 'fullscreen', FullscreenValue, IniPath);
  SetIniString('config', 'manual_entry_enabled', ManualEntryValue, IniPath);
  SetIniString('config', 'manual_entry_visible', ManualEntryVisibleValue, IniPath);

  if not RunConfigTool('write', ConfigPath, IniPath, ResultCode) then
  begin
    SuppressibleMsgBox(
      'Gagal menulis config kiosk. Instalasi dibatalkan.', mbError, MB_OK, IDOK);
    Abort;
  end;
end;
