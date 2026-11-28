; Installer Avara Player (Inno Setup). Versi dikirim lewat /DAppVersion=x.y.z
#ifndef AppVersion
  #error AppVersion belum diisi
#endif

[Setup]
; AppId jangan pernah diubah: dipakai untuk menimpa versi lama.
AppId={{8F3C2A61-5D47-4E0B-9C1E-7A2B6D9F4E13}
AppName=Avara Player
AppVersion={#AppVersion}
DefaultDirName={autopf}\Avara Player
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
SetupIconFile=..\assets\icon\app_icon.ico
UninstallDisplayIcon={app}\avara_player.exe
OutputDir=..\dist
OutputBaseFilename=AvaraPlayer-Setup-{#AppVersion}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\Avara Player"; Filename: "{app}\avara_player.exe"
Name: "{autodesktop}\Avara Player"; Filename: "{app}\avara_player.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\avara_player.exe"; Description: "{cm:LaunchProgram,Avara Player}"; Flags: nowait postinstall skipifsilent
; Update dari dalam aplikasi (mode senyap): buka lagi setelah terpasang.
Filename: "{app}\avara_player.exe"; Flags: nowait; Check: WizardSilent
