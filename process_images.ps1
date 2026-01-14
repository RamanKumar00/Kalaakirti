
Add-Type -AssemblyName System.Drawing

$sourceDir = ".\release_assets"
if (!(Test-Path $sourceDir)) {
    Write-Host "Directory $sourceDir does not exist."
    exit
}

function Convert-ToJpg ($filename) {
    $path = Join-Path $sourceDir $filename
    if (Test-Path $path) {
        $img = [System.Drawing.Image]::FromFile($path)
        $newName = $filename.Replace(".png", ".jpg")
        $newPath = Join-Path $sourceDir $newName
        $img.Save($newPath, [System.Drawing.Imaging.ImageFormat]::Jpeg)
        $img.Dispose()
        Write-Host "Converted $filename to $newName"
    } else {
        Write-Host "File $filename not found."
    }
}

function Resize-Image ($filename, $width, $height, $newFilename) {
    $path = Join-Path $sourceDir $filename
    if (Test-Path $path) {
        $img = [System.Drawing.Image]::FromFile($path)
        $res = New-Object System.Drawing.Bitmap $width, $height
        $graph = [System.Drawing.Graphics]::FromImage($res)
        $graph.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $graph.DrawImage($img, 0, 0, $width, $height)
        
        $newPath = Join-Path $sourceDir $newFilename
        $res.Save($newPath, [System.Drawing.Imaging.ImageFormat]::Png)
        
        $img.Dispose()
        $res.Dispose()
        $graph.Dispose()
        Write-Host "Resized $filename to $newFilename ($width x $height)"
    } else {
        Write-Host "File $filename not found."
    }
}

# 1. Resize Icon for Amazon (small icon)
Resize-Image "app_icon.png" 114 114 "icon_114.png"

# 2. Convert Promo Banner to JPG
Convert-ToJpg "promo_banner.png"

# 3. Convert Screenshots to JPG
Convert-ToJpg "screenshot_home.png"
Convert-ToJpg "screenshot_detail.png"
Convert-ToJpg "screenshot_categories.png"
