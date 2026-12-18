# Build from a clean stage. Never include a portable user's data.
param([switch]$Installer)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$root = Split-Path $PSScriptRoot -Parent
$stage = Join-Path $root ("target\zoryn-stage-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $stage | Out-Null
foreach ($file in @('atlas.exe','atlas-search-service.exe','atlas-cloud-extension.exe','atlas-icon-extension.exe')) {
    $name = switch ($file) {
        'atlas.exe' {'zoryn.exe'}
        'atlas-search-service.exe' {'zoryn-search-service.exe'}
        default {$file}
    }
    Copy-Item -LiteralPath "$root\target\release\$file" -Destination "$stage\$name"
}
foreach ($file in @('LICENSE','NOTICE','ZORYN.md','docs\Zoryn-Guide.html','legal\THIRD-PARTY-NOTICES.txt',
    'packaging\windows\msix\RCLONE-THIRD-PARTY-NOTICES.txt','crates\atlas-core\vendor\unrar-bin\UnRAR.exe','packaging\icons\zoryn.ico')) {
    Copy-Item -LiteralPath "$root\$file" -Destination $stage
}
foreach ($id in @('cloud','icon-manager')) {
    $ext = "$stage\data\local\extensions\$id"
    New-Item -ItemType Directory -Path $ext -Force | Out-Null
    Copy-Item -LiteralPath "$root\extensions\$id\extension.toml","$root\extensions\$id\icon.svg" -Destination $ext
}
Copy-Item -LiteralPath "$root\extensions\cloud\THIRD-PARTY-NOTICES.txt" -Destination "$stage\CLOUD-THIRD-PARTY-NOTICES.txt"
$asset = 'rclone-v1.74.4-windows-amd64'
New-Item -ItemType Directory -Path "$root\target\extensions" -Force | Out-Null
$zip = "$root\target\extensions\$asset.zip"
if (!(Test-Path -LiteralPath $zip)) {
    if ($env:CARGO_NET_OFFLINE -eq 'true') { throw "Missing offline dependency $zip" }
    curl.exe -fsSL "https://downloads.rclone.org/v1.74.4/$asset.zip" -o $zip
    if ($LASTEXITCODE) {throw 'rclone download failed'}
}
if ((Get-FileHash -LiteralPath $zip).Hash -ne 'ef097ef9de37a57feb7d9f9c7afb34148ad3c65be8025f1d8f7f521554a701ea') {throw 'rclone SHA256 mismatch'}
$archive = [IO.Compression.ZipFile]::OpenRead($zip)
try {
    [IO.Compression.ZipFileExtensions]::ExtractToFile($archive.GetEntry("$asset/rclone.exe"),"$stage\rclone.exe")
} finally { $archive.Dispose() }
if (!(Test-Path "$root\target\windows-runtime\vcruntime140.dll")) {
    & "$PSScriptRoot\stage-windows-runtime.ps1"
}
Get-ChildItem "$root\target\windows-runtime" -File | Copy-Item -Destination $stage
if ($Installer) {
    & "$PSScriptRoot\package-zoryn-installer.ps1" -Stage $stage
    return
}
'Zoryn portable. Keep this file to store settings alongside the program.' | Set-Content -Encoding ASCII "$stage\portable"
$dist = Join-Path $root 'dist'
New-Item -ItemType Directory -Force -Path $dist | Out-Null
$name = 'Zoryn-0.3.1-zoryn.7-x64'
if ((Test-Path "$dist\$name") -or (Test-Path "$dist\$name.zip")) {
    $name += '-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff')
}
[IO.Compression.ZipFile]::CreateFromDirectory($stage, "$dist\$name.zip", [IO.Compression.CompressionLevel]::Optimal, $false)
[IO.Compression.ZipFile]::ExtractToDirectory("$dist\$name.zip", "$dist\$name")
Get-FileHash -LiteralPath "$dist\$name.zip"
Write-Host "Ready: $dist\$name\zoryn.exe"
