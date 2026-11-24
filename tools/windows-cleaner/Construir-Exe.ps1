# Ejecutar UNA vez en Windows (PowerShell) para generar LimpiadorWindows.exe
Set-Location $PSScriptRoot
if (-not (Get-Module -ListAvailable ps2exe)) { Install-Module ps2exe -Scope CurrentUser -Force }
Invoke-ps2exe -inputFile .\LimpiadorWindows.ps1 -outputFile .\LimpiadorWindows.exe -requireAdmin -title 'Limpiador de Windows'
Write-Host 'Listo: LimpiadorWindows.exe' -ForegroundColor Green
