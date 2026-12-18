# Compare local portable releases on the same directory, excluding first-run setup.
param(
    [Parameter(Mandatory)][string[]]$Archives,
    [string]$Folder = "$PSScriptRoot\..\target\cargo-home\registry",
    [ValidateRange(1,5)][int]$Rounds = 1,
    [switch]$ScrollGrid
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$folderPath = (Resolve-Path -LiteralPath $Folder).Path
if (!(Test-Path -LiteralPath $folderPath -PathType Container)) {throw 'Expected an existing folder'}
Add-Type -AssemblyName System.IO.Compression.FileSystem
if ($ScrollGrid -and !('ZorynGridBenchmark' -as [type])) {
    Add-Type @'
using System;
using System.Runtime.InteropServices;
public class ZorynGridBenchmark {
    [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h,uint msg,IntPtr key,IntPtr data);
    [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref System.Drawing.Point pt);
}
'@ -ReferencedAssemblies System.Drawing
}
function Invoke-ZorynGridScroll([Diagnostics.Process]$Process) {
    Start-Sleep -Milliseconds 2500
    $Process.Refresh()
    $window = $Process.MainWindowHandle
    $pos = New-Object Drawing.Point 580,430
    if (!$window -or ![ZorynGridBenchmark]::ClientToScreen($window,[ref]$pos)) {
        throw 'No grid window'
    }
    # Wheel messages use screen coordinates. Only target this portable instance.
    $point = ($pos.Y -shl 16) -bor ($pos.X -band 65535)
    [ZorynGridBenchmark]::PostMessage($window,512,0,((430 -shl 16)+580)) | Out-Null
    1..22 | ForEach-Object {
        if (![ZorynGridBenchmark]::PostMessage($window,522,(-480 -shl 16),$point)) {
            throw 'Could not send grid scroll'
        }
        Start-Sleep -Milliseconds 220
    }
    Start-Sleep -Milliseconds 1500
}
function Read-ZorynPrivateSet([int]$ProcessId) {
    $counter = Get-CimInstance Win32_PerfFormattedData_PerfProc_Process -Filter "IDProcess=$ProcessId"
    if (!$counter -or !$counter.WorkingSetPrivate) {throw 'Private working set unavailable'}
    [math]::Round($counter.WorkingSetPrivate/1MB,1)
}
function Measure-ZorynFolder([string]$Archive, [int]$Round) {
    if (Get-Process -Name zoryn,luma -ErrorAction SilentlyContinue) {throw 'An existing window could receive the benchmark path'}
    $work = Join-Path $root ('target\bench-'+[guid]::NewGuid().ToString('N'))
    [IO.Compression.ZipFile]::ExtractToDirectory((Resolve-Path -LiteralPath $Archive).Path,$work)
    if (!(Test-Path -LiteralPath "$work\portable") -or (Test-Path -LiteralPath "$work\data\config")) {
        throw 'Expected a clean portable build'
    }
    $exe = if (Test-Path -LiteralPath "$work\zoryn.exe") {"$work\zoryn.exe"} else {"$work\luma.exe"}
    $version = (Get-Item -LiteralPath $exe).VersionInfo.ProductVersion
    New-Item -ItemType Directory -Path "$work\data\config" | Out-Null
    $settings = if ($ScrollGrid) {
        '{"getting_started_seen":true,"view_mode":"Grid","thumbnail_size":150.0}'
    } else {
        '{"getting_started_seen":true}'
    }
    [IO.File]::WriteAllText("$work\data\config\settings.json",$settings)
    $clock = [Diagnostics.Stopwatch]::StartNew()
    $proc = Start-Process -FilePath $exe -WorkingDirectory $work -ArgumentList ('"'+$folderPath+'"') -PassThru
    try {
        if ($ScrollGrid) { Invoke-ZorynGridScroll $proc } else { Start-Sleep -Seconds 8 }
        $proc.Refresh()
        if ($proc.HasExited -or !$proc.MainWindowHandle) {throw 'No benchmark window'}
        $startCPU = $proc.TotalProcessorTime.TotalMilliseconds
        $startPercent = $startCPU*100/$clock.Elapsed.TotalMilliseconds/[Environment]::ProcessorCount
        $startMemory = Read-ZorynPrivateSet $proc.Id
        $proc.Refresh()
        $before = $proc.TotalProcessorTime.TotalMilliseconds
        $clock.Restart()
        Start-Sleep -Seconds 6
        $proc.Refresh()
        $idle = ($proc.TotalProcessorTime.TotalMilliseconds-$before)*100/$clock.Elapsed.TotalMilliseconds/[Environment]::ProcessorCount
        [pscustomobject]@{
            Build = $version
            Round = $Round
            InitialCpuMs = [math]::Round($startCPU,1)
            InitialCpuPercent = [math]::Round($startPercent,3)
            InitialPrivateMiB = $startMemory
            LaterCpuPercent = [math]::Round($idle,3)
            LaterPrivateMiB = Read-ZorynPrivateSet $proc.Id
        }
    } finally {
        if (!$proc.HasExited) {
            $proc.CloseMainWindow() | Out-Null
            if (!$proc.WaitForExit(10000)) {throw 'Benchmark window failed to exit'}
        }
    }
}
$sequence = $Archives.Clone()
for ($round = 1; $round -le $Rounds; $round++) {
    foreach ($archive in $sequence) {Measure-ZorynFolder $archive $round}
    [array]::Reverse($sequence)
}
