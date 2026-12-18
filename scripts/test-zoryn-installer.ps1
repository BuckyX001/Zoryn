# Interactive account test. Only run on a clean account without an installed Zoryn.
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
$setup="$root\dist\Zoryn-Setup.exe"
$work=Join-Path $root ('target\setup-test-'+[guid]::NewGuid().ToString('N'))
$app="$work\Zoryn Test"
$profileDir=Join-Path ([Environment]::GetFolderPath('ApplicationData')) 'Zoryn'
$start=Join-Path ([Environment]::GetFolderPath('Programs')) 'Zoryn.lnk'
$desktop=Join-Path ([Environment]::GetFolderPath('DesktopDirectory')) 'Zoryn.lnk'
$menu='HKCU:\Software\Classes\Directory\shell\Zoryn'
$background='HKCU:\Software\Classes\Directory\Background\shell\Zoryn'
$registration='HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\{4234DEE0-7A6D-4AA7-81E2-F35F06000311}_is1'
$owned=@($start,$desktop,$menu,$background,$registration)
foreach($path in ($owned + @($profileDir,'HKCU:\Software\Zoryn\Integration',"$env:LOCALAPPDATA\Programs\Zoryn"))){
    if(Test-Path -LiteralPath $path){throw "Existing Zoryn state, use a clean account: $path"}
}
if(Get-Process -Name zoryn,zoryn-search-service -ErrorAction SilentlyContinue){throw 'Close Zoryn first'}
New-Item -ItemType Directory -Path $work | Out-Null
Write-Output $work
function Invoke-ZorynSetup([string]$Program,[string[]]$Options,[string]$Label){
    $params=@('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART','/NOCLOSEAPPLICATIONS',"/LOG=""$work\$Label.log""")+$Options
    $p=Start-Process -FilePath $Program -ArgumentList $params -WindowStyle Hidden -PassThru -Wait
    if($p.ExitCode -ne 0){throw "$Label failed with code $($p.ExitCode)"}
}
$uninstaller="$app\unins000.exe"
try {
    Invoke-ZorynSetup $setup @("/DIR=""$app""",'/TASKS="desktopicon,shell,indexer"') 'install'
    foreach($path in ($owned+@("$app\zoryn.exe",$uninstaller,"$app\Zoryn-Guide.html","$app\zoryn-search-service.exe","$app\rclone.exe","$app\UnRAR.exe","$profileDir\extensions\cloud\extension.toml","$profileDir\extensions\icon-manager\extension.toml"))){
        if(!(Test-Path -LiteralPath $path)){throw "Missing $path"}
    }
    if(Test-Path "$app\portable"){throw 'Unexpected portable marker'}
    $ws=New-Object -ComObject WScript.Shell
    foreach($link in @($start,$desktop)){
        if($ws.CreateShortcut($link).TargetPath -ne "$app\zoryn.exe"){throw "Unexpected shortcut $link"}
    }
    if((Get-Item -LiteralPath "$menu\command").GetValue('') -ne """$app\zoryn.exe"" ""%1"""){throw 'Incorrect Explorer command'}
    if((Get-Item -LiteralPath "$background\command").GetValue('') -ne """$app\zoryn.exe"" ""%V"""){throw 'Incorrect Explorer background command'}
    $info=Get-ItemProperty -LiteralPath $registration
    if($info.DisplayName -ne 'Zoryn' -or $info.DisplayVersion -ne (Get-Item "$app\zoryn.exe").VersionInfo.ProductVersion){throw 'Unexpected uninstall record'}
    $version=Start-Process -FilePath "$app\zoryn.exe" -ArgumentList '--version' -WindowStyle Hidden -Wait -PassThru -RedirectStandardOutput "$work\version.txt"
    $v=(Get-Content "$work\version.txt" -Raw).Trim()
    if($version.ExitCode -or $v -ne "Zoryn $($info.DisplayVersion)"){throw "Unexpected app version $v"}
    Write-Output "Installed $v and verified metadata, shortcuts and Explorer commands."
    $settings="$profileDir\settings.json"
    if((Get-FileHash $settings).Hash -ne (Get-FileHash "$root\packaging\windows\indexer.json").Hash){throw 'Indexer opt-in failed'}
    $sample='{"auto_start_search_service":false,"thumbnail_cache_mb":96}'
    [IO.File]::WriteAllText($settings,$sample)
    Invoke-ZorynSetup $setup @('/TASKS="desktopicon,shell"') 'upgrade'
    if([IO.File]::ReadAllText($settings) -ne $sample -or !(Test-Path "$app\zoryn.exe")){throw 'Upgrade changed settings or installation directory'}
    Write-Output 'In-place reinstall preserved settings and installation path.'
} finally {
    if((Test-Path -LiteralPath $uninstaller) -and (Test-Path -LiteralPath $registration)){
        $installed=Get-ItemProperty -LiteralPath $registration
        if($installed.UninstallString -ne """$uninstaller"""){throw 'Unexpected uninstaller location'}
        Invoke-ZorynSetup $uninstaller @() 'uninstall'
    }
}
foreach($path in ($owned+@("$app\zoryn.exe",$uninstaller))){
    if(Test-Path -LiteralPath $path){throw "Uninstall left $path"}
}
if([IO.File]::ReadAllText($settings) -ne $sample){throw 'Profile was lost on uninstall'}
Write-Output 'Uninstall removed binaries, shortcuts, Explorer commands and registration. Profile preserved.'
# Only remove exact test fixtures created above. Leave all other content alone.
if([IO.File]::ReadAllText($settings) -eq $sample){Remove-Item -LiteralPath $settings}
foreach ($id in @('cloud','icon-manager')){
    foreach($leaf in @('extension.toml','icon.svg')){
        $f="$profileDir\extensions\$id\$leaf"
        if((Test-Path -LiteralPath $f) -and (Get-FileHash -LiteralPath $f).Hash -eq (Get-FileHash -LiteralPath "$root\extensions\$id\$leaf").Hash){
            Remove-Item -LiteralPath $f
        }
    }
}
foreach($p in @("$profileDir\extensions\cloud","$profileDir\extensions\icon-manager","$profileDir\extensions",$profileDir)){
    if((Test-Path -LiteralPath $p) -and !(Get-ChildItem -LiteralPath $p -Force)){[IO.Directory]::Delete($p,$false)}
}
