# ============================================================
# Nombre de Archivo "SimilCPU-Z-Old-Machine.ps1"
# Version 2 en pwsh-Basada en V1 de Grok - 30/12/2026-Gemini-
# Reporte de Hardware estilo CPU-Z (taller)
# Compatible con PowerShell 7 (recomendado) y Windows PowerShell 5.1
# Soporta DDR2 / DDR3 / DDR4 / DDR5
# ============================================================

# Forzar UTF8 para que se vean bien los caracteres
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

$ErrorActionPreference = "Stop"
$pcName = $env:COMPUTERNAME
$outFile = Join-Path $PSScriptRoot "$pcName.txt"

Write-Host "Generando reporte de hardware, aguarde..." -ForegroundColor Cyan
Write-Host ""

# ------------------------------------------------------------
# Función auxiliar para limpiar strings
# ------------------------------------------------------------
function Clean-String {
    param([string]$Value)
    if ([string]::IsNullOrWhiteSpace($Value)) { return "?" }
    $clean = $Value.Trim() -replace '^0+$', '?'
    if ([string]::IsNullOrWhiteSpace($clean)) { return "?" }
    return $clean
}

# ------------------------------------------------------------
# Inicio del reporte
# ------------------------------------------------------------
$report = @()
$report += "=============================================="
$report += "  REPORTE DE HARDWARE - TALLER  (v8 - PowerShell)"
$report += "=============================================="
$report += "Equipo  : $pcName"
$report += "Usuario : $env:USERNAME"
$report += "Fecha   : $(Get-Date -Format 'dd/MM/yyyy   Hora: HH:mm:ss')"
$report += "=============================================="
$report += ""

# ============================================================
# CPU
# ============================================================
$report += "[CPU]"

try {
    $cpu = Get-CimInstance Win32_Processor -ErrorAction Stop | Select-Object -First 1
} catch {
    $cpu = Get-WmiObject Win32_Processor | Select-Object -First 1
}

if ($cpu) {
    $report += "Modelo    : $($cpu.Name.Trim())"
    $report += "Nucleos   : $($cpu.NumberOfCores)"
    $report += "Logicos   : $($cpu.NumberOfLogicalProcessors)"
    $report += "Velocidad : $($cpu.MaxClockSpeed) MHz"
} else {
    $report += "Modelo    : No detectado"
}
$report += ""

# ============================================================
# MEMORIA RAM
# ============================================================
$report += "[MEMORIA RAM]"

try {
    $rams = Get-CimInstance Win32_PhysicalMemory -ErrorAction Stop
} catch {
    $rams = Get-WmiObject Win32_PhysicalMemory
}

$validRams = $rams | Where-Object { $_.Capacity -gt 0 }

# Tipo de memoria
$tipoRAM = "Desconocido"
$smbiosType = ($validRams | Select-Object -First 1).SMBIOSMemoryType

switch ($smbiosType) {
    19 { $tipoRAM = "DDR2" }
    20 { $tipoRAM = "DDR2 FB-DIMM" }
    24 { $tipoRAM = "DDR3" }
    26 { $tipoRAM = "DDR4" }
    34 { $tipoRAM = "DDR5" }
    default {
        # Fallback MemoryType viejo
        $oldType = ($validRams | Select-Object -First 1).MemoryType
        switch ($oldType) {
            20 { $tipoRAM = "DDR" }
            21 { $tipoRAM = "DDR2" }
            22 { $tipoRAM = "DDR2 FB-DIMM" }
            24 { $tipoRAM = "DDR3" }
            26 { $tipoRAM = "DDR4" }
        }
    }
}
$report += "Tipo      : $tipoRAM"

# Velocidad
$speed = ($validRams | Where-Object { $_.Speed -gt 0 } | Select-Object -First 1).Speed
if ($speed) {
    $report += "Velocidad : $speed MHz"
} else {
    $report += "Velocidad : No detectada"
}

# Total
try {
    $totalGB = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)
} catch {
    $totalGB = [math]::Round((Get-WmiObject Win32_ComputerSystem).TotalPhysicalMemory / 1GB)
}
$report += "Total     : $totalGB GB"

# Slots en uso
$slots = @($validRams).Count
$report += "Slots en uso: $slots"

# Canal estimado
$canal = "No detectado"
if ($slots -eq 1) { $canal = "Single Channel (1 modulo)" }
elseif ($slots -eq 2) {
    $sizes = $validRams | ForEach-Object { $_.Capacity }
    if ($sizes[0] -eq $sizes[1]) {
        $canal = "Dual Channel probable (2 modulos iguales)"
    } else {
        $canal = "Single/Flex Channel posible (2 modulos distintos)"
    }
}
elseif ($slots -gt 2) { $canal = "Multi Channel posible ($slots modulos)" }
$report += "Canal     : $canal"
$report += ""

# Detalle de módulos
$report += "--- Detalle de modulos ---"
if ($slots -eq 0) {
    $report += "No se detectaron modulos"
} else {
    $i = 0
    foreach ($ram in $validRams) {
        $i++
        $manu = Clean-String $ram.Manufacturer
        $part = Clean-String $ram.PartNumber
        $size = [math]::Round($ram.Capacity / 1GB, 1)
        $spd  = if ($ram.Speed) { $ram.Speed } else { "?" }
        $report += "Modulo $i  : $manu  $part  ($size GB @ $spd MHz)"
    }
}
$report += ""

# ============================================================
# DISCOS Y CONTROLADORA (IDE / AHCI)
# ============================================================
$report += "[DISCO]"

try {
    $disks = Get-CimInstance Win32_DiskDrive -ErrorAction Stop
} catch {
    $disks = Get-WmiObject Win32_DiskDrive
}

$tieneIDE = $false
if ($disks) {
    foreach ($disk in $disks) {
        $model = Clean-String $disk.Model
        $iface = Clean-String $disk.InterfaceType
        $size  = [math]::Round($disk.Size / 1GB, 1)
        if ($iface -match "IDE") { $tieneIDE = $true }
        $report += "Modelo    : $model"
        $report += "Interfaz  : $iface"
        $report += "Tamanio   : $size GB"
        $report += ""
    }
} else {
    $report += "Modelo    : No detectado"
    $report += "Interfaz  : No detectada"
    $report += "Tamanio   : No detectado"
    $report += ""
}

$report += "--- Controladora de almacenamiento ---"
try {
    $ideCtrls = Get-CimInstance Win32_IDEController -ErrorAction Stop
} catch {
    $ideCtrls = Get-WmiObject Win32_IDEController
}

if ($ideCtrls) {
    foreach ($ctrl in $ideCtrls) {
        $ctrlName = Clean-String $ctrl.Name
        if ($ctrlName -match "IDE") { $tieneIDE = $true }
        $report += "Controladora: $ctrlName"
    }
} else {
    $report += "Controladora: No detectada"
}

try {
    $trimRaw = (fsutil behavior query DisableDeleteNotify) -join " "
    if ($trimRaw -match "=\s*0") {
        $report += "TRIM SSD  : Habilitado (0)"
    } elseif ($trimRaw -match "=\s*1") {
        $report += "TRIM SSD  : Deshabilitado (1)"
    } else {
        $report += "TRIM SSD  : Verificar manualmente"
    }
} catch {
    $report += "TRIM SSD  : No consultado"
}

if ($tieneIDE) {
    $report += ""
    $report += "ADVERTENCIA [IDE / AHCI]:"
    $report += "- Se detecto modo/interfaz IDE. Un SSD no debe quedar en modo IDE para uso normal."
    $report += "- Recepcion / Formateo / Cambio a SSD: entrar al BIOS y cambiar SATA a AHCI ANTES de instalar."
    $report += "- Si se clona un Windows ya instalado en IDE: preparar arranque seguro antes de pasar a AHCI para evitar pantallazo azul (INACCESSIBLE_BOOT_DEVICE)."
    $report += "- Respaldar datos importantes antes de modificar modos SATA o particiones."
}
$report += ""

# ============================================================
# MOTHERBOARD + SOCKET
# ============================================================
$report += "[MOTHERBOARD]"

try {
    $board = Get-CimInstance Win32_BaseBoard -ErrorAction Stop
} catch {
    $board = Get-WmiObject Win32_BaseBoard
}

if ($board) {
    $report += "Fabricante: $(Clean-String $board.Manufacturer)"
    $report += "Modelo    : $(Clean-String $board.Product)"
} else {
    $report += "Fabricante: No detectado"
    $report += "Modelo    : No detectado"
}

$socket = "No detectado"
if ($cpu -and $cpu.SocketDesignation) {
    $socket = Clean-String $cpu.SocketDesignation
}
$report += "Socket    : $socket"
$report += ""

# ============================================================
# BIOS
# ============================================================
$report += "[BIOS]"

try {
    $bios = Get-CimInstance Win32_BIOS -ErrorAction Stop
} catch {
    $bios = Get-WmiObject Win32_BIOS
}

if ($bios) {
    $report += "Fabricante: $(Clean-String $bios.Manufacturer)"
    $report += "Version   : $(Clean-String $bios.SMBIOSBIOSVersion)"
} else {
    $report += "Fabricante: No detectado"
    $report += "Version   : No detectada"
}
$report += ""

# ============================================================
# VIDEO
# ============================================================
$report += "[VIDEO]"

try {
    $gpu = Get-CimInstance Win32_VideoController -ErrorAction Stop | Select-Object -First 1
} catch {
    $gpu = Get-WmiObject Win32_VideoController | Select-Object -First 1
}

if ($gpu) {
    $report += "Modelo    : $(Clean-String $gpu.Name)"
    
    # AdapterRAM a veces viene negativo por overflow de 32 bits
    $vram = $gpu.AdapterRAM
    if ($vram -lt 0) {
        $vram = $vram -band 0xFFFFFFFF
    }
    $vramMB = [math]::Round($vram / 1MB)
    if ($vramMB -gt 0) {
        $report += "VRAM      : $vramMB MB"
    }
} else {
    $report += "Modelo    : No detectado"
}
$report += ""

# ============================================================
# Guardar y mostrar
# ============================================================
$report | Out-File -FilePath $outFile -Encoding utf8

Clear-Host
$report | ForEach-Object { Write-Host $_ }

Write-Host ""
Write-Host "==============================================" -ForegroundColor Green
Write-Host "  Reporte guardado en:" -ForegroundColor Green
Write-Host "  $outFile" -ForegroundColor Yellow
Write-Host "==============================================" -ForegroundColor Green
Write-Host ""
Write-Host "Presione Enter para salir..." -NoNewline
Read-Host | Out-Null
```[cite: 4]

---

### 2. Paso a paso en el BIOS de Narvaja (`ECS H81H3-M4`, BIOS AMI)

Como vas a hacer una **instalación limpia** con el nuevo SSD Patriot y sumar el HDD de almacenamiento en la **ECS H81H3-M4** (que cuenta con puertos SATA 6Gb/s y SATA 3Gb/s)[cite: 2], el orden más prolijo es:

1. **Conectar los discos:** Dejá conectado el **SSD Patriot** (preferentemente en un puerto SATA 6Gb/s para sistema) y el **HDD de 320 GB** para datos/almacenamiento, junto con el pendrive booteable con Windows.
2. **Entrar al BIOS:** Encendé el equipo y tocá repetidamente `Del` (o `Supr`) al arrancar para entrar al Setup AMI[cite: 2].
3. **Pasar SATA a AHCI:** Entrá en la sección de configuración avanzada / **SATA Configuration** y buscá el parámetro de modo SATA (**SATA Mode** / **SATA Mode Selection**). Cambialo de `IDE` / `IDE Mode` a **AHCI Mode**.
4. **Revisar arranque:** Verificá en el menú de arranque (o con `F7` para el menú de booteo rápido si lo muestra en pantalla) que el pendrive de instalación quede primero para arrancar el instalador.
5. **Guardar y salir:** Guardá los cambios (`Save & Exit`) y reiniciá.
6. **Instalar limpio:** Hacé la instalación en el SSD Patriot (asegurándote de seleccionar la unidad correcta al particionar/formatear) y, una vez adentro de Windows, corré de nuevo tu script de taller para confirmar que ya no figure en `IDE` y que `TRIM` esté habilitado.

Si querés, cuando arranques con el Patriot y la instalación limpia me contás cómo quedó el reporte y armamos el paso a paso de las apps para Narvaja.
