param([Parameter(Mandatory)][string]$Stage)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
$Stage=(Resolve-Path -LiteralPath $Stage).Path
if ((Split-Path $Stage -Parent) -ne "$root\target" -or (Split-Path $Stage -Leaf) -notlike 'zoryn-stage-*' -or
    (Test-Path "$Stage\portable") -or (Test-Path "$Stage\data\config")) {throw 'Expected a fresh Zoryn stage'}
$iscc = @(
    "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe",
    "$([Environment]::GetFolderPath('ProgramFilesX86'))\Inno Setup 6\ISCC.exe",
    (Get-Command 'ISCC.exe' -ErrorAction SilentlyContinue).Source
) | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -First 1
if (!$iscc) { throw 'Install Inno Setup 6.7 or later.' }
$version=(Get-Item "$Stage\zoryn.exe").VersionInfo.ProductVersion
if($version -ne $env:ATLAS_RELEASE_VERSION) {throw 'Rebuild the executable before packaging.'}
New-Item -ItemType Directory -Force "$root\dist" | Out-Null
@"
Zoryn $version for Windows x64
Based on Atlas 0.3.1, copyright the Atlas contributors, AGPL-3.0-or-later.
Modified on 2026-12-18. See LICENSE, NOTICE and THIRD-PARTY-NOTICES.txt.
The matching Zoryn-Setup-source.zip accompanies this installer.
Build with scripts\build-zoryn.ps1 -Installer. Read ZORYN.md in the source.

Open Zoryn from Start. Press F1 for guided lessons or Ctrl+, for settings.
Bookmarks, preferences and extension data are kept in %APPDATA%\Zoryn.
Re-run a newer Zoryn installer to upgrade. Close Zoryn and finish transfers first.
Windows Settings > Apps > Installed apps > Zoryn > Uninstall removes the program.
Your personal profile is kept. Portable copies are separate.
"@ | Set-Content -Encoding UTF8 -LiteralPath "$Stage\Zoryn-Readme.txt"
& $iscc /Q "/DPayload=$Stage" "$root\packaging\windows\zoryn.iss"
if($LASTEXITCODE){throw "ISCC failed ($LASTEXITCODE)"}
Get-FileHash -Algorithm SHA256 -LiteralPath "$root\dist\Zoryn-Setup.exe"
