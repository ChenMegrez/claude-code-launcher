# Generates claude.ico: orange background with a white 4-point star (Anthropic mark).
# Produces a multi-resolution ICO (16, 32, 48, 64, 128, 256) using System.Drawing.
Add-Type -AssemblyName System.Drawing

$ErrorActionPreference = 'Stop'
$outPath = Join-Path $PSScriptRoot 'claude.ico'
$sizes   = 16, 32, 48, 64, 128, 256
$orange  = [System.Drawing.Color]::FromArgb(255, 204, 120, 92)  # Anthropic warm orange

function New-ClaudeBitmap([int]$size) {
    $bmp = New-Object System.Drawing.Bitmap $size, $size
    $g   = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode     = 'AntiAlias'
    $g.InterpolationMode = 'HighQualityBicubic'
    $g.PixelOffsetMode   = 'HighQuality'
    $g.Clear([System.Drawing.Color]::Transparent)

    # Rounded square background
    $pad    = [int]($size * 0.04)
    $radius = [double]($size * 0.22)
    $rect   = New-Object System.Drawing.RectangleF $pad, $pad, ($size - 2*$pad), ($size - 2*$pad)
    $path   = New-Object System.Drawing.Drawing2D.GraphicsPath
    $path.AddArc($rect.X,                        $rect.Y,                        $radius, $radius, 180, 90)
    $path.AddArc($rect.Right - $radius,          $rect.Y,                        $radius, $radius, 270, 90)
    $path.AddArc($rect.Right - $radius,          $rect.Bottom - $radius,         $radius, $radius, 0,   90)
    $path.AddArc($rect.X,                        $rect.Bottom - $radius,         $radius, $radius, 90,  90)
    $path.CloseFigure()
    $bgBrush = New-Object System.Drawing.SolidBrush $orange
    $g.FillPath($bgBrush, $path)
    $bgBrush.Dispose()
    $path.Dispose()

    # 4-point concave star (Anthropic-style mark) built from two overlapping tapered diamonds
    $cx = $size / 2.0
    $cy = $size / 2.0
    $R  = $size * 0.36   # outer radius
    $w  = $size * 0.10   # waist half-width

    $white = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::White)

    # Vertical petal (top + bottom)
    $vertical = @(
        (New-Object System.Drawing.PointF $cx,       ($cy - $R)),
        (New-Object System.Drawing.PointF ($cx + $w), $cy),
        (New-Object System.Drawing.PointF $cx,       ($cy + $R)),
        (New-Object System.Drawing.PointF ($cx - $w), $cy)
    )
    $g.FillPolygon($white, $vertical)

    # Horizontal petal (left + right)
    $horizontal = @(
        (New-Object System.Drawing.PointF ($cx - $R), $cy),
        (New-Object System.Drawing.PointF $cx,       ($cy - $w)),
        (New-Object System.Drawing.PointF ($cx + $R), $cy),
        (New-Object System.Drawing.PointF $cx,       ($cy + $w))
    )
    $g.FillPolygon($white, $horizontal)

    $white.Dispose()
    $g.Dispose()
    return $bmp
}

# Encode each bitmap as PNG in-memory and write a proper multi-image ICO container.
$pngBytes = @{}
foreach ($s in $sizes) {
    $bmp = New-ClaudeBitmap $s
    $ms  = New-Object System.IO.MemoryStream
    $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
    $pngBytes[$s] = $ms.ToArray()
    $ms.Dispose()
    $bmp.Dispose()
}

$fs = [System.IO.File]::Open($outPath, 'Create')
$bw = New-Object System.IO.BinaryWriter $fs
try {
    # ICONDIR header
    $bw.Write([UInt16]0)                # reserved
    $bw.Write([UInt16]1)                # type = icon
    $bw.Write([UInt16]$sizes.Count)     # image count

    $headerSize  = 6
    $entrySize   = 16
    $dataOffset  = $headerSize + $entrySize * $sizes.Count

    foreach ($s in $sizes) {
        $bytes = $pngBytes[$s]
        $dim   = if ($s -ge 256) { 0 } else { [byte]$s }   # 0 means 256
        $bw.Write([byte]$dim)            # width
        $bw.Write([byte]$dim)            # height
        $bw.Write([byte]0)               # palette
        $bw.Write([byte]0)               # reserved
        $bw.Write([UInt16]1)             # color planes
        $bw.Write([UInt16]32)            # bits per pixel
        $bw.Write([UInt32]$bytes.Length) # image size
        $bw.Write([UInt32]$dataOffset)   # offset
        $dataOffset += $bytes.Length
    }
    foreach ($s in $sizes) {
        $bw.Write($pngBytes[$s])
    }
} finally {
    $bw.Dispose()
    $fs.Dispose()
}

Write-Host "Icon written: $outPath"
