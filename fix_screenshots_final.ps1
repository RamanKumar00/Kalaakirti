
Add-Type -AssemblyName System.Drawing

$sourceDir = ".\release_assets"

function Resize-To-Canvas ($filename, $targetW, $targetH, $newFilename) {
    $path = Join-Path $sourceDir $filename
    if (Test-Path $path) {
        $img = [System.Drawing.Image]::FromFile($path)
        
        # Target Dimensions
        $canvas = New-Object System.Drawing.Bitmap $targetW, $targetH
        $graph = [System.Drawing.Graphics]::FromImage($canvas)
        $graph.Clear([System.Drawing.Color]::FromArgb(20, 20, 20)) # Dark background
        $graph.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        
        # Calculate Aspect Ratio safe fit
        $ratioX = $targetW / $img.Width
        $ratioY = $targetH / $img.Height
        $ratio = [Math]::Min($ratioX, $ratioY)
        
        $newW = [int]($img.Width * $ratio)
        $newH = [int]($img.Height * $ratio)
        
        $posX = [int](($targetW - $newW) / 2)
        $posY = [int](($targetH - $newH) / 2)
        
        $graph.DrawImage($img, $posX, $posY, $newW, $newH)
        
        $newPath = Join-Path $sourceDir $newFilename
        $canvas.Save($newPath, [System.Drawing.Imaging.ImageFormat]::Jpeg)
        
        $img.Dispose()
        $canvas.Dispose()
        $graph.Dispose()
        Write-Host "Created $newFilename ($targetW x $targetH)"
    } else {
        Write-Host "File $filename not found."
    }
}

# Fix Promo Banner if it's not 1024x500
$promo = [System.Drawing.Image]::FromFile((Join-Path $sourceDir "promo_banner.png"))
if ($promo.Width -ne 1024 -or $promo.Height -ne 500) {
    Write-Host "Fixing Promo Banner dimensions..."
    # Force resize to 1024x500 (Promo is usually a banner so stretch might be ok, but let's fit)
    # Actually for promo, let's just stretch to fill if close, or crop? 
    # Let's use the same fit method but maybe it leaves bars.
    # Better: Center Crop to 1024x500
    
    $bmp = New-Object System.Drawing.Bitmap 1024, 500
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    # Draw scaled to cover
    $scale = 1024.0 / $promo.Width
    if (($promo.Height * $scale) -lt 500) { $scale = 500.0 / $promo.Height }
    
    $drawW = $promo.Width * $scale
    $drawH = $promo.Height * $scale
    $dX = (1024 - $drawW) / 2
    $dY = (500 - $drawH) / 2
    
    $g.DrawImage($promo, [int]$dX, [int]$dY, [int]$drawW, [int]$drawH)
    $bmp.Save((Join-Path $sourceDir "promo_banner_fixed_1024x500.jpg"), [System.Drawing.Imaging.ImageFormat]::Jpeg)
    
    $bmp.Dispose()
    $g.Dispose()
    Write-Host "Created promo_banner_fixed_1024x500.jpg"
} else {
    Write-Host "Promo Banner is already correct size."
}
$promo.Dispose()


# Fix Screenshots to 1280x800 (Standard Tablet Landscape)
Resize-To-Canvas "screenshot_home.png" 1280 800 "screenshot_home_1280x800.jpg"
Resize-To-Canvas "screenshot_detail.png" 1280 800 "screenshot_detail_1280x800.jpg"
Resize-To-Canvas "screenshot_categories.png" 1280 800 "screenshot_categories_1280x800.jpg"
