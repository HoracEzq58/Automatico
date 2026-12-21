@echo off
REM ============================================================
REM nombre archivo "SimilCPU-Z-Old-Machine.bat"
REM Autor: Grok - Version 6 - 21/12/2026 - Mejorado
REM DDR2 / DDR3 / DDR4 / DDR5 + Fabricante + Part Number
REM Compatible con Windows 7/8/10/11 y hardware viejo
REM ============================================================

if "%~1"=="RELAUNCHED" goto main
cmd /k "%~f0" RELAUNCHED
exit /b

:main
title Reporte de Hardware - Taller (v6)
setlocal EnableDelayedExpansion
chcp 1252 >nul

set "pcname=%COMPUTERNAME%"
set "outfile=%~dp0%pcname%.txt"
set "tmpfile=%TEMP%\SimilCPUZ_%RANDOM%.tmp"
set "psfile=%TEMP%\SimilCPUZ_%RANDOM%.ps1"

echo Generando reporte, aguarde...
echo.

>"!outfile!" echo ==============================================
>>"!outfile!" echo   REPORTE DE HARDWARE - TALLER  (v6)
>>"!outfile!" echo ==============================================
>>"!outfile!" echo Equipo  : %pcname%
>>"!outfile!" echo Usuario : %USERNAME%
>>"!outfile!" echo Fecha   : %date%   Hora: %time%
>>"!outfile!" echo ==============================================
>>"!outfile!" echo.

REM ============================================================
REM CPU
REM ============================================================
>>"!outfile!" echo [CPU]

REM --- Nombre ---
set "cpuName="
powershell -NoProfile -Command "try{$c=Get-CimInstance Win32_Processor -EA Stop|Select -First 1; $c.Name.Trim()}catch{try{(Get-WmiObject Win32_Processor|Select -First 1).Name.Trim()}catch{''}}" >"!tmpfile!" 2>nul
set /p cpuName=<"!tmpfile!"
if defined cpuName (
    for /f "tokens=* delims= " %%x in ("!cpuName!") do set "cpuName=%%x"
)
if not defined cpuName (
    for /f "tokens=2 delims==" %%a in ('wmic cpu get Name /format:value 2^>nul ^| findstr "="') do (
        set "v=%%a"
        for /f "tokens=* delims= " %%x in ("!v!") do set "cpuName=%%x"
    )
)
if defined cpuName (
    >>"!outfile!" echo Modelo    : !cpuName!
) else (
    >>"!outfile!" echo Modelo    : No detectado
)

REM --- Nucleos ---
set "cores="
powershell -NoProfile -Command "try{(Get-CimInstance Win32_Processor -EA Stop|Select -First 1).NumberOfCores}catch{try{(Get-WmiObject Win32_Processor|Select -First 1).NumberOfCores}catch{''}}" >"!tmpfile!" 2>nul
set /p cores=<"!tmpfile!"
if defined cores (
    for /f "tokens=* delims= " %%x in ("!cores!") do >>"!outfile!" echo Nucleos   : %%x
) else (
    for /f "tokens=2 delims==" %%a in ('wmic cpu get NumberOfCores /format:value 2^>nul ^| findstr "="') do (
        set "v=%%a"
        for /f "tokens=* delims= " %%x in ("!v!") do >>"!outfile!" echo Nucleos   : %%x
    )
)

REM --- Logicos ---
set "threads="
powershell -NoProfile -Command "try{(Get-CimInstance Win32_Processor -EA Stop|Select -First 1).NumberOfLogicalProcessors}catch{try{(Get-WmiObject Win32_Processor|Select -First 1).NumberOfLogicalProcessors}catch{''}}" >"!tmpfile!" 2>nul
set /p threads=<"!tmpfile!"
if defined threads (
    for /f "tokens=* delims= " %%x in ("!threads!") do >>"!outfile!" echo Logicos   : %%x
) else (
    for /f "tokens=2 delims==" %%a in ('wmic cpu get NumberOfLogicalProcessors /format:value 2^>nul ^| findstr "="') do (
        set "v=%%a"
        for /f "tokens=* delims= " %%x in ("!v!") do >>"!outfile!" echo Logicos   : %%x
    )
)

REM --- Velocidad ---
set "speed="
powershell -NoProfile -Command "try{(Get-CimInstance Win32_Processor -EA Stop|Select -First 1).MaxClockSpeed}catch{try{(Get-WmiObject Win32_Processor|Select -First 1).MaxClockSpeed}catch{''}}" >"!tmpfile!" 2>nul
set /p speed=<"!tmpfile!"
if defined speed (
    for /f "tokens=* delims= " %%x in ("!speed!") do >>"!outfile!" echo Velocidad : %%x MHz
) else (
    for /f "tokens=2 delims==" %%a in ('wmic cpu get MaxClockSpeed /format:value 2^>nul ^| findstr "="') do (
        set "v=%%a"
        for /f "tokens=* delims= " %%x in ("!v!") do >>"!outfile!" echo Velocidad : %%x MHz
    )
)
>>"!outfile!" echo.

REM ============================================================
REM MEMORIA RAM
REM ============================================================
>>"!outfile!" echo [MEMORIA RAM]
set "tipoRAM=Desconocido"

REM --- Detectar tipo (prioridad SMBIOSMemoryType) ---
powershell -NoProfile -Command "try{$r=Get-CimInstance Win32_PhysicalMemory -EA Stop|Select -Expand SMBIOSMemoryType -First 1; if($r){$r}else{''}}catch{try{$r=Get-WmiObject Win32_PhysicalMemory|Select -Expand SMBIOSMemoryType -First 1; if($r){$r}else{''}}catch{''}}" >"!tmpfile!" 2>nul
set /p rawType=<"!tmpfile!"
if defined rawType (
    for /f "tokens=* delims= " %%x in ("!rawType!") do set "rawType=%%x"
    if "!rawType!"=="19" set "tipoRAM=DDR2"
    if "!rawType!"=="20" set "tipoRAM=DDR2 FB-DIMM"
    if "!rawType!"=="24" set "tipoRAM=DDR3"
    if "!rawType!"=="26" set "tipoRAM=DDR4"
    if "!rawType!"=="34" set "tipoRAM=DDR5"
)

REM Fallback MemoryType (viejo)
if "!tipoRAM!"=="Desconocido" (
    powershell -NoProfile -Command "try{$r=Get-CimInstance Win32_PhysicalMemory -EA Stop|Select -Expand MemoryType -First 1; if($r){$r}else{''}}catch{try{$r=Get-WmiObject Win32_PhysicalMemory|Select -Expand MemoryType -First 1; if($r){$r}else{''}}catch{''}}" >"!tmpfile!" 2>nul
    set /p rawType=<"!tmpfile!"
    if defined rawType (
        for /f "tokens=* delims= " %%x in ("!rawType!") do set "rawType=%%x"
        if "!rawType!"=="20" set "tipoRAM=DDR"
        if "!rawType!"=="21" set "tipoRAM=DDR2"
        if "!rawType!"=="22" set "tipoRAM=DDR2 FB-DIMM"
        if "!rawType!"=="24" set "tipoRAM=DDR3"
        if "!rawType!"=="25" set "tipoRAM=FBD2"
        if "!rawType!"=="26" set "tipoRAM=DDR4"
    )
)

REM Ultimo recurso WMIC
if "!tipoRAM!"=="Desconocido" (
    for /f "tokens=2 delims==" %%a in ('wmic memorychip get SMBIOSMemoryType /format:value 2^>nul ^| findstr /R "=[0-9]"') do (
        set "v=%%a"
        for /f "tokens=* delims= " %%x in ("!v!") do (
            if "%%x"=="19" set "tipoRAM=DDR2"
            if "%%x"=="20" set "tipoRAM=DDR2 FB-DIMM"
            if "%%x"=="24" set "tipoRAM=DDR3"
            if "%%x"=="26" set "tipoRAM=DDR4"
            if "%%x"=="34" set "tipoRAM=DDR5"
        )
    )
)

>>"!outfile!" echo Tipo      : !tipoRAM!

REM --- Velocidad ---
set "ramSpeed="
powershell -NoProfile -Command "try{$s=(Get-CimInstance Win32_PhysicalMemory -EA Stop|Where-Object {$_.Speed -gt 0}|Select -First 1).Speed; if($s){$s}else{''}}catch{try{$s=(Get-WmiObject Win32_PhysicalMemory|Where-Object {$_.Speed -gt 0}|Select -First 1).Speed; if($s){$s}else{''}}catch{''}}" >"!tmpfile!" 2>nul
set /p ramSpeed=<"!tmpfile!"
if defined ramSpeed (
    for /f "tokens=* delims= " %%x in ("!ramSpeed!") do set "ramSpeed=%%x"
)
if not defined ramSpeed (
    for /f "tokens=2 delims==" %%a in ('wmic memorychip get Speed /format:value 2^>nul ^| findstr /R "=[0-9]"') do (
        if not defined ramSpeed (
            set "v=%%a"
            for /f "tokens=* delims= " %%x in ("!v!") do set "ramSpeed=%%x"
        )
    )
)
if defined ramSpeed (
    >>"!outfile!" echo Velocidad : !ramSpeed! MHz
) else (
    >>"!outfile!" echo Velocidad : No detectada
)

REM --- Total RAM ---
set "ramGB="
powershell -NoProfile -Command "try{[math]::Round((Get-CimInstance Win32_ComputerSystem -EA Stop).TotalPhysicalMemory/1GB)}catch{try{[math]::Round((Get-WmiObject Win32_ComputerSystem).TotalPhysicalMemory/1GB)}catch{''}}" >"!tmpfile!" 2>nul
set /p ramGB=<"!tmpfile!"
if defined ramGB (
    for /f "tokens=* delims= " %%x in ("!ramGB!") do >>"!outfile!" echo Total     : %%x GB
) else (
    >>"!outfile!" echo Total     : No detectado
)

REM --- Contar slots en uso (solo modulos con Capacity > 0) ---
set "slots=0"
powershell -NoProfile -Command "try{(Get-CimInstance Win32_PhysicalMemory -EA Stop|Where-Object {$_.Capacity -gt 0}).Count}catch{try{(Get-WmiObject Win32_PhysicalMemory|Where-Object {$_.Capacity -gt 0}).Count}catch{0}}" >"!tmpfile!" 2>nul
set /p slots=<"!tmpfile!"
if not defined slots set "slots=0"
for /f "tokens=* delims= " %%x in ("!slots!") do set "slots=%%x"
>>"!outfile!" echo Slots en uso: !slots!

REM --- Canal estimado ---
set "canal=No detectado"
if !slots! EQU 1 set "canal=Single Channel (1 modulo)"
if !slots! EQU 2 (
    set "tam1=" & set "tam2=" & set "count=0"
    for /f "tokens=*" %%a in ('powershell -NoProfile -Command "try{Get-CimInstance Win32_PhysicalMemory -EA Stop|Where-Object {$_.Capacity -gt 0}|ForEach-Object{$_.Capacity}}catch{Get-WmiObject Win32_PhysicalMemory|Where-Object {$_.Capacity -gt 0}|ForEach-Object{$_.Capacity}}" 2^>nul') do (
        set /a count+=1
        if !count! EQU 1 set "tam1=%%a"
        if !count! EQU 2 set "tam2=%%a"
    )
    if defined tam1 if defined tam2 (
        if "!tam1!"=="!tam2!" (set "canal=Dual Channel probable (2 modulos iguales)") else (set "canal=Single/Flex Channel posible (2 modulos distintos)")
    ) else (
        set "canal=Dual Channel posible (2 modulos)"
    )
)
if !slots! GTR 2 set "canal=Multi Channel posible (!slots! modulos)"
>>"!outfile!" echo Canal     : !canal!
>>"!outfile!" echo.

REM ============================================================
REM DETALLE DE MODULOS
REM ============================================================
>>"!outfile!" echo --- Detalle de modulos ---

powershell -NoProfile -Command ^
"try{$m=Get-CimInstance Win32_PhysicalMemory -EA Stop}catch{$m=Get-WmiObject Win32_PhysicalMemory}; ^
$i=0; foreach($x in $m){ if($x.Capacity -gt 0){ $i++; ^
$manu=($x.Manufacturer -replace '^\s+|\s+$','' -replace '^0+$',''); ^
$part=($x.PartNumber -replace '^\s+|\s+$',''); ^
if(-not $manu -or $manu -eq ''){$manu='?'}; ^
if(-not $part -or $part -eq ''){$part='?'}; ^
$size=[math]::Round($x.Capacity/1GB,1); ^
$spd=if($x.Speed){$x.Speed}else{'?'}; ^
Write-Output ('Modulo ' + $i + '  : ' + $manu + '  ' + $part + '  (' + $size + ' GB @ ' + $spd + ' MHz)') } }" >"!tmpfile!" 2>nul

set "modulosOK=0"
for /f "usebackq delims=" %%L in ("!tmpfile!") do (
    if not "%%L"=="" (
        set /a modulosOK+=1
        >>"!outfile!" echo %%L
    )
)
if !modulosOK! EQU 0 (
    >>"!outfile!" echo No se pudo obtener detalle de modulos
)
>>"!outfile!" echo.

REM ============================================================
REM DISCO
REM ============================================================
>>"!outfile!" echo [DISCO]

powershell -NoProfile -Command ^
"try{$d=Get-CimInstance Win32_DiskDrive -EA Stop}catch{$d=Get-WmiObject Win32_DiskDrive}; ^
foreach($x in $d){ ^
$model=($x.Model -replace '^\s+|\s+$',''); ^
$iface=($x.InterfaceType -replace '^\s+|\s+$',''); ^
$size=[math]::Round($x.Size/1GB,1); ^
if(-not $model){$model='?'}; if(-not $iface){$iface='?'}; ^
Write-Output ('Modelo    : ' + $model); ^
Write-Output ('Interfaz  : ' + $iface); ^
Write-Output ('Tamanio   : ' + $size + ' GB'); ^
Write-Output ('') }" >"!tmpfile!" 2>nul

set "diskOK=0"
for /f "usebackq delims=" %%L in ("!tmpfile!") do (
    if not "%%L"=="" (
        set /a diskOK+=1
        >>"!outfile!" echo %%L
    )
)
if !diskOK! EQU 0 (
    >>"!outfile!" echo Modelo    : No detectado
    >>"!outfile!" echo Interfaz  : No detectada
    >>"!outfile!" echo Tamanio   : No detectado
    >>"!outfile!" echo.
)
>>"!outfile!" echo.

REM ============================================================
REM MOTHERBOARD + SOCKET
REM ============================================================
>>"!outfile!" echo [MOTHERBOARD]

set "mfr="
powershell -NoProfile -Command "try{(Get-CimInstance Win32_BaseBoard -EA Stop).Manufacturer.Trim()}catch{try{(Get-WmiObject Win32_BaseBoard).Manufacturer.Trim()}catch{''}}" >"!tmpfile!" 2>nul
set /p mfr=<"!tmpfile!"
if defined mfr (
    for /f "tokens=* delims= " %%x in ("!mfr!") do >>"!outfile!" echo Fabricante: %%x
) else (
    for /f "tokens=2 delims==" %%a in ('wmic baseboard get Manufacturer /format:value 2^>nul ^| findstr "="') do (
        set "v=%%a"
        for /f "tokens=* delims= " %%x in ("!v!") do >>"!outfile!" echo Fabricante: %%x
    )
)

set "prod="
powershell -NoProfile -Command "try{(Get-CimInstance Win32_BaseBoard -EA Stop).Product.Trim()}catch{try{(Get-WmiObject Win32_BaseBoard).Product.Trim()}catch{''}}" >"!tmpfile!" 2>nul
set /p prod=<"!tmpfile!"
if defined prod (
    for /f "tokens=* delims= " %%x in ("!prod!") do >>"!outfile!" echo Modelo    : %%x
) else (
    for /f "tokens=2 delims==" %%a in ('wmic baseboard get Product /format:value 2^>nul ^| findstr "="') do (
        set "v=%%a"
        for /f "tokens=* delims= " %%x in ("!v!") do >>"!outfile!" echo Modelo    : %%x
    )
)

set "socket=No detectado"
powershell -NoProfile -Command "try{(Get-CimInstance Win32_Processor -EA Stop|Select -First 1).SocketDesignation.Trim()}catch{try{(Get-WmiObject Win32_Processor|Select -First 1).SocketDesignation.Trim()}catch{''}}" >"!tmpfile!" 2>nul
set /p socket=<"!tmpfile!"
if defined socket (
    for /f "tokens=* delims= " %%x in ("!socket!") do set "socket=%%x"
)
if "!socket!"=="" set "socket=No detectado"
>>"!outfile!" echo Socket    : !socket!
>>"!outfile!" echo.

REM ============================================================
REM BIOS
REM ============================================================
>>"!outfile!" echo [BIOS]

set "biosMfr="
powershell -NoProfile -Command "try{(Get-CimInstance Win32_BIOS -EA Stop).Manufacturer.Trim()}catch{try{(Get-WmiObject Win32_BIOS).Manufacturer.Trim()}catch{''}}" >"!tmpfile!" 2>nul
set /p biosMfr=<"!tmpfile!"
if defined biosMfr (
    for /f "tokens=* delims= " %%x in ("!biosMfr!") do >>"!outfile!" echo Fabricante: %%x
) else (
    for /f "tokens=2 delims==" %%a in ('wmic bios get Manufacturer /format:value 2^>nul ^| findstr "="') do (
        set "v=%%a"
        for /f "tokens=* delims= " %%x in ("!v!") do >>"!outfile!" echo Fabricante: %%x
    )
)

set "biosVer="
powershell -NoProfile -Command "try{(Get-CimInstance Win32_BIOS -EA Stop).SMBIOSBIOSVersion.Trim()}catch{try{(Get-WmiObject Win32_BIOS).SMBIOSBIOSVersion.Trim()}catch{''}}" >"!tmpfile!" 2>nul
set /p biosVer=<"!tmpfile!"
if defined biosVer (
    for /f "tokens=* delims= " %%x in ("!biosVer!") do >>"!outfile!" echo Version   : %%x
) else (
    for /f "tokens=2 delims==" %%a in ('wmic bios get SMBIOSBIOSVersion /format:value 2^>nul ^| findstr "="') do (
        set "v=%%a"
        for /f "tokens=* delims= " %%x in ("!v!") do >>"!outfile!" echo Version   : %%x
    )
)
>>"!outfile!" echo.

REM ============================================================
REM VIDEO
REM ============================================================
>>"!outfile!" echo [VIDEO]

powershell -NoProfile -Command ^
"try{$v=Get-CimInstance Win32_VideoController -EA Stop|Select -First 1}catch{$v=Get-WmiObject Win32_VideoController|Select -First 1}; ^
if($v){ $name=($v.Name -replace '^\s+|\s+$',''); ^
$vram=[math]::Round($v.AdapterRAM/1MB); ^
if($vram -lt 0){$vram=[math]::Round(($v.AdapterRAM -band 0xFFFFFFFF)/1MB)}; ^
Write-Output ('Modelo    : ' + $name); ^
if($vram -gt 0){Write-Output ('VRAM      : ' + $vram + ' MB')} }" >"!tmpfile!" 2>nul

set "videoOK=0"
for /f "usebackq delims=" %%L in ("!tmpfile!") do (
    if not "%%L"=="" (
        set /a videoOK+=1
        >>"!outfile!" echo %%L
    )
)
if !videoOK! EQU 0 (
    >>"!outfile!" echo Modelo    : No detectado
)
>>"!outfile!" echo.

REM ============================================================
REM FIN
REM ============================================================
del /q "!tmpfile!" >nul 2>&1
del /q "!psfile!" >nul 2>&1
cls
type "!outfile!"
echo.
echo ==============================================
echo  Reporte guardado en:
echo  !outfile!
echo ==============================================
echo.
echo Presione cualquier tecla para salir...
pause >nul

endlocal
exit /b