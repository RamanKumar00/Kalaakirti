
Add-Type -AssemblyName System.Drawing

$sourceDir = ".\release_assets"
$inputFile = "promo_banner.png"
$inputPath = Join-Path $sourceDir $inputFile

if (!(Test-Path $inputPath)) {
    Write-Host "File $inputFile not found."
    exit
}

$img = [System.Drawing.Image]::FromFile($inputPath)

# Create a new bitmap to strip metadata and ensure correct format (24-bit RGB)
$bmp = New-Object System.Drawing.Bitmap 1024, 500
$graph = [System.Drawing.Graphics]::FromImage($bmp)
$graph.Clear([System.Drawing.Color]::Black) # Background color just in case
$graph.DrawImage($img, 0, 0, 1024, 500)

# Save as clean JPG
$jpgPath = Join-Path $sourceDir "promo_banner_final.jpg"
$bmp.Save($jpgPath, [System.Drawing.Imaging.ImageFormat]::Jpeg)
Write-Host "Created $jpgPath"

# Save as clean PNG
$pngPath = Join-Path $sourceDir "promo_banner_final.png"
$bmp.Save($pngPath, [System.Drawing.Imaging.ImageFormat]::Png)
Write-Host "Created $pngPath"

$img.Dispose()
$bmp.Dispose()
$graph.Dispose()
