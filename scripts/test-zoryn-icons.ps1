# Verify the exact Windows icon resource payloads without executing the setup or app.
param([Parameter(Mandatory)][string[]]$Binaries)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
Add-Type @'
using System;
using System.IO;
using System.Runtime.InteropServices;
using System.Collections.Generic;
public static class ZorynResources {
    delegate bool EnumName(IntPtr module, IntPtr type, IntPtr id, IntPtr param);
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
    static extern bool EnumResourceNames(IntPtr module, IntPtr type, EnumName callback, IntPtr param);
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
    static extern IntPtr LoadLibraryEx(string name, IntPtr file, uint flags);
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode)]
    static extern IntPtr FindResource(IntPtr module, IntPtr id, IntPtr type);
    [DllImport("kernel32.dll")] static extern IntPtr LoadResource(IntPtr module, IntPtr info);
    [DllImport("kernel32.dll")] static extern IntPtr LockResource(IntPtr handle);
    [DllImport("kernel32.dll")] static extern int SizeofResource(IntPtr module, IntPtr info);
    [DllImport("kernel32.dll")] static extern bool FreeLibrary(IntPtr module);
    public static List<byte[]> ReadIcons(string name) {
        var module = LoadLibraryEx(name,IntPtr.Zero,2);
        if (module == IntPtr.Zero) throw new IOException("Cannot open "+name);
        try {
            var result = new List<byte[]>();
            EnumName collect = (handle,type,id,param) => {
                var info = FindResource(handle,id,type);
                if (info == IntPtr.Zero) return false;
                var bytes = new byte[SizeofResource(handle,info)];
                var ptr = LockResource(LoadResource(handle,info));
                Marshal.Copy(ptr,bytes,0,bytes.Length);
                result.Add(bytes);
                return true;
            };
            if (!EnumResourceNames(module,(IntPtr)3,collect,IntPtr.Zero))
                throw new IOException("Cannot enumerate icons in "+name);
            return result;
        } finally { FreeLibrary(module); }
    }
}
'@
$ico=[IO.File]::ReadAllBytes("$root\packaging\icons\zoryn.ico")
$count=[BitConverter]::ToUInt16($ico,4)
if($count -ne 10){throw "Unexpected icon frame count $count"}
Add-Type -AssemblyName System.Drawing
for($i=0;$i -lt $count;$i++){
    $pos=6+16*$i
    $edge=@(16,20,24,32,40,48,64,96,128,256)[$i]
    $length=[BitConverter]::ToInt32($ico,$pos+8)
    $offset=[BitConverter]::ToInt32($ico,$pos+12)
    $stream=[IO.MemoryStream]::new($ico,$offset,$length,$false)
    $bitmap=[Drawing.Bitmap]::new($stream)
    try {
        if($bitmap.Width -ne $edge -or $bitmap.Height -ne $edge){throw "Invalid size at frame $i"}
        $dark=$bright=$clear=$false
        for($y=0;$y -lt $edge;$y++){
            for($x=0;$x -lt $edge;$x++){
                $pixel=$bitmap.GetPixel($x,$y)
                if(!$pixel.A){$clear=$true; continue}
                if($pixel.R -ne $pixel.G -or $pixel.G -ne $pixel.B){throw "Non-gray pixel at $edge px, $x,$y"}
                if($pixel.A -gt 220 -and $pixel.R -lt 40){$dark=$true}
                if($pixel.A -gt 220 -and $pixel.R -gt 220){$bright=$true}
            }
        }
        if(!$bright -or !$dark -or !$clear){throw "Missing contrast or transparency at $edge px"}
    } finally {$bitmap.Dispose(); $stream.Dispose()}
}
Write-Output "All $count sizes have grayscale artwork and transparency."
$hash=[Security.Cryptography.SHA256]::Create()
try {
    foreach($bin in $Binaries){
        $path=(Resolve-Path -LiteralPath $bin).Path
        $embedded=@{}
        foreach($png in [ZorynResources]::ReadIcons($path)){
            if($png){$embedded[[Convert]::ToBase64String($hash.ComputeHash($png))]=$id}
        }
        for($i=0;$i -lt $count;$i++){
            $pos=6+16*$i
            $length=[BitConverter]::ToInt32($ico,$pos+8)
            $offset=[BitConverter]::ToInt32($ico,$pos+12)
            $digest=[Convert]::ToBase64String($hash.ComputeHash($ico,$offset,$length))
            if(!$embedded.ContainsKey($digest)){throw "Missing frame $i in $bin"}
        }
        Write-Output "$bin has all $count Zoryn icon frames."
    }
} finally { $hash.Dispose() }
