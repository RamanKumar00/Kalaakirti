
Add-Type -AssemblyName System.Drawing

$sourceDir = ".\release_assets"
if (!(Test-Path $sourceDir)) {
    Write-Host "Directory $sourceDir does not exist."
    exit
}

function Resize-Image ($filename, $width, $height, $newFilename) {
    $path = Join-Path $sourceDir $filename
    if (Test-Path $path) {
        $img = [System.Drawing.Image]::FromFile($path)
        
        # Check current size
        if ($img.Width -eq $width -and $img.Height -eq $height) {
             Write-Host "$filename is already $width x $height"
             $img.Dispose()
             return
        }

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

# Resize/Force App Icon to exactly 512x512
Resize-Image "app_icon.png" 512 512 "icon_512.png"
