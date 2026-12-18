# Zoryn vector artwork. Run with Windows PowerShell in STA mode.
using namespace System.Windows
using namespace System.Windows.Media
using namespace System.Windows.Media.Imaging
$ErrorActionPreference='Stop'
Add-Type -AssemblyName PresentationCore,WindowsBase
$root=Split-Path $PSScriptRoot -Parent
$assets="$root\crates\atlas-ui\assets"
$types="$assets\icons\filetypes\zoryn"
New-Item -ItemType Directory -Force $types | Out-Null

# The 64-unit masters are rasterized at build time. No fonts or shell resources.
function New-ZorynFill([string]$colors) {
    $stops=$colors.Split(' ')
    if ($stops.Count -eq 1) {return [SolidColorBrush]::new([ColorConverter]::ConvertFromString($colors))}
    $gradient=[LinearGradientBrush]::new()
    $gradient.StartPoint=[Point]::new(0.23,0)
    $gradient.EndPoint=[Point]::new(0.74,1)
    for($n=0;$n -lt $stops.Count;$n++){
        $gradient.GradientStops.Add([GradientStop]::new([ColorConverter]::ConvertFromString($stops[$n]),$n/($stops.Count-1)))
    }
    return $gradient
}
function Add-ZorynShape([string]$path,[string]$color='#ffffff'){
    $dc.DrawGeometry((New-ZorynFill $color),$null,[Geometry]::Parse($path))
}
function Add-ZorynStroke([string]$path,[double]$weight=4,[string]$color='#ffffff'){
    $pen=[Pen]::new((New-ZorynFill $color),$weight)
    $pen.StartLineCap=$pen.EndLineCap=$pen.LineJoin='Round'
    $dc.DrawGeometry($null,$pen,[Geometry]::Parse($path))
}
$paper=[ordered]@{
    file='#B0BED0 #7889A4'; text='#8FAAC4 #4C6B90'; document='#55B2FF #2857D8'
    pdf='#FF7B72 #E3334D'; spreadsheet='#44D798 #058765'; presentation='#FFAD57 #ED5B2D'
    image='#C08AFF #7643DC'; audio='#FF85B7 #D52C7B'; video='#9488FF #5147D9'
    code='#29CBE2 #007EAE'; python='#518CCC #235597'; archive='#FFCB56 #DA841C'
    font='#E385D7 #9744AA'; link='#83A7EA #4666C0'; config='#8C9BAF #45576F'
}
# A silver folder with a white insert and a graphite pocket. The outline
# stays visible on both the light desktop and a black taskbar.
function Add-ZorynAppMark([string]$kind){
    $back='M3,16 Q3,6 13,6 H22 C29,6 29,13 36,13 H51 Q61,13 61,23 V47 Q61,57 51,57 H13 Q3,57 3,47 Z'
    $pocket='M2,33 Q2,25 10,25 H25 C34,25 34,18 43,18 H54 Q62,18 62,26 V48 Q62,58 52,58 H12 Q2,58 2,48 Z'
    if($kind -eq 'mono'){
        Add-ZorynShape 'M3,16 Q3,6 13,6 H22 C29,6 29,13 36,13 H51 Q55,13 57,15 H43 C33,15 33,22 25,22 H10 Q6,22 3,24 Z' '#30FFFFFF'
        Add-ZorynShape $pocket '#30FFFFFF'
        return
    }
    Add-ZorynStroke $back 1 '#999999'
    Add-ZorynShape $back '#F9F9F9 #999999 #565656'
    Add-ZorynShape 'M7,23 Q7,17 13,17 H52 Q57,17 57,23 V41 H7 Z' '#888888'
    Add-ZorynShape 'M7,24 Q7,18 13,18 H52 Q57,18 57,24 V41 H7 Z' '#FFFFFF #DEDEDE'
    Add-ZorynStroke $pocket 1.2 '#C0C0C0 #747474'
    Add-ZorynShape $pocket '#535353 #232323 #060606'
    Add-ZorynShape 'M2,33 Q2,25 10,25 H25 C34,25 34,18 43,18 H54 Q62,18 62,26 V27.4 Q62,19.4 54,19.4 H43 C34,19.4 34,26.4 25,26.4 H10 Q2,26.4 2,34.4 Z' '#B4B4B4 #636363'
    # Short polished inset on the front pocket.
    Add-ZorynStroke 'M43,49 H52' 3.2 '#FFFFFF #D9D9D9'
}
function Add-ZorynFolder([string]$kind){
    if($kind -in @('color','mono')) {Add-ZorynAppMark $kind; return}
    $back='M3,16 Q3,7 12,7 H23 C29,7 29,14 35,14 H52 Q61,14 61,23 V48 Q61,57 52,57 H12 Q3,57 3,48 Z'
    Add-ZorynShape $back '#57EBE2 #21ADD9 #3261DC'
    Add-ZorynShape 'M3,16 Q3,7 12,7 H23 C29,7 29,14 35,14 H52 Q61,14 61,23 V24 Q61,15 52,15 H35 C29,15 29,8 23,8 H12 Q3,8 3,17 Z' '#73FFFFFF'
    Add-ZorynShape 'M7,23 Q7,18 12,18 H52 Q57,18 57,23 V41 H7 Z' '#F3FEFF #A3DBFF'
    Add-ZorynShape 'M3,31 C3,26 6,23 11,23 H27 C36,23 36,17 44,17 H54 Q62,17 62,25 V48 Q62,58 52,58 H12 Q2,58 2,48 Z' '#1957BA'
    Add-ZorynShape 'M2,31 Q2,23 11,23 H27 C36,23 36,17 44,17 H54 Q62,17 62,25 V47 Q62,57 52,57 H12 Q2,57 2,47 Z' '#63BFFF #337DFF #4143D6'
    Add-ZorynStroke 'M3,30 Q3,23.65 11,23.65 H27 C36,23.65 36,17.65 44,17.65 H54 Q60,17.65 61,23' 0.85 '#70FFFFFF'
    if($kind -eq 'lock'){
        Add-ZorynStroke 'M25,38 V33 A7,7 0 0 1 39,33 V38' 3.8
        Add-ZorynShape 'M24,35 H40 Q43,35 43,38 V47 Q43,50 40,50 H24 Q21,50 21,47 V38 Q21,35 24,35Z'
        Add-ZorynStroke 'M32,41 V44' 4 '#3561D9'
    }
}
function Add-ZorynPage([string]$kind) {
    Add-ZorynShape 'M10,11 Q10,3 18,3 H37 Q39,3 41,5 L52,16 Q54,18 54,20 V53 Q54,61 46,61 H18 Q10,61 10,53 Z' $paper[$kind]
    Add-ZorynShape 'M38,5 L54,21 V30 L40,18 Z' '#20082450'
    Add-ZorynShape 'M37,3 Q39,3 41,5 L52,16 Q54,18 54,20 H44 Q37,20 37,13 Z' '#CFFFFFFF'
    switch($kind) {
        'text' { Add-ZorynStroke 'M21,29 H43 M21,37 H43 M21,45 H34' 3.8 }
        'document' { Add-ZorynStroke 'M19,28 L25,46 L32,32 L39,46 L45,28' 4.4 }
        'spreadsheet' {
            Add-ZorynStroke 'M20,27 H44 V47 H20 Z M20,36 H44 M29,27 V47' 3.5
        }
        'pdf' {
            Add-ZorynShape 'F0 M15,46 V28 H21 Q26,28 26,34 Q26,40 21,40 H19 V46Z M19,31.5 H21 Q22.5,31.5 22.5,34 Q22.5,36.5 21,36.5 H19Z M28,28 H33 Q39,28 39,35 V39 Q39,46 33,46 H28Z M32,31.5 V42.5 H33 Q35,42.5 35,39 V35 Q35,31.5 33,31.5 Z M41,28 H50 V31.5 H45 V35.5 H49 V39 H45 V46 H41Z'
        }
        'presentation' { Add-ZorynShape 'M31,25 A12,12 0 1 0 43,37 H31 Z M35,22 V33 H46 A11,11 0 0 0 35,22' }
        'image' {
            Add-ZorynShape 'M18,47 L27,34 Q28,32 30,34 L36,40 L40,35 Q41,34 42,36 L48,47 Z M41,28 A4,4 0 1 1 33,28 A4,4 0 1 1 41,28'
        }
        'audio' {
            Add-ZorynShape 'M26,28 L44,24 V43 C44,50 32,51 32,44 Q32,39 40,39 V32 L30,34 V46 C30,53 18,54 18,47 Q18,42 26,42Z'
        }
        'video' { Add-ZorynShape 'M25,27 Q25,24 28,26 L45,36 Q47,37 45,39 L28,49 Q25,51 25,48 Z' }
        'code' { Add-ZorynStroke 'M24,30 L17,37 L24,44 M40,30 L47,37 L40,44 M35,26 L29,48' 3.7 }
        'python' {
            Add-ZorynShape 'F0 M19,38 V27 H26 A6,6 0 0 1 26,39 H23 V46 H19 Z M23,31 H26 A2,2 0 0 1 26,35 H23 Z'
            Add-ZorynStroke 'M34,32 L39,43 L45,32 M39,43 L36,49' 4 '#FFDE74'
        }
        'archive' {
            Add-ZorynShape 'M24,4 H29 V10 H24 Z M29,10 H34 V16 H29 Z M24,16 H29 V22 H24 Z M29,22 H34 V28 H29 Z M24,28 H29 V34 H24 Z' '#62390B'
            Add-ZorynStroke 'M25,36 H33 L36,47 H22 Z' 3.8 '#62390B'
        }
        'font' { Add-ZorynStroke 'M20,47 L30,26 H34 L44,47 M24,40 H40' 4 }
        'link' { Add-ZorynStroke 'M20,47 L42,27 M24,27 H43 V46' 5 }
        'config' { Add-ZorynStroke 'M20,31 H44 M20,43 H44 M27,27 V35 M37,39 V47' 4 }
    }
}
function New-ZorynMark([int]$size,[string]$kind) {
    $visual=[DrawingVisual]::new()
    $dc=$visual.RenderOpen()
    $dc.PushTransform([ScaleTransform]::new($size/16,$size/16))
    if ($paper.Contains($kind)) {Add-ZorynPage $kind} else {Add-ZorynFolder $kind}
    $dc.Pop()
    $dc.Close()
    $canvas=[RenderTargetBitmap]::new(4*$size,4*$size,96,96,[PixelFormats]::Pbgra32)
    $canvas.Render($visual)
    $scaled=[TransformedBitmap]::new($canvas,[ScaleTransform]::new(0.25,0.25))
    $encoder=[PngBitmapEncoder]::new()
    $encoder.Frames.Add([BitmapFrame]::Create($scaled))
    $stream=[IO.MemoryStream]::new()
    $encoder.Save($stream)
    $bytes=$stream.ToArray()
    $stream.Dispose()
    return ,$bytes
}
foreach($edge in @(32,64,128)){
    New-Item -ItemType Directory -Force "$types\$edge" | Out-Null
}
foreach($kind in @('folder') + @($paper.Keys)){
    foreach($edge in @(32,64,128)){
        [IO.File]::WriteAllBytes("$types\$edge\$kind.png",(New-ZorynMark $edge $kind))
    }
    [IO.File]::WriteAllBytes("$types\$kind.png",(New-ZorynMark 256 $kind))
}
[IO.File]::WriteAllBytes("$assets\icons\zoryn.png",(New-ZorynMark 256 'color'))
[IO.File]::WriteAllBytes("$assets\icons\zoryn-mark.png",(New-ZorynMark 256 'mono'))
[IO.File]::WriteAllBytes("$assets\illustrations\zoryn-lock.png",(New-ZorynMark 256 'lock'))
$sizes=@(16,20,24,32,40,48,64,96,128,256)
$writer=[IO.BinaryWriter]::new([IO.File]::Create("$root\packaging\icons\zoryn.ico"))
try {
    $writer.Write([int]65536)
    $writer.Write([uint16]$sizes.Count)
    $offset=6+16*$sizes.Count
    $images=@()
    foreach($s in $sizes){
        $png=New-ZorynMark $s 'color'
        $images+=,$png
        $writer.Write([int](($s%256)*257))
        $writer.Write([uint16]1)
        $writer.Write([uint16]32)
        $writer.Write([int]$png.Length)
        $writer.Write([int]$offset)
        $offset+=$png.Length
    }
    foreach($png in $images){$writer.Write([byte[]]$png)}
} finally {$writer.Dispose()}
