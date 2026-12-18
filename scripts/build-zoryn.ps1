param([int]$Jobs = 8, [switch]$Offline, [switch]$SkipBuild, [switch]$Installer)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
Push-Location $root
try {
    $rustBin = "$root\target\rustup\toolchains\1.97.1-x86_64-pc-windows-msvc\bin"
    if (Test-Path "$rustBin\cargo.exe") {
        $env:Path = "$rustBin;$env:Path"
        $env:CARGO_HOME = "$root\target\cargo-home"
    }
    $env:ATLAS_RELEASE_VERSION = '0.3.1-zoryn.7'
    # Retain the optimized NTFS and image code. Limit peak link RAM on 16 GB PCs.
    $env:CARGO_PROFILE_RELEASE_DEBUG = '0'
    $env:CARGO_PROFILE_RELEASE_LTO = 'false'
    $env:CARGO_PROFILE_RELEASE_CODEGEN_UNITS = '8'
    $env:AWS_LC_SYS_PREBUILT_NASM = '1'
    if (!$env:LIBCLANG_PATH -and (Test-Path 'C:\Program Files\LLVM\bin\libclang.dll')) {
        $env:LIBCLANG_PATH = 'C:\Program Files\LLVM\bin'
    }
    if (!$env:LIBCLANG_PATH -and (Test-Path "$root\target\clang\runtimes\win-x64\native\libclang.dll")) {
        $env:LIBCLANG_PATH = "$root\target\clang\runtimes\win-x64\native"
    }
    if ($Offline) { $env:CARGO_NET_OFFLINE = 'true' }
    if (!$SkipBuild) {
        $sdk = Get-ChildItem 'C:\Program Files (x86)\Windows Kits\10\bin\*\x64\rc.exe' |
            Sort-Object FullName -Descending | Select-Object -First 1
        if (!$sdk) {throw 'Install Windows SDK with Visual Studio Build Tools.'}
        $env:Path = "$($sdk.DirectoryName);$env:Path"
        cargo build --release --locked -j $Jobs -p atlas -p atlas-search-service -p atlas-cloud-extension -p atlas-icon-extension
        if ($LASTEXITCODE) { throw "Compilation failed ($LASTEXITCODE)" }
    }
    & "$PSScriptRoot\package-zoryn.ps1" -Installer:$Installer
} finally {
    Pop-Location
}
