# Smoke test a freshly extracted copy in target, keeping user profiles separate.
param([Parameter(Mandatory)][string]$Zip, [switch]$InspectUI, [switch]$InspectHome)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
$work=Join-Path $root ('target\smoke-'+[guid]::NewGuid().ToString('N'))
Add-Type -AssemblyName System.IO.Compression.FileSystem
[IO.Compression.ZipFile]::ExtractToDirectory((Resolve-Path -LiteralPath $Zip).Path,$work)
foreach ($f in @('zoryn.exe','zoryn-search-service.exe','portable','zoryn.ico','Zoryn-Guide.html','NOTICE','LICENSE',
    'atlas-cloud-extension.exe','atlas-icon-extension.exe','UnRAR.exe','rclone.exe',
    'data\local\extensions\cloud\extension.toml','data\local\extensions\icon-manager\extension.toml')) {
    if (!(Test-Path -LiteralPath "$work\$f" -PathType Leaf)) {throw "Missing $f"}
}
if(Test-Path "$work\data\config"){throw 'Package contains a user profile'}
$exe="$work\zoryn.exe"
$info=(Get-Item $exe).VersionInfo
if($info.ProductName -ne 'Zoryn'){throw 'Unexpected Windows resource'}
$version=Start-Process -FilePath $exe -ArgumentList '--version' -PassThru -WindowStyle Hidden -Wait -RedirectStandardOutput "$work\version.txt"
$reported=(Get-Content "$work\version.txt" -Raw).Trim()
if($version.ExitCode -ne 0 -or $reported -ne "Zoryn $($info.ProductVersion)"){throw "Version mismatch $reported"}
Write-Output "$reported | $work"
if(!$InspectUI -and !$InspectHome){return}
if(Get-Process zoryn -ErrorAction SilentlyContinue){throw 'Close existing Zoryn windows before an isolated UI test'}
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System;
using System.Runtime.InteropServices;
public class ZorynWindow {
    [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint flags);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out System.Drawing.Rectangle r);
    [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
    [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h,uint msg,IntPtr key,IntPtr data);
}
'@ -ReferencedAssemblies System.Drawing
[ZorynWindow]::SetProcessDPIAware() | Out-Null
function Save-ZorynWindow([string]$Name) {
    $bounds=New-Object Drawing.Rectangle
    if(![ZorynWindow]::GetWindowRect($handle,[ref]$bounds)){throw 'Window disappeared'}
    $bitmap=New-Object Drawing.Bitmap ($bounds.Width-$bounds.X),($bounds.Height-$bounds.Y)
    $graphics=[Drawing.Graphics]::FromImage($bitmap)
    $dc=$graphics.GetHdc()
    $ok=[ZorynWindow]::PrintWindow($handle,$dc,2)
    $graphics.ReleaseHdc($dc)
    $graphics.Dispose()
    if(!$ok){throw 'Could not capture test window'}
    $bitmap.Save("$work\$Name.png")
    $preview=New-Object Drawing.Bitmap $bitmap,1080,([int](1080*$bitmap.Height/$bitmap.Width))
    $preview.Save("$root\target\$Name.png")
    $preview.Dispose()
    $bitmap.Dispose()
}
function Send-ZorynKey([int]$key) {
    if($proc.HasExited){throw 'Zoryn exited unexpectedly'}
    [ZorynWindow]::PostMessage($handle,256,$key,1) | Out-Null
    [ZorynWindow]::PostMessage($handle,257,$key,1) | Out-Null
    Start-Sleep -Milliseconds 1400
}
function Measure-ZorynIdle([string]$stage) {
    $proc.Refresh()
    $cpu=$proc.TotalProcessorTime.TotalMilliseconds
    $timer=[Diagnostics.Stopwatch]::StartNew()
    Start-Sleep -Seconds 6
    $proc.Refresh()
    $delta=$proc.TotalProcessorTime.TotalMilliseconds-$cpu
    $percent=100*$delta/$timer.Elapsed.TotalMilliseconds/[Environment]::ProcessorCount
    $private=Get-CimInstance Win32_PerfFormattedData_PerfProc_Process -Filter "IDProcess=$($proc.Id)" -ErrorAction SilentlyContinue
    [pscustomobject]@{
        Stage=$stage
        PrivateWorkingSetMiB=$(if ($private) {[math]::Round($private.WorkingSetPrivate/1MB,1)})
        WorkingSetMiB=[math]::Round($proc.WorkingSet64/1MB,1)
        PrivateCommitMiB=[math]::Round($proc.PrivateMemorySize64/1MB,1)
        CpuPercent=[math]::Round($percent,3)
        CpuMilliseconds=$delta
    } | Format-List
}
$demo=Join-Path $work 'Samples'
New-Item -ItemType Directory -Force -Path "$demo\Design","$demo\Projects","$demo\Notes" | Out-Null
'Welcome to Zoryn' | Set-Content -Encoding UTF8 "$demo\Hello.txt"
Copy-Item "$root\crates\atlas-ui\assets\icons\zoryn.png" -Destination "$demo\Zoryn.png"
foreach ($name in @('Budget.xlsx','Campaign.pptx','Chapters.docx','Demo.mp4','Festival.mp3',
                     'Guide.pdf','Layout.otf','Library.zip','Module.rs','Other.bin','Preferences.ini',
                     'Research.py','Site.webloc')) {
    New-Item -ItemType File -Path (Join-Path $demo $name) | Out-Null
}
$launch=@{FilePath=$exe; WorkingDirectory=$work; PassThru=$true}
if(!$InspectHome){$launch.ArgumentList='"'+$demo+'"'}
$clock=[Diagnostics.Stopwatch]::StartNew()
$proc=Start-Process @launch
try {
    do {
        Start-Sleep -Milliseconds 60
        $proc.Refresh()
        if($proc.HasExited -or $clock.Elapsed.TotalSeconds -gt 35){throw 'Window startup failed'}
    } until ($proc.MainWindowHandle -ne 0 -and $proc.MainWindowTitle -eq 'Zoryn')
    $handle=$proc.MainWindowHandle
    Write-Output "Time until window title detected (ms): $($clock.ElapsedMilliseconds)"
    Start-Sleep -Seconds 3
    if($InspectHome){
        Save-ZorynWindow 'zoryn-home'
        Send-ZorynKey 116 # F5
        Save-ZorynWindow 'zoryn-home-refresh'
        Measure-ZorynIdle 'Home'
    } else {
        Measure-ZorynIdle 'Browser'
        Save-ZorynWindow 'zoryn-browser'
        Send-ZorynKey 112
        Save-ZorynWindow 'zoryn-guide'
        Send-ZorynKey 27
        Start-Sleep -Seconds 4
        $proc.Refresh()
        $cpu=$proc.TotalProcessorTime.TotalMilliseconds
        Start-Sleep -Seconds 5
        $proc.Refresh()
        [pscustomobject]@{
            Title=$proc.MainWindowTitle
            WorkingSetMiB=[math]::Round($proc.WorkingSet64/1MB,1)
            PrivateMiB=[math]::Round($proc.PrivateMemorySize64/1MB,1)
            CpuMillisecondsInFiveSeconds=($proc.TotalProcessorTime.TotalMilliseconds-$cpu)
        }
    }
} finally {
    if(!$proc.HasExited) {
        $proc.CloseMainWindow() | Out-Null
        if(!$proc.WaitForExit(10000)){throw 'Test window did not exit on close'}
    }
}
$settings=Get-Content "$work\data\config\settings.json" -Raw | ConvertFrom-Json
if(!$settings.getting_started_seen -or $settings.thumbnail_cache_mb -ne 16 -or $settings.show_folder_sizes -or !$settings.eco_mode -or $settings.auto_start_search_service){throw 'Unexpected portable settings'}
Write-Output 'Verified portable settings and window shutdown.'
# Switch only the temporary profile, then check the same folder in the light theme.
$profilePath="$work\data\config\profiles.json"
$profiles=[IO.File]::ReadAllText($profilePath) | ConvertFrom-Json
$profiles.profiles[0].theme='Zoryn Light'
[IO.File]::WriteAllText($profilePath,($profiles | ConvertTo-Json -Depth 90))
$clock.Restart()
$proc=Start-Process @launch
try {
    do {
        Start-Sleep -Milliseconds 100
        $proc.Refresh()
        if($proc.HasExited -or $clock.Elapsed.TotalSeconds -gt 35){throw 'Light theme startup failed'}
    } until ($proc.MainWindowHandle -ne 0 -and $proc.MainWindowTitle -eq 'Zoryn')
    $handle=$proc.MainWindowHandle
    Start-Sleep -Seconds 3
    if($InspectHome){
        Save-ZorynWindow 'zoryn-home-light'
    } else {
        Measure-ZorynIdle 'Restart'
        Save-ZorynWindow 'zoryn-light'
    }
} finally {
    if(!$proc.HasExited) {
        $proc.CloseMainWindow() | Out-Null
        if(!$proc.WaitForExit(10000)){throw 'Light theme test did not exit'}
    }
}
