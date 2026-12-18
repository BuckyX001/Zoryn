param(
    [string]$Version = "0.1.0",
    [switch]$PerfLog,
    [switch]$SkipBuild,
    # Distributed builds are Free (paid features unlock by license); "full" is for local use only.
    [ValidateSet("free", "full")]
    [string]$Edition = "free"
)

$ErrorActionPreference = "Stop"
$repo = Split-Path $PSScriptRoot -Parent
& python (Join-Path $repo "scripts\generate-third-party.py") --verify-release --scope desktop
if ($LASTEXITCODE -ne 0) { throw "Third-party license verification failed." }

$sourceUrl = if ($env:ATLAS_SOURCE_URL) { $env:ATLAS_SOURCE_URL } else {
    "https://github.com/neondeex/atlas-filemanager/releases/download/v$Version/atlas-$Version-source.zip"
}

if (-not $SkipBuild) {
    foreach ($proc in Get-Process -Name atlas, atlas-search-service -ErrorAction SilentlyContinue) {
        Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
    }
    $features = @()
    if ($Edition -eq "free") { $features += "free" }
    if ($PerfLog) { $features += "perf-log" }
    $featureArgs = if ($features.Count) { @("--features", ($features -join ",")) } else { @() }
    cargo build --release --locked -p atlas -p atlas-search-service -p atlas-cloud-extension -p atlas-icon-extension @featureArgs
    if ($LASTEXITCODE -ne 0) { throw "Windows build failed ($LASTEXITCODE)." }
}

if (-not (Test-Path -LiteralPath (Join-Path $repo "target\extensions\cloud\rclone.exe"))) {
    & (Join-Path $PSScriptRoot "build-cloud-extension.ps1") -SkipBuild
}
if (-not (Test-Path -LiteralPath (Join-Path $repo "target\windows-runtime\vcruntime140.dll"))) {
    & (Join-Path $PSScriptRoot "stage-windows-runtime.ps1")
}

$portableRoot = Join-Path $repo "target\portable"
$stageDir = Join-Path $portableRoot "stage"
$zipPath = Join-Path $portableRoot "Atlas-$Version-windows-x64-portable.zip"

if (Test-Path -LiteralPath $stageDir) { Remove-Item -LiteralPath $stageDir -Recurse -Force }
if (Test-Path -LiteralPath $zipPath) { Remove-Item -LiteralPath $zipPath -Force }
New-Item -ItemType Directory -Force -Path $stageDir | Out-Null

$fileCopies = @(
    @("target\release\atlas.exe", "atlas.exe"),
    @("target\release\atlas-search-service.exe", "atlas-search-service.exe"),
    @("target\release\atlas-cloud-extension.exe", "atlas-cloud-extension.exe"),
    @("target\release\atlas-icon-extension.exe", "atlas-icon-extension.exe"),
    @("legal\THIRD-PARTY-NOTICES.txt", "THIRD-PARTY-NOTICES.txt"),
    @("LICENSE", "LICENSE.txt"),
    @("packaging\windows\msix\RCLONE-THIRD-PARTY-NOTICES.txt", "RCLONE-THIRD-PARTY-NOTICES.txt"),
    @("crates\atlas-core\vendor\unrar-bin\UnRAR.exe", "UnRAR.exe"),
    @("target\extensions\cloud\rclone.exe", "rclone.exe"),
    @("target\extensions\cloud\THIRD-PARTY-NOTICES.txt", "CLOUD-THIRD-PARTY-NOTICES.txt"),
    @("packaging\icons\atlas.ico", "atlas.ico")
)

foreach ($pair in $fileCopies) {
    $src = Join-Path $repo $pair[0]
    if (-not (Test-Path -LiteralPath $src)) { throw "Missing portable payload file: $src" }
    Copy-Item -LiteralPath $src -Destination (Join-Path $stageDir $pair[1])
}

foreach ($runtimeItem in Get-ChildItem -LiteralPath (Join-Path $repo "target\windows-runtime")) {
    Copy-Item -LiteralPath $runtimeItem.FullName -Destination (Join-Path $stageDir $runtimeItem.Name)
}

@"
Atlas $Version corresponding source and build instructions:
$sourceUrl
The matching atlas-$Version-source.zip accompanies this distribution.
Atlas: AGPL-3.0-or-later. Third-party components retain their own licenses.
See RCLONE-THIRD-PARTY-NOTICES.txt for the bundled rclone dependency notices.
"@ | Set-Content -LiteralPath (Join-Path $stageDir "SOURCE-CODE.txt") -Encoding UTF8

# Marker file: tells atlas.exe and atlas-search-service.exe to store all settings,
# profiles, databases, caches, crash dumps, and search indexes in .\data\.
Set-Content -LiteralPath (Join-Path $stageDir "portable") -Value "Atlas portable mode marker. Delete this file to switch to standard AppData storage." -Encoding UTF8

@"
Atlas $Version — Windows x64 Portable

1. Unzip this archive anywhere you have write permissions (for example, a folder on your drive or USB stick).
2. Run atlas.exe.
3. Because the 'portable' marker file sits next to atlas.exe, all settings, profiles, tags,
   extensions, caches, crash dumps, and search index files stay inside the .\data\ folder
   right next to atlas.exe instead of writing to %APPDATA% or %LOCALAPPDATA%.

To migrate Atlas to another PC, simply copy or move this entire folder.
"@ | Set-Content -LiteralPath (Join-Path $stageDir "PORTABLE-README.txt") -Encoding UTF8

Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::CreateFromDirectory(
    $stageDir,
    $zipPath,
    [System.IO.Compression.CompressionLevel]::Optimal,
    $false
)

Remove-Item -LiteralPath $stageDir -Recurse -Force
if (-not (Test-Path -LiteralPath $zipPath)) { throw "Portable ZIP was not produced: $zipPath" }
Get-FileHash -LiteralPath $zipPath -Algorithm SHA256
