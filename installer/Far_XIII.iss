#define APPNAME "Far XIII"
#ifndef APPVER
#define APPVER "0.1.0"
#endif

[Setup]
AppId={{30E26E7C-0441-4456-8989-2E4E367F0C45}
AppName={#APPNAME}
AppVerName={#APPNAME} {#APPVER}
AppVersion={#APPVER}
OutputDir=out
OutputBaseFilename=Far_XIII-setup
Compression=lzma2/max
SolidCompression=yes
DisableProgramGroupPage=yes
DefaultDirName={localappdata}\Far XIII
DisableDirPage=yes
UsePreviousAppDir=no
PrivilegesRequired=lowest
WizardStyle=modern
MinVersion=10.0
SetupLogging=yes
Uninstallable=yes
UninstallDisplayName={#APPNAME}

[Messages]
WelcomeLabel2=This will configure an existing Far Manager installation.%n%nThe installer can add a Windows Terminal profile, import the XIII color scheme, and copy bundled plugins. Far Manager itself is not installed.

[Components]
Name: "wt"; Description: "Add a Windows Terminal profile for Far Manager"; Types: full custom
Name: "wtsettings"; Description: "Configure Windows Terminal defaults, keybindings, and the Far profile as default"; Types: full custom
Name: "colors"; Description: "Import the XIII color scheme and required Far interface options"; Types: full custom
Name: "plugins"; Description: "Copy bundled plugins into the selected Far Manager Plugins folder"; Types: full custom

[Files]
Source: "..\assets\far\[XIII]_colors.farconfig"; DestDir: "{app}\far"; Components: colors; Flags: ignoreversion
Source: "..\assets\far\[XIII]_options.farconfig"; DestDir: "{app}\far"; Components: colors; Flags: ignoreversion
Source: "..\assets\far\plugins\*"; DestDir: "{code:FarPluginsDir}"; Components: plugins; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\assets\wt\Install-WTFragment.ps1"; DestDir: "{app}\wt"; Components: wt wtsettings; Flags: ignoreversion
Source: "..\assets\wt\Update-WTSettings.ps1"; DestDir: "{app}\wt"; Components: wtsettings; Flags: ignoreversion

[UninstallDelete]
Type: filesandordirs; Name: "{localappdata}\Microsoft\Windows Terminal\Fragments\FarXIII"

[Code]
var
  FarDir: string;
  FarPage: TWizardPage;
  FarEdit: TNewEdit;

function NormalizeDir(S: string): string;
begin
  S := Trim(S);
  StringChangeEx(S, '/', '\', True);
  if (Length(S) >= 2) and (S[1] = '"') and (S[Length(S)] = '"') then
    S := Copy(S, 2, Length(S) - 2);
  if CompareText(ExtractFileName(S), 'Far.exe') = 0 then
    S := ExtractFileDir(S);
  Result := RemoveBackslashUnlessRoot(S);
end;

function TrimExePath(S: string): string;
var P: Integer;
begin
  S := Trim(S);
  StringChangeEx(S, '/', '\', True);
  if (Length(S) >= 2) and (S[1] = '"') and (S[Length(S)] = '"') then
    S := Copy(S, 2, Length(S) - 2);
  P := Pos('far.exe', Lowercase(S));
  if P > 0 then
    S := Copy(S, 1, P + 6);
  Result := S;
end;

function ExistingFarDir(S: string): string;
begin
  Result := '';
  if S = '' then exit;
  if CompareText(ExtractFileName(TrimExePath(S)), 'Far.exe') = 0 then
    S := ExtractFileDir(TrimExePath(S))
  else
    S := NormalizeDir(S);
  if FileExists(S + '\Far.exe') then
    Result := RemoveBackslashUnlessRoot(S);
end;

function DetectFromAppPathsRoot(RootKey: Integer): string;
var S: string;
begin
  Result := '';
  if RegQueryStringValue(RootKey,
      'SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\Far.exe', '', S) then
    Result := ExistingFarDir(S);
  if Result <> '' then exit;
  if RegQueryStringValue(RootKey,
      'SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\Far.exe', 'Path', S) then
    Result := ExistingFarDir(S);
end;

function DetectFromUninstallRoot(RootKey: Integer; const BaseKey: string): string;
var
  Names: TArrayOfString;
  I: Integer;
  SubKey, DisplayName, S: string;
begin
  Result := '';
  if not RegGetSubkeyNames(RootKey, BaseKey, Names) then exit;
  for I := 0 to GetArrayLength(Names) - 1 do begin
    SubKey := BaseKey + '\' + Names[I];
    DisplayName := '';
    if RegQueryStringValue(RootKey, SubKey, 'DisplayName', DisplayName) and
        (Pos('far manager', Lowercase(DisplayName)) > 0) then begin
      if RegQueryStringValue(RootKey, SubKey, 'InstallLocation', S) then begin
        Result := ExistingFarDir(S);
        if Result <> '' then exit;
      end;
      if RegQueryStringValue(RootKey, SubKey, 'DisplayIcon', S) then begin
        Result := ExistingFarDir(S);
        if Result <> '' then exit;
      end;
    end;
  end;
end;

function DetectFromUninstall(): string;
begin
  Result := DetectFromUninstallRoot(HKLM64, 'SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall');
  if Result = '' then Result := DetectFromUninstallRoot(HKCU64, 'SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall');
  if Result = '' then Result := DetectFromUninstallRoot(HKLM32, 'SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall');
  if Result = '' then Result := DetectFromUninstallRoot(HKCU32, 'SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall');
end;

function DetectFromStandardPaths(): string;
begin
  Result := '';
  if IsWin64 then
    Result := ExistingFarDir(ExpandConstant('{commonpf64}\Far Manager'));
  if Result = '' then
    Result := ExistingFarDir(ExpandConstant('{commonpf32}\Far Manager'));
  if Result = '' then
    Result := ExistingFarDir(ExpandConstant('{localappdata}\Programs\Far Manager'));
end;

function DetectFar(): string;
begin
  Result := DetectFromAppPathsRoot(HKLM64);
  if Result = '' then Result := DetectFromAppPathsRoot(HKCU64);
  if Result = '' then Result := DetectFromAppPathsRoot(HKLM32);
  if Result = '' then Result := DetectFromAppPathsRoot(HKCU32);
  if Result = '' then Result := DetectFromUninstall();
  if Result = '' then Result := DetectFromStandardPaths();
end;

function FarExe(Param: string): string;
begin
  Result := FarDir + '\Far.exe';
end;

function FarPluginsDir(Param: string): string;
begin
  Result := FarDir + '\Plugins';
end;

function GetCmdParamValue(const Name: string): string;
var
  I: Integer;
  Prefix, S: string;
begin
  Result := '';
  Prefix := '/' + Uppercase(Name) + '=';
  for I := 1 to ParamCount do begin
    S := ParamStr(I);
    if Pos(Prefix, Uppercase(S)) = 1 then begin
      Result := Copy(S, Length(Prefix) + 1, Length(S));
      exit;
    end;
  end;
end;

function HasCmdParam(const Name: string): Boolean;
var I: Integer;
begin
  Result := False;
  for I := 1 to ParamCount do
    if CompareText(ParamStr(I), '/' + Name) = 0 then begin
      Result := True;
      exit;
    end;
end;

function ValidateFarDir(const Dir: string; var Err: string): Boolean;
var
  Exe, Ver: string;
  Major, Minor, Revision, Build: Word;
begin
  Result := False;
  Exe := Dir + '\Far.exe';
  if not FileExists(Exe) then begin
    Err := 'Far.exe was not found at:' + #13#10 + Exe;
    exit;
  end;
  if GetVersionComponents(Exe, Major, Minor, Revision, Build) then begin
    Ver := Format('%d.%d.%d.%d', [Major, Minor, Revision, Build]);
    Log('Detected Far version ' + Ver + ' at ' + Exe);
    if Major < 3 then begin
      Err := 'Far Manager 3 or newer is required. Detected version: ' + Ver;
      exit;
    end;
  end else begin
    Log('Unable to read Far version information; continuing anyway: ' + Exe);
  end;
  Result := True;
end;

function IsFarRunning(): Boolean;
var Rc: Integer;
begin
  Rc := 1;
  Exec(ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe'),
    '-NoProfile -ExecutionPolicy Bypass -Command "if (Get-Process Far -ErrorAction SilentlyContinue) { exit 0 } else { exit 1 }"',
    '', SW_HIDE, ewWaitUntilTerminated, Rc);
  Result := Rc = 0;
end;

function CanWriteToPluginsDir(const Dir: string): Boolean;
var
  TestDir, TestFile: string;
  I: Integer;
begin
  Result := False;
  TestDir := Dir + '\Plugins';
  if not DirExists(TestDir) then
    TestDir := Dir;

  TestFile := '';
  for I := 0 to 99 do begin
    TestFile := TestDir + '\farxiii-write-test-' + IntToStr(I) + '.tmp';
    if not FileExists(TestFile) then
      break;
    TestFile := '';
  end;
  if TestFile = '' then exit;

  if SaveStringToFile(TestFile, 'test', False) then begin
    DeleteFile(TestFile);
    Result := True;
  end;
end;

procedure OnBrowse(Sender: TObject);
var D: string;
begin
  D := FarEdit.Text;
  if BrowseForFolder('Select the folder containing Far.exe', D, False) then
    FarEdit.Text := D;
end;

procedure InitializeWizard;
var
  Descr: string;
  Lbl, Lbl2, Hint: TNewStaticText;
  Btn: TNewButton;
begin
  FarDir := NormalizeDir(GetCmdParamValue('FARDIR'));
  if FarDir = '' then
    FarDir := DetectFar();
  FarPage := CreateCustomPage(wpSelectComponents, 'Far Manager location',
    'Installed and portable copies are supported');

  Descr := 'Select the folder containing Far.exe.' + #13#10 +
           'The installer uses this executable to import the color scheme into the profile used by that copy of Far.';
  if FarDir = '' then
    Descr := 'Far Manager was not found automatically.' + #13#10 + #13#10 + Descr
  else
    Descr := 'Detected Far Manager:' + #13#10 + FarDir + #13#10 + #13#10 + Descr;

  Lbl := TNewStaticText.Create(FarPage);
  Lbl.Parent := FarPage.Surface;
  Lbl.Caption := Descr;
  Lbl.Left := 0;
  Lbl.Top := 0;
  Lbl.Width := FarPage.SurfaceWidth;
  Lbl.WordWrap := True;
  Lbl.AutoSize := True;

  Lbl2 := TNewStaticText.Create(FarPage);
  Lbl2.Parent := FarPage.Surface;
  Lbl2.Caption := 'Far Manager folder:';
  Lbl2.Left := 0;
  Lbl2.Top := Lbl.Top + Lbl.Height + ScaleY(16);

  FarEdit := TNewEdit.Create(FarPage);
  FarEdit.Parent := FarPage.Surface;
  FarEdit.Left := 0;
  FarEdit.Top := Lbl2.Top + Lbl2.Height + ScaleY(4);
  FarEdit.Width := FarPage.SurfaceWidth - ScaleX(80);
  if FarDir <> '' then
    FarEdit.Text := FarDir;

  Btn := TNewButton.Create(FarPage);
  Btn.Parent := FarPage.Surface;
  Btn.Caption := 'Browse...';
  Btn.Left := FarEdit.Left + FarEdit.Width + ScaleX(8);
  Btn.Top := FarEdit.Top - ScaleY(2);
  Btn.Width := FarPage.SurfaceWidth - Btn.Left;
  Btn.OnClick := @OnBrowse;

  Hint := TNewStaticText.Create(FarPage);
  Hint.Parent := FarPage.Surface;
  Hint.Caption := 'Close all running Far Manager windows before continuing.';
  Hint.Left := 0;
  Hint.Top := FarEdit.Top + FarEdit.Height + ScaleY(14);
  Hint.Width := FarPage.SurfaceWidth;
  Hint.WordWrap := True;
  Hint.AutoSize := True;
end;

function NextButtonClick(CurPageID: Integer): Boolean;
var
  Candidate, Err: string;
begin
  Result := True;
  if CurPageID <> FarPage.ID then exit;

  Candidate := NormalizeDir(FarEdit.Text);
  if not ValidateFarDir(Candidate, Err) then begin
    MsgBox(Err, mbError, MB_OK);
    Result := False;
    exit;
  end;

  if (WizardIsComponentSelected('colors') or WizardIsComponentSelected('plugins')) and
      IsFarRunning() and not HasCmdParam('ALLOWRUNNINGFAR') then begin
    MsgBox('Far Manager is currently running. Close it before continuing; otherwise it can overwrite the imported settings or keep plugin files locked.',
      mbError, MB_OK);
    Result := False;
    exit;
  end;

  if WizardIsComponentSelected('plugins') then begin
    if not CanWriteToPluginsDir(Candidate) then begin
      MsgBox('The selected Far Manager folder is not writable:' + #13#10 + Candidate + '\Plugins' + #13#10#13#10 +
        'Deselect the plugins component, choose a writable copy, or run the installer with sufficient permissions.',
        mbError, MB_OK);
      Result := False;
      exit;
    end;
  end;

  FarDir := Candidate;
  Log('Far Manager folder selected: ' + FarDir);
end;

function UpdateReadyMemo(Space, NewLine, MemoUserInfoInfo, MemoDirInfo,
  MemoTypeInfo, MemoComponentsInfo, MemoGroupInfo, MemoTasksInfo: String): String;
var
  WTInfo: string;
begin
  WTInfo := '';
  if WizardIsComponentSelected('wt') or WizardIsComponentSelected('wtsettings') then
    WTInfo := 'Windows Terminal profile:' + NewLine + Space +
      ExpandConstant('{localappdata}\Microsoft\Windows Terminal\Fragments\FarXIII');
  if WizardIsComponentSelected('wtsettings') then begin
    if WTInfo <> '' then
      WTInfo := WTInfo + NewLine + NewLine;
    WTInfo := WTInfo + 'Windows Terminal settings:' + NewLine + Space +
      'Far profile set as default; startup and keybinding preferences configured';
  end;
  if WizardIsComponentSelected('plugins') then begin
    if WTInfo <> '' then
      WTInfo := WTInfo + NewLine + NewLine;
    WTInfo := WTInfo + 'Far plugins:' + NewLine + Space + FarDir + '\Plugins';
  end;
  if WTInfo <> '' then
    WTInfo := WTInfo + NewLine + NewLine;

  Result := 'Far Manager:' + NewLine + Space + FarDir + NewLine + NewLine +
            WTInfo + MemoComponentsInfo;
end;

function RunPowerShellScript(const Script, Arguments: string): Boolean;
var
  Rc: Integer;
  Params: string;
begin
  Params := '-NoProfile -ExecutionPolicy Bypass -File "' + Script + '" ' + Arguments;
  Log('powershell ' + Params);
  Rc := 1;
  Result := Exec(ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe'),
    Params, '', SW_HIDE, ewWaitUntilTerminated, Rc) and (Rc = 0);
  if not Result then
    Log('PowerShell script failed, exit code ' + IntToStr(Rc) + ': ' + Script);
end;

function RunFarImport(const ConfigFile: string): Boolean;
var
  Rc: Integer;
  Params, Exe: string;
begin
  Exe := FarExe('');
  Params := '-import "' + ConfigFile + '"';
  Log(Exe + ' ' + Params);
  Rc := 1;
  Result := Exec(Exe, Params, FarDir, SW_HIDE, ewWaitUntilTerminated, Rc) and (Rc = 0);
  if not Result then
    Log('Far import failed, exit code ' + IntToStr(Rc));
end;

function ExportFarBackup(const BackupFile: string): Boolean;
var
  Rc: Integer;
  Params, Exe: string;
begin
  Exe := FarExe('');
  Params := '-export "' + BackupFile + '"';
  Log(Exe + ' ' + Params);
  Rc := 1;
  Result := Exec(Exe, Params, FarDir, SW_HIDE, ewWaitUntilTerminated, Rc) and (Rc = 0);
  if not Result then
    Log('Far export backup failed, exit code ' + IntToStr(Rc));
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  Script, Arguments, ConfigFile, BackupDir, BackupFile: string;
  DoImport: Boolean;
begin
  if CurStep <> ssPostInstall then exit;

  if WizardIsComponentSelected('wt') or WizardIsComponentSelected('wtsettings') then begin
    Script := ExpandConstant('{app}\wt\Install-WTFragment.ps1');
    Arguments := '-FarExe "' + FarExe('') + '"';
    if not RunPowerShellScript(Script, Arguments) then
      MsgBox('Unable to create the Windows Terminal profile fragment. Details are in the setup log.',
        mbError, MB_OK);
  end;

  if WizardIsComponentSelected('wtsettings') then begin
    Script := ExpandConstant('{app}\wt\Update-WTSettings.ps1');
    if not RunPowerShellScript(Script, '') then
      MsgBox('Unable to update the Windows Terminal settings. Details are in the setup log.',
        mbError, MB_OK);
  end;

  if WizardIsComponentSelected('colors') then begin
    ConfigFile := ExpandConstant('{app}\far\[XIII]_colors.farconfig');
    BackupDir := ExpandConstant('{app}\backups');
    ForceDirectories(BackupDir);
    BackupFile := BackupDir + '\farconfig-backup-' +
      GetDateTimeString('yyyymmdd-hhnnss', '-', '-') + '.farconfig';

    DoImport := True;
    if not ExportFarBackup(BackupFile) then
      DoImport := MsgBox('Unable to export a backup of the current Far configuration.' + #13#10 +
        'Import the XIII color scheme anyway?', mbConfirmation, MB_YESNO) = IDYES;

    if DoImport then begin
      if not RunFarImport(ExpandConstant('{app}\far\[XIII]_options.farconfig')) then
        MsgBox('Unable to apply the required Far interface options. Details are in the setup log.',
          mbError, MB_OK);
      if not RunFarImport(ConfigFile) then
        MsgBox('Unable to import the XIII color scheme. Details are in the setup log.',
          mbError, MB_OK);
    end else
      Log('Color scheme import skipped because backup export failed');
  end;
end;
