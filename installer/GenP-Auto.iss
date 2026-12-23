; GenP-Auto installer script (Inno Setup 7)
; Build with: powershell -File analysis\build_installer.ps1

#define AppName "GenP-Auto"
#define AppVersion "4.2.2.18"
#define AppFileVersion "4.2.2.18"
#define AppPublisher "Pyno (painsko)"
#define AppURL "https://github.com/painsko/GenP-Auto"
#define AppExeName "GenP-Auto.exe"
#define EngineExeName "GenP-Auto-engine.exe"
#define InstallerName "GenP-Auto-Setup-v" + AppVersion

[Setup]
AppId={{7B1E9C42-5D2A-4F3B-9C1D-2F6A8B0E4D71}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher={#AppPublisher}
AppPublisherURL={#AppURL}
AppSupportURL={#AppURL}/issues
AppUpdatesURL={#AppURL}/releases
; Per-user installation: no elevation is needed to run the installer and its
; temporary folder is created in the normal user context (Inno Setup's
; elevated protected-temp mode failed with "access denied" on the operator's
; machine). The app itself still requests administrator rights when started.
DefaultDirName={localappdata}\Programs\{#AppName}
DefaultGroupName={#AppName}
DisableWelcomePage=no
DisableProgramGroupPage=no
PrivilegesRequired=lowest
Uninstallable=yes
CreateUninstallRegKey=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
OutputDir=..
OutputBaseFilename={#InstallerName}
SetupIconFile=..\ui\src-tauri\icons\icon.ico
UninstallDisplayName={#AppName} {#AppVersion}
UninstallDisplayIcon={app}\{#AppExeName}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
LicenseFile=AGB.en.txt
ShowLanguageDialog=yes
CloseApplications=yes
RestartApplications=no
SetupLogging=yes
VersionInfoVersion={#AppFileVersion}
VersionInfoProductVersion={#AppFileVersion}
VersionInfoTextVersion={#AppVersion}
VersionInfoProductTextVersion={#AppVersion}
VersionInfoProductName={#AppName}
VersionInfoDescription=GenP-Auto Setup
VersionInfoCompany={#AppPublisher}
VersionInfoCopyright=GenP-Auto community project

[Languages]
Name: "de"; MessagesFile: "compiler:Languages\German.isl"; LicenseFile: "AGB.de.txt"
Name: "en"; MessagesFile: "compiler:Default.isl"; LicenseFile: "AGB.en.txt"

[CustomMessages]
de.Readme=README
en.Readme=README
de.Terms=AGB
en.Terms=Terms and Conditions
de.Credits=Credits und Danksagungen
en.Credits=Credits
de.UninstallPurgePrompt=GenP-Auto hat zusätzlich Downloads, Protokolle, Zustandsdateien und Cache-Daten gespeichert. Diese zusätzlichen Dateien ebenfalls entfernen? Wählen Sie Nein, um sie zu behalten.
en.UninstallPurgePrompt=GenP-Auto also stored downloads, logs, state files and cached data. Remove these additional files too? Choose No to keep them.

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "..\GenP-Auto\{#AppExeName}"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\GenP-Auto\{#EngineExeName}"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\GenP-Auto\config.ini"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\GenP-Auto\README.md"; DestDir: "{app}\docs"; Flags: ignoreversion
Source: "..\GenP-Auto\Topaz\catalog.ini"; DestDir: "{app}\Topaz"; Flags: ignoreversion
Source: "..\GenP-Auto\Topaz\models.ini"; DestDir: "{app}\Topaz"; Flags: ignoreversion
Source: "..\GenP-Auto\Topaz\README.md"; DestDir: "{app}\Topaz"; Flags: ignoreversion
Source: "..\GenP-Auto\Topaz\patches\*"; DestDir: "{app}\Topaz\patches"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\GenP-Auto\Topaz\examples\*"; DestDir: "{app}\Topaz\examples"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\GenP-Auto\Plugins\catalog.ini"; DestDir: "{app}\Plugins"; Flags: ignoreversion
Source: "..\GenP-Auto\Plugins\README.md"; DestDir: "{app}\Plugins"; Flags: ignoreversion
Source: "AGB.de.txt"; DestDir: "{app}\docs"; DestName: "AGB.txt"; Flags: ignoreversion; Languages: de
Source: "AGB.en.txt"; DestDir: "{app}\docs"; DestName: "AGB.txt"; Flags: ignoreversion; Languages: en
Source: "CREDITS.de.txt"; DestDir: "{app}\docs"; DestName: "CREDITS.txt"; Flags: ignoreversion; Languages: de
Source: "CREDITS.en.txt"; DestDir: "{app}\docs"; DestName: "CREDITS.txt"; Flags: ignoreversion; Languages: en

[Icons]
Name: "{group}\{#AppName}"; Filename: "{app}\{#AppExeName}"; WorkingDir: "{app}"; IconFilename: "{app}\{#AppExeName}"
Name: "{group}\{cm:Readme}"; Filename: "notepad.exe"; Parameters: """{app}\docs\README.md"""; WorkingDir: "{app}"
Name: "{group}\{cm:Terms}"; Filename: "notepad.exe"; Parameters: """{app}\docs\AGB.txt"""; WorkingDir: "{app}"
Name: "{group}\{cm:Credits}"; Filename: "notepad.exe"; Parameters: """{app}\docs\CREDITS.txt"""; WorkingDir: "{app}"
Name: "{group}\{cm:UninstallProgram,{#AppName}}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExeName}"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExeName}"; Description: "{cm:LaunchProgram,{#AppName}}"; WorkingDir: "{app}"; Verb: "runas"; Flags: nowait postinstall skipifsilent shellexec runascurrentuser

[Code]
#include "MergeSettings.iss"
#include "UninstallCleanup.iss"

var
  CreditsPage: TOutputMsgMemoWizardPage;

procedure InitializeWizard;
var
  CreditsText: String;
begin
  if ExpandConstant('{language}') = 'de' then
  begin
    CreditsText :=
      'GenP-Auto – Credits und Mitwirkende' + #13#10 +
      '==================================' + #13#10 + #13#10 +
      'Entwicklung und Wartung' + #13#10 +
      '- Pyno (painsko): GenP-Auto, neue Tauri-2-UI, automatisierte Adobe-Downloads und -Installationen, Migrationsregeln, automatisches Patchen, Releases und Wartung.' + #13#10 + #13#10 +
      'Grundlagen und Upstream' + #13#10 +
      '- Uncia: ursprüngliches GenP.' + #13#10 +
      '- MP79 / MP7909: eingebetteter Adobe Previous Version Downloader (OVD).' + #13#10 +
      '- TheMythologist und die Upstream-Mitwirkenden: frühere Arbeit, auf der dieser Build basiert.' + #13#10 +
      '- GenP- und CGP-Communities: Anleitungen, Tests und Support.' + #13#10 + #13#10 +
      'Technik' + #13#10 +
      '- Tauri 2, Rust und WebView2: die neue Oberfläche.' + #13#10 +
      '- AutoIt: die Engine und das klassische Fenster.' + #13#10 + #13#10 +
      'Hinweis' + #13#10 +
      'GenP-Auto ist ein inoffizielles Community-Projekt und nicht mit Adobe verbunden.' + #13#10 +
      'Alle genannten Marken und Namen gehören ihren jeweiligen Inhabern.';
    CreditsPage := CreateOutputMsgMemoPage(wpLicense, 'Credits und Danksagungen',
      'GenP-Auto ist ein Community-Projekt. Dies sind die Menschen und Projekte, auf denen es aufbaut.',
      'Credits', CreditsText);
  end
  else
  begin
    CreditsText :=
      'GenP-Auto - Credits and Contributors' + #13#10 +
      '====================================' + #13#10 + #13#10 +
      'Development and maintenance' + #13#10 +
      '- Pyno (painsko): GenP-Auto, the new Tauri 2 UI, automated Adobe downloads and installations, migration rules, automatic patching, releases and maintenance.' + #13#10 + #13#10 +
      'Foundation and upstream work' + #13#10 +
      '- Uncia: the original GenP.' + #13#10 +
      '- MP79 / MP7909: the embedded Adobe Previous Version Downloader (OVD).' + #13#10 +
      '- TheMythologist and the upstream contributors: earlier work this build is based on.' + #13#10 +
      '- The GenP and CGP communities: guides, testing and support.' + #13#10 + #13#10 +
      'Technology' + #13#10 +
      '- Tauri 2, Rust and WebView2: the new interface.' + #13#10 +
      '- AutoIt: the engine and the classic window.' + #13#10 + #13#10 +
      'Note' + #13#10 +
      'GenP-Auto is an unofficial community project and is not affiliated with Adobe.' + #13#10 +
      'All trademarks and names belong to their respective owners.';
    CreditsPage := CreateOutputMsgMemoPage(wpLicense, 'Credits',
      'GenP-Auto is a community project. These are the people and projects it builds on.',
      'Credits', CreditsText);
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  ConfigPath: String;
  BackupPath: String;
begin
  if CurStep = ssInstall then
  begin
    ConfigPath := ExpandConstant('{app}\config.ini');
    if FileExists(ConfigPath) then
      CopyFile(ConfigPath, ExpandConstant('{app}\config.ini.bak'), True);
  end;

  if CurStep = ssPostInstall then
  begin
    ConfigPath := ExpandConstant('{app}\config.ini');
    BackupPath := ExpandConstant('{app}\config.ini.bak');
    // Keep [Options] and the custom path sections from the previous version;
    // new keys/sections from this installer's config.ini keep their defaults.
    MergeUserSettings(BackupPath, ConfigPath);
  end;
end;
