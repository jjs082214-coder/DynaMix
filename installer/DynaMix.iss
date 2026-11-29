; DynaMix Windows installer.
#define AppName "DynaMix"
#define AppPublisher "DynaMix"
#define AppExeName "DynaMix Bootstrapper.exe"
; Pass /O + OutputDir and /DOutputDir= on the command line if needed.

[Setup]
AppId={{DYNAMIX-GAME-PLATFORM}}
AppName={#AppName}
AppPublisher={#AppPublisher}
AppVersion=0.1.0
AppVerName={#AppName} 0.1.0
DefaultDirName={autopf}\DynaMix
DefaultGroupName=DynaMix
OutputDir=..\dist
OutputBaseFilename=DynaMix-Setup-0.1.0
Compression=lzma
SolidCompression=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible

[Files]
Source: "..\launcher\publish\DynaMix Bootstrapper.exe"; DestDir: "{app}"; DestName: "{#AppExeName}"; Flags: ignoreversion
Source: "..\dist\dmd.zip"; DestDir: "{app}\bootstrap"; Flags: ignoreversion
Source: "..\dist\version.json"; DestDir: "{app}\bootstrap"; Flags: ignoreversion

[Icons]
Name: "{group}\DynaMix"; Filename: "{app}\{#AppExeName}"
Name: "{userprograms}\DynaMix"; Filename: "{app}\{#AppExeName}"

[Registry]
Root: HKA; Subkey: "Software\Classes\dynamix"; ValueType: "string"; ValueData: "URL:DynaMix Protocol"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\dynamix"; ValueType: "string"; ValueName: "URL Protocol"; ValueData: ""
Root: HKA; Subkey: "Software\Classes\dynamix\shell\open\command"; ValueType: "string"; ValueData: """{app}\DynaMix Bootstrapper.exe"" ""%1"""
