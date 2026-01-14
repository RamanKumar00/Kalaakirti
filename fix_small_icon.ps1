
Add-Type -AssemblyName System.Drawing

$sourceDir = ".\release_assets"
if (!(Test-Path $sourceDir)) {
    Write-Host "Directory $sourceDir does not exist."
    exit
}

function Resize-Image-Strict ($inputFilename, $width, $height, $outputFilename) {
    $inPath = Join-Path $sourceDir $inputFilename
    $outPath = Join-Path $sourceDir $outputFilename
    
    if (Test-Path $inPath) {
        $img = [System.Drawing.Image]::FromFile($inPath)
        
        # Create new bitmap with exact dimensions and PixelFormat
        $bmp = New-Object System.Drawing.Bitmap $width, $height, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb
        $bmp.SetResolution(72, 72) # Ensure standard 72 DPI
        
        $graph = [System.Drawing.Graphics]::FromImage($bmp)
        $graph.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $graph.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
        $graph.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        $graph.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality

        $graph.DrawImage($img, 0, 0, $width, $height)
        
        $bmp.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)
        
        $img.Dispose()
        $bmp.Dispose()
        $graph.Dispose()
        
        Write-Host "Generated $outputFilename ($width x $height)"
    } else {
        Write-Host "File $inputFilename not found."
    }
}

# Generate strictly formatted 114x114 icon
Resize-Image-Strict "app_icon.png" 114 114 "icon_114_final.png"
