# Render the actual application assets against both file list backgrounds.
using namespace System.Drawing
using namespace System.Drawing.Drawing2D
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
$root=Split-Path $PSScriptRoot -Parent
$assets="$root\crates\atlas-ui\assets\icons"
$sheet=[Bitmap]::new(1040,740)
$g=[Graphics]::FromImage($sheet)
$g.InterpolationMode='HighQualityBicubic'
$g.PixelOffsetMode='HighQuality'
$g.SmoothingMode='AntiAlias'
$g.TextRenderingHint='AntiAliasGridFit'
$g.Clear([ColorTranslator]::FromHtml('#161921'))
function Write-ZorynLabel([string]$text,[int]$x,[int]$y,[int]$size,[string]$color,[string]$align='Center',[string]$style='Regular'){
    $font=[Font]::new('Segoe UI',$size,[FontStyle]$style,[GraphicsUnit]::Pixel)
    $brush=[SolidBrush]::new([ColorTranslator]::FromHtml($color))
    $format=[StringFormat]::new()
    $format.Alignment=$align
    $g.DrawString($text,$font,$brush,[PointF]::new($x,$y),$format)
    $brush.Dispose();$font.Dispose();$format.Dispose()
}
function Show-ZorynAsset([string]$name,[int]$x,[int]$y,[int]$size){
    $im=[Image]::FromFile("$assets\$name.png")
    try { $g.DrawImage($im,$x-$size/2,$y,$size,$size) } finally { $im.Dispose() }
}
$names=@('Folder','File','Text','Document','Spreadsheet','PDF','Presentation','Archive',
         'Image','Audio','Video','Code','Python','Config','Font','Link')
Show-ZorynAsset 'zoryn' 106 17 112
Write-ZorynLabel 'Zoryn' 184 23 45 '#F6F8FC' 'Near' 'Bold'
Write-ZorynLabel 'Windows app and file icons' 187 84 18 '#AFBDD3' 'Near'
# Read the PNGs embedded in the .ico so each preview uses its native pixel size.
$bytes=[IO.File]::ReadAllBytes("$root\packaging\icons\zoryn.ico")
$left=596
for ($i=0; $i -lt [BitConverter]::ToUInt16($bytes,4); $i++){
    $p=6+$i*16
    $size=[int]$bytes[$p]
    if(!$size){$size=256}
    $data=[IO.MemoryStream]::new($bytes,[BitConverter]::ToInt32($bytes,$p+12),[BitConverter]::ToInt32($bytes,$p+8))
    $icon=[Image]::FromStream($data)
    if($icon.Width -ne $size -or $icon.Height -ne $size){throw "Invalid frame $size"}
    if($size -in 16,24,32,48,64) {
        $g.DrawImageUnscaled($icon,$left-$size/2,90-$size)
        Write-ZorynLabel "$size" $left 97 14 '#AFBDD3'
        $left+=86
    }
    $icon.Dispose();$data.Dispose()
}
foreach ($row in 0,1) {
    $top=144+298*$row
    $background=if($row){'#F3F5FA'}else{'#20242E'}
    $ink=if($row){'#38465E'}else{'#DBE3F4'}
    $fill=[SolidBrush]::new([ColorTranslator]::FromHtml($background))
    $g.FillRectangle($fill,0,$top,1040,298)
    $fill.Dispose()
    for($i=0;$i -lt $names.Length;$i++){
        $x=86+124*($i%8)
        $y=$top+22+138*[math]::Floor($i/8)
        Show-ZorynAsset ('filetypes\zoryn\'+$names[$i].ToLowerInvariant()) $x $y 80
        Write-ZorynLabel $names[$i] $x ($y+86) 16 $ink
    }
}
$g.Dispose()
New-Item -ItemType Directory -Force "$root\dist" | Out-Null
$sheet.Save("$root\dist\Zoryn-Icons.png",[Imaging.ImageFormat]::Png)
$sheet.Dispose()
