
Add-Type -AssemblyName System.Drawing

$sourceDir = ".\release_assets"
$files = @("screenshot_home.jpg", "screenshot_detail.jpg", "screenshot_categories.jpg")

foreach ($file in $files) {
    $path = Join-Path $sourceDir $file
    if (Test-Path $path) {
        $img = [System.Drawing.Image]::FromFile($path)
        Write-Host "$file : $($img.Width) x $($img.Height)"
        $img.Dispose()
    }
}
