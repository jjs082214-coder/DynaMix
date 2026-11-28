; Inno Setup foundation. Build with ISCC.exe after Godot export and dmd.zip exist.
#define AppName "DynaMix"
#define AppPublisher "DynaMix"
#define AppExeName "DynaMix Bootstrapper.exe"

[Setup]
AppId={{DYNAMIX-GAME-PLATFORM}}
AppName={#AppName}
AppPublisher={#AppPublisher}
DefaultDirName={autopf}\DynaMix
DefaultGroupName=DynaMix
OutputBaseFilename=DynaMix-Setup
Compression=lzma
SolidCompression=yes

[Files]
Source: "..\launcher\Bootstrapper.exe"; DestDir: "{app}"; Flags: ignoreversion

[Registry]
Root: HKA; Subkey: "Software\Classes\dynamix"; ValueType: "string"; ValueData: "URL:DynaMix Protocol"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\dynamix"; ValueType: "string"; ValueName: "URL Protocol"; ValueData: ""
Root: HKA; Subkey: "Software\Classes\dynamix\shell\open\command"; ValueType: "string"; ValueData: """{app}\DynaMix Bootstrapper.exe"" ""%1"""
