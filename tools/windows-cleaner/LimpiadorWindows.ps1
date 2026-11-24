<#
 Limpiador de Windows - ZuraEdu
 Elimina archivos basura (temporales, cachés, papelera, logs, miniaturas, etc.)
 y permite desinstalar programas que TÚ elijas.
 Uso:  LimpiadorWindows.exe            (analiza y pide confirmación)
       LimpiadorWindows.exe -Auto      (limpia sin preguntar)
#>
param([switch]$Auto)

# --- Auto-elevación a administrador ---
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) {
    $self = if ($PSCommandPath) { $PSCommandPath } else { [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName }
    $args2 = if ($self -like '*.ps1') { "-NoProfile -ExecutionPolicy Bypass -File `"$self`" $(if($Auto){'-Auto'})" } else { if($Auto){'-Auto'} }
    $exe = if ($self -like '*.ps1') { 'powershell.exe' } else { $self }
    Start-Process $exe -ArgumentList $args2 -Verb RunAs
    exit
}

$ErrorActionPreference = 'SilentlyContinue'
$fmt = { param($b) if ($b -ge 1GB) { '{0:N2} GB' -f ($b/1GB) } else { '{0:N1} MB' -f ($b/1MB) } }

# Carpetas SEGURAS de borrar (solo contenido, nunca la carpeta en sí)
$targets = @(
    @{ N='Temporales del usuario';        P="$env:TEMP" },
    @{ N='Temporales de Windows';         P="$env:WINDIR\Temp" },
    @{ N='Caché de Windows Update';       P="$env:WINDIR\SoftwareDistribution\Download" },
    @{ N='Prefetch';                      P="$env:WINDIR\Prefetch" },
    @{ N='Informes de errores (WER)';     P="$env:ProgramData\Microsoft\Windows\WER" },
    @{ N='Volcados de memoria';           P="$env:WINDIR\Minidump" },
    @{ N='Logs de Windows (CBS)';         P="$env:WINDIR\Logs\CBS" },
    @{ N='Miniaturas';                    P="$env:LOCALAPPDATA\Microsoft\Windows\Explorer"; Filter='thumbcache_*.db' },
    @{ N='Caché Chrome';                  P="$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Cache" },
    @{ N='Caché Edge';                    P="$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Cache" },
    @{ N='Caché Firefox';                 P="$env:LOCALAPPDATA\Mozilla\Firefox\Profiles"; Filter='cache2' },
    @{ N='Caché de Teams/otros (temp)';   P="$env:LOCALAPPDATA\Temp" }
)

function Get-Size($t) {
    if (-not (Test-Path $t.P)) { return 0 }
    $gci = if ($t.Filter) { Get-ChildItem $t.P -Recurse -Force -Include $t.Filter -File } else { Get-ChildItem $t.P -Recurse -Force -File }
    ($gci | Measure-Object Length -Sum).Sum
}

Write-Host "`n=== Limpiador de Windows ===" -ForegroundColor Cyan
Write-Host "Analizando...`n"
$total = 0
foreach ($t in $targets) {
    $s = [long](Get-Size $t); $t.Size = $s; $total += $s
    '{0,-32} {1,12}' -f $t.N, (& $fmt $s) | Write-Host
}
$rb = (New-Object -ComObject Shell.Application).NameSpace(0xA).Items()
'{0,-32} {1,12}' -f 'Papelera de reciclaje', "$($rb.Count) elementos" | Write-Host
Write-Host ("`nTotal recuperable aprox.: " + (& $fmt $total)) -ForegroundColor Green

if (-not $Auto) {
    $r = Read-Host "`n¿Eliminar estos archivos basura? (S/N)"
    if ($r -notmatch '^[sSyY]') { Write-Host 'Cancelado.'; Read-Host 'Enter para salir'; exit }
}

Write-Host "`nLimpiando..." -ForegroundColor Yellow
foreach ($t in $targets) {
    if (-not (Test-Path $t.P)) { continue }
    if ($t.Filter) {
        Get-ChildItem $t.P -Recurse -Force -Include $t.Filter | Remove-Item -Recurse -Force
    } else {
        Get-ChildItem $t.P -Force | Remove-Item -Recurse -Force
    }
}
Clear-RecycleBin -Force
Clear-DnsClientCache
Write-Host 'Limpieza terminada.' -ForegroundColor Green

# --- Programas instalados: tú eliges cuáles quitar (nunca se borra nada automáticamente) ---
if (-not $Auto) {
    $r = Read-Host "`n¿Quieres revisar los programas instalados para desinstalar los que no uses? (S/N)"
    if ($r -match '^[sSyY]') {
        $keys = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*','HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
        $apps = Get-ItemProperty $keys | Where-Object { $_.DisplayName -and $_.UninstallString -and -not $_.SystemComponent } |
                Sort-Object DisplayName -Unique
        $i = 0; $apps | ForEach-Object { $i++; '{0,3}. {1}  {2}' -f $i, $_.DisplayName, $_.DisplayVersion }
        $sel = Read-Host "`nNúmeros a desinstalar separados por coma (Enter = ninguno)"
        foreach ($n in ($sel -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ -match '^\d+$' })) {
            $a = $apps[[int]$n - 1]; if (-not $a) { continue }
            if ((Read-Host "Desinstalar '$($a.DisplayName)'? (S/N)") -match '^[sSyY]') {
                Start-Process cmd.exe -ArgumentList "/c $($a.UninstallString)" -Wait
            }
        }
    }
    Read-Host "`nEnter para salir"
}
