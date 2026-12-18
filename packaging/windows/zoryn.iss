; Per-user Windows x64 installation. Keep this AppId stable across releases.
#ifndef Payload
  #error Build with scripts/build-zoryn.ps1 -Installer
#endif
#define ZVersion GetStringFileInfo(Payload + "\zoryn.exe", "ProductVersion")
#define ZFileVersion GetVersionNumbersString(Payload + "\zoryn.exe")
[Setup]
AppId={{4234DEE0-7A6D-4AA7-81E2-F35F06000311}
AppName=Zoryn
AppVersion={#ZVersion}
AppPublisher=Zoryn
AppCopyright=Based on Atlas by the Atlas contributors
VersionInfoVersion={#ZFileVersion}
VersionInfoProductVersion={#ZFileVersion}
VersionInfoProductTextVersion={#ZVersion}
VersionInfoDescription=Zoryn Setup
VersionInfoProductName=Zoryn
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
DefaultDirName={localappdata}\Programs\Zoryn
DisableDirPage=no
DisableProgramGroupPage=yes
AllowNoIcons=no
UsePreviousAppDir=yes
UsePreviousTasks=yes
WizardStyle=modern dark
WizardSizePercent=110,110
DisableWelcomePage=yes
DisableReadyPage=yes
DirExistsWarning=no
AppendDefaultDirName=yes
WizardSmallImageFile=..\..\crates\atlas-ui\assets\icons\zoryn.png
SetupIconFile=..\icons\zoryn.ico
UninstallDisplayName=Zoryn
UninstallDisplayIcon={app}\zoryn.exe
OutputDir=..\..\dist
OutputBaseFilename=Zoryn-Setup
Compression=lzma2/normal
SolidCompression=yes
CloseApplications=yes
RestartApplications=no
ChangesAssociations=yes
SetupLogging=no

[Messages]
WizardSelectDir=Zoryn
SelectDirDesc=Windows  /  x64
SelectDirLabel3=Install for this Windows account
SelectDirBrowseLabel=Choose a location for Zoryn or keep the suggested folder.
WizardSelectTasks=Zoryn
SelectTasksDesc=Windows  /  x64
SelectTasksLabel2=Choose your shortcuts and integrations
ButtonNext=&Continue
ButtonBack=&Back
ButtonInstall=&Install Zoryn
WizardInstalling=Zoryn
InstallingLabel=Setting up your workspace...
FinishedHeadingLabel=Zoryn is ready
FinishedLabel=Press Ctrl+, to personalize your workspace or F1 for guided lessons.

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; GroupDescription: "Shortcuts"; Flags: unchecked
Name: "shell"; Description: "Add Open in Zoryn to folder menus"; GroupDescription: "File Explorer"; Flags: unchecked
Name: "wine"; Description: "Open Zoryn with Win+E instead of File Explorer"; GroupDescription: "File Explorer"; Flags: unchecked checkedonce
Name: "indexer"; Description: "Start the background search indexer with Zoryn (uses extra memory)"; GroupDescription: "Search"; Flags: unchecked; Check: FreshProfile

[Files]
Source: "{#Payload}\*.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#Payload}\*.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#Payload}\*.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#Payload}\MICROSOFT-RUNTIME.json"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#Payload}\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#Payload}\NOTICE"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#Payload}\zoryn.ico"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#Payload}\Zoryn-Guide.html"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#Payload}\data\local\extensions\*"; DestDir: "{userappdata}\Zoryn\extensions"; Flags: recursesubdirs onlyifdoesntexist uninsneveruninstall
Source: "indexer.json"; DestDir: "{userappdata}\Zoryn"; DestName: "settings.json"; Flags: onlyifdoesntexist uninsneveruninstall; Tasks: indexer; Check: FreshProfile

[Icons]
Name: "{userprograms}\Zoryn"; Filename: "{app}\zoryn.exe"; WorkingDir: "{app}"; IconFilename: "{app}\zoryn.ico"; AppUserModelID: "Zoryn.Files"
Name: "{userdesktop}\Zoryn"; Filename: "{app}\zoryn.exe"; WorkingDir: "{app}"; IconFilename: "{app}\zoryn.ico"; AppUserModelID: "Zoryn.Files"; Tasks: desktopicon

[Registry]
Root: HKCU; Subkey: "Software\Classes\Directory\shell\Zoryn"; ValueType: string; ValueData: "Open in Zoryn"; Flags: uninsdeletekey; Tasks: shell
Root: HKCU; Subkey: "Software\Classes\Directory\shell\Zoryn"; ValueType: string; ValueName: "Icon"; ValueData: """{app}\zoryn.exe"",0"; Tasks: shell
Root: HKCU; Subkey: "Software\Classes\Directory\shell\Zoryn\command"; ValueType: string; ValueData: """{app}\zoryn.exe"" ""%1"""; Tasks: shell
Root: HKCU; Subkey: "Software\Classes\Directory\Background\shell\Zoryn"; ValueType: string; ValueData: "Open in Zoryn"; Flags: uninsdeletekey; Tasks: shell
Root: HKCU; Subkey: "Software\Classes\Directory\Background\shell\Zoryn"; ValueType: string; ValueName: "Icon"; ValueData: """{app}\zoryn.exe"",0"; Tasks: shell
Root: HKCU; Subkey: "Software\Classes\Directory\Background\shell\Zoryn\command"; ValueType: string; ValueData: """{app}\zoryn.exe"" ""%V"""; Tasks: shell

[Run]
Filename: "{app}\zoryn.exe"; Description: "Launch Zoryn"; WorkingDir: "{app}"; Flags: nowait postinstall skipifsilent
Filename: "{app}\Zoryn-Guide.html"; Description: "Open the Sinhala guide and shortcut list"; Flags: shellexec postinstall unchecked skipifsilent

[UninstallRun]
Filename: "{app}\zoryn.exe"; Parameters: "--atlas-restore-win-e"; Flags: runhidden skipifdoesntexist; RunOnceId: "RestoreZorynShell"; Check: OwnsShell

[Code]
var
  StepLabel: TNewStaticText;
  StepTrack, StepFill: TPanel;

procedure InitializeWizard;
var
  Header, Note, NoteTitle: TNewStaticText;
begin
  WizardForm.Caption := 'Zoryn Setup';
  WizardForm.PageNameLabel.Hide;
  WizardForm.PageDescriptionLabel.Hide;
  WizardForm.WizardSmallBitmapImage.Left := ScaleX(23);
  Header := TNewStaticText.Create(WizardForm);
  Header.Parent := WizardForm.MainPanel;
  Header.Caption := 'Zoryn';
  Header.Font.Name := 'Segoe UI Semibold';
  Header.Font.Size := 18;
  Header.Left := WizardForm.WizardSmallBitmapImage.Left + WizardForm.WizardSmallBitmapImage.Width + ScaleX(9);
  Header.Top := (WizardForm.MainPanel.Height - Header.Height) div 2;
  StepLabel := TNewStaticText.Create(WizardForm);
  StepLabel.Parent := WizardForm.MainPanel;
  StepLabel.Font.Name := 'Segoe UI Semibold';
  StepLabel.Font.Size := 9;
  StepTrack := TPanel.Create(WizardForm);
  StepTrack.Parent := WizardForm.MainPanel;
  StepTrack.BevelOuter := bvNone;
  StepTrack.Color := $00404040;
  StepTrack.SetBounds(0, WizardForm.MainPanel.Height - ScaleY(3), WizardForm.MainPanel.Width, ScaleY(3));
  StepFill := TPanel.Create(WizardForm);
  StepFill.Parent := StepTrack;
  StepFill.BevelOuter := bvNone;
  StepFill.Color := $00FFB866;
  StepFill.SetBounds(0, 0, StepTrack.Width div 3, StepTrack.Height);
  WizardForm.SelectDirBitmapImage.Hide;
  WizardForm.SelectDirLabel.Left := 0;
  WizardForm.SelectDirLabel.Width := WizardForm.SelectDirPage.ClientWidth;
  WizardForm.SelectDirLabel.Font.Name := 'Segoe UI Semibold';
  WizardForm.SelectDirLabel.Font.Size := 13;
  WizardForm.SelectDirLabel.Height := ScaleY(28);
  WizardForm.SelectDirBrowseLabel.Top := WizardForm.SelectDirLabel.Top + ScaleY(33);
  WizardForm.DirEdit.Top := WizardForm.SelectDirBrowseLabel.Top + ScaleY(25);
  WizardForm.DirBrowseButton.Top := WizardForm.DirEdit.Top - ScaleY(1);
  NoteTitle := TNewStaticText.Create(WizardForm);
  NoteTitle.Parent := WizardForm.SelectDirPage;
  NoteTitle.Caption := 'Your workspace';
  NoteTitle.Font.Name := 'Segoe UI Semibold';
  NoteTitle.Font.Size := 11;
  NoteTitle.Top := WizardForm.DirEdit.Top + WizardForm.DirEdit.Height + ScaleY(35);
  Note := TNewStaticText.Create(WizardForm);
  Note.Parent := WizardForm.SelectDirPage;
  Note.AutoSize := False;
  Note.WordWrap := True;
  Note.SetBounds(0, NoteTitle.Top + NoteTitle.Height + ScaleY(7), WizardForm.SelectDirLabel.Width, ScaleY(50));
  Note.Caption := 'Profiles, bookmarks and themes stay in your Windows account when you upgrade. Portable copies keep their own settings.';
  WizardForm.SelectTasksLabel.Font.Name := 'Segoe UI Semibold';
  WizardForm.SelectTasksLabel.Font.Size := 13;
  WizardForm.SelectTasksLabel.Height := ScaleY(28);
  WizardForm.TasksList.Top := WizardForm.SelectTasksLabel.Top + ScaleY(36);
  WizardForm.TasksList.Height := WizardForm.SelectTasksPage.ClientHeight - WizardForm.TasksList.Top;
  WizardForm.TasksList.MinItemHeight := ScaleY(24);
  WizardForm.WizardBitmapImage2.Hide;
  WizardForm.FinishedHeadingLabel.Left := ScaleX(32);
  WizardForm.FinishedLabel.Left := ScaleX(32);
  WizardForm.RunList.Left := ScaleX(32);
  WizardForm.FinishedHeadingLabel.Width := WizardForm.FinishedPage.ClientWidth - ScaleX(64);
  WizardForm.FinishedLabel.Width := WizardForm.FinishedHeadingLabel.Width;
  WizardForm.RunList.Width := WizardForm.FinishedHeadingLabel.Width;
end;

procedure CurPageChanged(PageID: Integer);
begin
  if PageID = wpSelectDir then begin
    StepLabel.Caption := '01    /    LOCATION';
    StepFill.Width := StepTrack.Width div 3;
  end else if PageID = wpSelectTasks then begin
    StepLabel.Caption := '02    /    OPTIONS';
    StepFill.Width := StepTrack.Width * 2 div 3;
    WizardForm.NextButton.Caption := '&Install Zoryn';
  end else begin
    StepLabel.Caption := '03    /    INSTALL';
    StepFill.Width := StepTrack.Width;
  end;
  StepLabel.Left := WizardForm.MainPanel.Width - StepLabel.Width - ScaleX(26);
  StepLabel.Top := (WizardForm.MainPanel.Height - StepLabel.Height) div 2;
end;

function FreshProfile: Boolean;
begin
  Result := not FileExists(ExpandConstant('{userappdata}\Zoryn\settings.json')) and
            not FileExists(ExpandConstant('{userappdata}\Zoryn\settings.json.bak'));
end;

function OwnsShell: Boolean;
var
  Owner, ProgramPath: String;
begin
  ProgramPath := '"' + ExpandConstant('{app}\zoryn.exe') + '"';
  Result := (RegQueryStringValue(HKCU, 'Software\Zoryn\Integration\WinE', 'ZorynCommand', Owner)
            and (CompareText(Owner, ProgramPath) = 0)) or
            (RegQueryStringValue(HKCU, 'Software\Zoryn\Integration\FolderOpen', 'ZorynCommand', Owner)
            and (CompareText(Owner, ProgramPath + ' "%1"') = 0));
end;

function DirIsEmpty(const Folder: String): Boolean;
var
  Entry: TFindRec;
begin
  Result := True;
  if FindFirst(Folder + '*', Entry) then
  try
    repeat
      if (Entry.Name <> '.') and (Entry.Name <> '..') then begin
        Result := False;
        Break;
      end;
    until not FindNext(Entry);
  finally
    FindClose(Entry);
  end;
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Folder: String;
begin
  Folder := AddBackslash(ExpandConstant('{app}'));
  Result := '';
  if FileExists(Folder + 'portable') or FileExists(Folder + 'portable.txt') or
     FileExists(Folder + 'atlas-portable') then
    Result := 'This is a portable app folder. Select a separate folder for Zoryn Setup.'
  else if DirExists(Folder) and not DirIsEmpty(Folder) and
          not (FileExists(Folder + 'zoryn.exe') and FileExists(Folder + 'unins000.dat')) then
    Result := 'Choose an empty folder or your existing Zoryn installation.';
end;

procedure CurStepChanged(Step: TSetupStep);
var
  ExitCode: Integer;
begin
  if (Step = ssPostInstall) and WizardIsTaskSelected('wine') then
    if not Exec(ExpandConstant('{app}\zoryn.exe'), '--zoryn-enable-win-e', '',
                SW_HIDE, ewWaitUntilTerminated, ExitCode) or (ExitCode <> 0) then
      SuppressibleMsgBox('Win+E could not be enabled. Try again in Zoryn Settings.',
        mbInformation, MB_OK, IDOK);
end;
