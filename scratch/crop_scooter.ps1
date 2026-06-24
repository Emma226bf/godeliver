Add-Type -AssemblyName System.Drawing

$imagePath = "c:\Users\Jonathan\Desktop\Mes dossiers\godeliver\assets\logo_transparent.png"
$bmp = [System.Drawing.Bitmap]::FromFile($imagePath)

# Garder uniquement la partie supérieure de l'illustration (environ 65% de la hauteur)
$cropHeight = [int]($bmp.Height * 0.62)
$cropArea = New-Object System.Drawing.Rectangle(0, 0, $bmp.Width, $cropHeight)

$croppedBmp = New-Object System.Drawing.Bitmap($bmp.Width, $cropHeight, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($croppedBmp)
$g.DrawImage($bmp, 0, 0, $cropArea, [System.Drawing.GraphicsUnit]::Pixel)

$g.Dispose()
$bmp.Dispose()

$outputPath = "c:\Users\Jonathan\Desktop\Mes dossiers\godeliver\assets\logo_scooter.png"
$croppedBmp.Save($outputPath, [System.Drawing.Imaging.ImageFormat]::Png)
$croppedBmp.Dispose()

Write-Host "L'illustration du scooter a été extraite et sauvegardée sous logo_scooter.png !"
