# Limpiador de Windows

1. Copia esta carpeta a tu PC con Windows.
2. Abre PowerShell y ejecuta: `powershell -ExecutionPolicy Bypass -File .\Construir-Exe.ps1`
3. Se genera `LimpiadorWindows.exe` (pide permisos de administrador).

Qué limpia: temporales, caché de Windows Update, prefetch, informes de error,
miniaturas, caché de Chrome/Edge/Firefox y papelera. Muestra el espacio a
recuperar y pide confirmación. Los programas solo se desinstalan si TÚ eliges
el número en la lista. `-Auto` limpia sin preguntar (no toca programas).
Sin compilar: `powershell -ExecutionPolicy Bypass -File .\LimpiadorWindows.ps1`
