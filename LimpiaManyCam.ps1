# Nombre Archivo: "LimpiaManyCam.ps1" - Actualizado Gem 05/11/2026 version 2
# Set-ExecutionPolicy Bypass -Scope Process -Force; & "C:\Users\Public\Documents\Automatico\LimpiaManyCam.ps1"

Write-Host "Iniciando limpieza profunda de ManyCam..." -ForegroundColor Yellow

# 1. Frenar y borrar servicios rebeldes (por si quedó alguno de ManyCam o WebCamoid en segundo plano)
$Servicios = @("ManyCam Service", "WebCamoid Service", "WebCamoid")
foreach ($Servicio in $Servicios) {
    Stop-Service -Name $Servicio -Force -ErrorAction SilentlyContinue
    Remove-Service -Name $Servicio -ErrorAction SilentlyContinue
}

# 2. Rutas del sistema donde Chocolatey y Windows metieron las garras
$RutasA_Limpiar = @(
    "$env:ProgramData",
    "$env:ProgramFiles",
    "${env:ProgramFiles(x86)}",
    "$env:AppData",
    "$env:LocalAppData",
    "C:\ProgramData\chocolatey\.chocolatey",
    "C:\ProgramData\chocolatey\lib",
    "C:\Windows\SystemTemp\ChocolateyScratch"
)

# 3. Lista de palabras clave a eliminar de raíz
$Objetivos = @("*ManyCam*", "*AutoHotkey*", "*WebCamoid*")

# 4. El súper barrido masivo de carpetas y archivos
foreach ($Ruta in $RutasA_Limpiar) {
    if (Test-Path $Ruta) {
        foreach ($Objetivo in $Objetivos) {
            Get-ChildItem -Path $Ruta -Filter $Objetivo -Recurse -ErrorAction SilentlyContinue | 
            ForEach-Object {
                Write-Host "Eliminando residuo: $($_.FullName)" -ForegroundColor Cyan
                Remove-Item -Path $_.FullName -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
    }
}

# 5. Barrido definitivo de Drivers instalados en el Almacén de Windows (La tortuga clave)
Write-Host "Buscando controladores oem asociados a ManyCam en el sistema..." -ForegroundColor Yellow
$DriversManyCam = pnputil /enum-drivers | Select-String -Pattern "ManyCam" -Context 4,2
foreach ($linea in $DriversManyCam) {
    # Extrae dinámicamente el oemXX.inf si aparece en la salida
    if ($linea -match "(oem\d+\.inf)") {
        $infName = $Matches[1]
        Write-Host "Desinstalando y purgando driver fantasma: $infName" -ForegroundColor Red
        pnputil /delete-driver $infName /force /uninstall /erroraction SilentlyContinue
    }
}

# 6. Carpeta de proyectos de ManyCam (ruta fija del usuario)
$CarpetaProyectos = "C:\Users\pomelo\Documents\ManyCam Projects"
if (Test-Path $CarpetaProyectos) {
    Write-Host "Eliminando carpeta de proyectos: $CarpetaProyectos" -ForegroundColor Cyan
    Remove-Item -Path $CarpetaProyectos -Recurse -Force -ErrorAction SilentlyContinue
}

# 7. Accesos directos en el escritorio
$Escritorios = @(
    "C:\Users\Public\Desktop",
    [Environment]::GetFolderPath('Desktop'),
    "C:\Users\pomelo\Desktop"
) | Select-Object -Unique

foreach ($Esc in $Escritorios) {
    if (Test-Path $Esc) {
        foreach ($Objetivo in $Objetivos) {
            Get-ChildItem -Path $Esc -Filter "$Objetivo.lnk" -ErrorAction SilentlyContinue |
            ForEach-Object {
                Write-Host "Eliminando acceso directo: $($_.FullName)" -ForegroundColor Cyan
                Remove-Item -Path $_.FullName -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
    }
}

Write-Host "`n¡Limpieza completa de ManyCam, drivers fantasma, AutoHotkey y WebCamoid finalizada con éxito!" -ForegroundColor Green