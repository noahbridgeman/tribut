# Speichert den Bildschirm verkleinert als JPEG, für tests/windows.sh
param([string]$ziel)
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$s = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
$b = New-Object System.Drawing.Bitmap $s.Width, $s.Height
[System.Drawing.Graphics]::FromImage($b).CopyFromScreen($s.Location, [System.Drawing.Point]::Empty, $s.Size)
$k = New-Object System.Drawing.Bitmap $b, 720, ([int](720 * $s.Height / $s.Width))
$k.Save((Join-Path (Get-Location) $ziel), [System.Drawing.Imaging.ImageFormat]::Jpeg)
