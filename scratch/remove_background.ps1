Add-Type -AssemblyName System.Drawing

$imagePath = "c:\Users\Jonathan\Desktop\Mes dossiers\godeliver\assets\logo.png"
$bmp = [System.Drawing.Bitmap]::FromFile($imagePath)

# Créer une nouvelle image avec support de la transparence (Format32bppArgb)
$newBmp = New-Object System.Drawing.Bitmap($bmp.Width, $bmp.Height, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($newBmp)
$g.DrawImage($bmp, 0, 0)
$g.Dispose()
$bmp.Dispose()

# Parcourir les pixels pour rendre le blanc transparent
for ($y = 0; $y -lt $newBmp.Height; $y++) {
    for ($x = 0; $x -lt $newBmp.Width; $x++) {
        $color = $newBmp.GetPixel($x, $y)
        # Si le pixel est presque blanc
        if ($color.R -gt 240 -and $color.G -gt 240 -and $color.B -gt 240) {
            # Définir transparent
            $newBmp.SetPixel($x, $y, [System.Drawing.Color]::FromArgb(0, 255, 255, 255))
        }
    }
}

# Sauvegarder dans un fichier temporaire puis écraser
$tempPath = "c:\Users\Jonathan\Desktop\Mes dossiers\godeliver\assets\logo_temp.png"
$newBmp.Save($tempPath, [System.Drawing.Imaging.ImageFormat]::Png)
$newBmp.Dispose()

Move-Item -Path $tempPath -Destination $imagePath -Force
Write-Host "Le fond blanc a été rendu transparent via PowerShell .NET !"
