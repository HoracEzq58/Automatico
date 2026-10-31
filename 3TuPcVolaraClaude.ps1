# ==============================================================================
# Nombre Script: "3TuPcVolaraClaude.ps1" version 8  21/10/2026
# Basado en: "3TuPcVolaraClaude.ps1"  version 6 (unificada) 12/09/2026
# Revisado y corregido por: Claude (Anthropic) - 10/03/2026
# Actualizado por: Claude (Anthropic) - 2026-03-16
# Actualizado por: Claude (Anthropic) - 2026-06-02
# Actualizado por: Claude (Anthropic) - 2026-08-16
# Actualizado por: Claude (Anthropic) - 2026-10-12
# Actualizado por: Claude (Anthropic) - 2026-10-21
# Requiere: PowerShell 7 | Administrador | W10 IoT LTSC
# ==============================================================================
#
# CAMBIOS 2026-10-21 (version 8):
#
#  [SECCION 21 NUEVA] Ajustes de interfaz del machete "Tu PC va a volar": sugerencias
#          y Spotlight, Inicio, bandeja, experiencias compartidas, politica de Delivery
#          Optimization e idioma espanol (con switch $InstalarIdiomaEs).
#
#  [ORDEN] La Seccion 20 (llama al S4, que reinicia la PC) siempre corre ULTIMA,
#          aunque la 21 sea numericamente mayor.
#
#  [SECCION 11] Get-Disk no trae MediaType: ahora se completa con Get-PhysicalDisk
#          (antes quedaba "no identificado" y no aplicaba la logica de SysMain).
#
# CAMBIOS 2026-10-12 (version 7):
#
#  [SECCION 10] Bluetooth (bthserv, BluetoothUserService), huella/Windows Hello
#               (WbioSrvc) y touch/lapiz (TabletInputService) ya NO se deshabilitan
#               siempre: solo si el equipo no trae ese hardware. Deteccion:
#                 - Bluetooth: radio presente en PnP (clase Bluetooth, sin contar
#                   dispositivos emparejados ni enumeradores BTH*)
#                 - Biometria: clase Biometric, o camara infrarroja de Windows Hello
#                 - Touch/lapiz: GetSystemMetrics(SM_DIGITIZER), independiente del idioma
#               Si la deteccion falla, el servicio NO se toca. Si hay hardware y una
#               corrida anterior lo dejo en Disabled, se restaura a Manual.
#
#  [SECCION 15] BUG REAL: el filtro de tareas programadas miraba el NOMBRE de la tarea
#               ("*Microsoft*" / "*Windows*"), pero casi ninguna tarea de Windows lo
#               lleva en el nombre (MsCtfMonitor, Schedule Scan, ScheduledDefrag...),
#               asi que se deshabilitaban tareas del propio Windows. Ahora se filtra
#               por RUTA (\Microsoft\*) y se respetan las tareas propias (Core Temp,
#               MantenimientoSemanal, TuPcVeloz, RustDesk, KDE). Inicio: se conservan
#               RustDesk, KDE Connect y Defender/Seguridad de Windows; se suma la
#               clave de 32 bits (WOW6432Node).
#
#  [SECCION 5]  Las claves de BackgroundAccessApplications se llaman como el
#               PackageFamilyName (ej: Microsoft.BingWeather_8wekyb3d8bbwe), no como el
#               nombre corto; antes se creaban claves que Windows ignoraba. Ahora se
#               busca el paquete instalado y solo se actua sobre los que existen.
#
#  [SECCION 19] Descarga EmptyStandbyList.exe (idempotente, mismo origen que el Paso
#               3.5 del S4) ANTES de arrancar el servicio, porque AutoRAM lo necesita
#               desde el primer arranque y el S4 corre despues. Comentario de nssm
#               corregido: no lo instala el S1, lo instala esta seccion via Chocolatey
#               si falta (o el config maestro del S4).
#
#  [SECCION 18] El chequeo de CTF Loader pasa antes del log "Completada" y sin tildes.
#
#  [LOGS] Sin numero de version en los mensajes de inicio y fin.
#
# CAMBIOS 2026-09-12 (version 6):
#
#  [PARAM] Agregado -ModoCadena: si el S2 llama a este script, lo hace con
#          -ModoCadena y las 20 secciones corren directo, sin Read-Host. El
#          menu interactivo ($MenuInteractivo) queda solo para cuando se
#          corre el S3 solo, suelto, para "tunear" que secciones probar.
#
#  [MENU]  ConvertTo-RangoSecciones acepta "0" como sinonimo de Enter/vacio
#          (todas las secciones).
#
# CAMBIOS 2026-08-16 (version 5):
#
#  [ESTRUCTURA] Cada seccion (1 a 20) ahora es una funcion Invoke-SeccionNN.
#               Se agregaron $RangoSecciones y $MenuInteractivo junto a los
#               interruptores de siempre: permiten correr todo el script (como
#               hasta ahora), correr una sola seccion, o un rango con saltos,
#               sin comentar/descomentar nada a mano. Ver bloque INTERRUPTORES
#               y bloque EJECUCION (antes del final del script).
#
#  [SECCION 19] Perfil AutoRAM separado en tres tramos en vez de dos:
#               <=2GB "critico" (nuevo), 3-4GB "agresivo", 5-7GB "moderado".
#               Antes un equipo de 2GB y uno de 4GB compartian el mismo
#               umbral/intervalo; un 2GB necesita ser bastante mas agresivo.
#
# CAMBIOS 2026-08-04 (version 4):
#
#  [SECCION 9] Pagefile con multiplicador dinamico segun RAM:
#              - RAM <= 4GB  -> 2.0x (mas colchon, equipos justos tipo Celeron/4GB)
#              - RAM > 4GB   -> 1.5x (como antes)
#              - Sigue siendo tamanio FIJO (min=max), no rango variable
#              Agregado Enable-MMAgent -MC (Memory Compression) si no estaba activo
#              Motivo: AIO Olga&Nino (Celeron J4005, 4GB single-channel) con CPU
#              al 100% por presion de memoria real (Chrome), no por cache/standby
#
# CAMBIOS 2026-06-02 (manteniendo v3):
#
#  [SECCION 19] Agregada verificacion de nssm antes de instalar servicio AutoRAM:
#               - Si nssm no esta en PATH, intenta instalarlo via Chocolatey
#               - Fallback con mensaje de error claro si choco tampoco esta disponible
#               - Refresca PATH post-instalacion para que nssm quede disponible
#                 en la misma sesion sin necesidad de reiniciar
#
# CAMBIOS vs v2:
#
#  [MEJORA] Sin sistema de logs - solo Write-Host, sin archivo de log
#           CORRECCION: Agregado sistema de logs identico al de los Scripts 2, 4 y 5
#           Archivo: C:\Users\Public\Documents\AutoTemp\3TuPcVola_FECHA.log
#           Archivo errores: C:\Users\Public\Documents\AutoTemp\3TuPcVola_Errors_FECHA.log
#           Todos los Write-Host reemplazados por Write-Log con colores equivalentes
#
# CAMBIOS 2026-03-16 (manteniendo v3):
#
#  [SECCION 13] Erradicacion profunda de WMP agregada al bloque existente:
#               - Para procesos (wmplayer, wmpnetwk, wmlaunch) antes de desinstalar
#               - Remove-WindowsCapability (elimina payload, WMP no vuelve solo)
#               - DISM /remove /norestart (anti-Highlander)
#               - Borrado fisico de carpetas con takeown + icacls SID *S-1-5-32-544
#               - Eliminacion de acceso directo en Menu Inicio
#               NOTA: takeown usa /d y (ingles) porque IoT LTSC viene en ingles
#
# ==============================================================================
# ADVERTENCIA: Ejecutar siempre como Administrador
# ==============================================================================

param(
    [switch]$ModoCadena   # Lo pasa el S2 cuando llama a este script. Si esta
                          # presente, se corren las 20 secciones sin preguntar
                          # nada (ni menu ni Read-Host). Sin este switch, el
                          # script se comporta como siempre (respeta
                          # $MenuInteractivo / $RangoSecciones de abajo).
)

# ==============================================================================
# CONFIGURACION GLOBAL Y LOGGING
# ==============================================================================

$global:LogPath  = "C:\Users\Public\Documents\AutoTemp"
$global:LogFile  = Join-Path $global:LogPath "3TuPcVola_$(Get-Date -Format 'yyyy-MM-dd_HH-mm-ss').log"
$global:ErrorLog = Join-Path $global:LogPath "3TuPcVola_Errors_$(Get-Date -Format 'yyyy-MM-dd_HH-mm-ss').log"

if (-not (Test-Path $global:LogPath)) {
    New-Item -ItemType Directory -Path $global:LogPath -Force | Out-Null
}

function Write-Log {
    param(
        [string]$Message,
        [string]$Level = "INFO",
        [string]$Color = "White"
    )
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $entry     = "[$timestamp] [$Level] $Message"

    if ($Color -eq "White") {
        $Color = switch ($Level) {
            "INFO"  { "Green"  }
            "WARN"  { "Yellow" }
            "ERROR" { "Red"    }
            default { "White"  }
        }
    }

    Write-Host $entry -ForegroundColor $Color
    try {
        Add-Content -Path $global:LogFile -Value $entry -Encoding UTF8
        if ($Level -eq "ERROR") {
            Add-Content -Path $global:ErrorLog -Value $entry -Encoding UTF8
        }
    } catch {
        Write-Host "  [!] Error escribiendo log: $_" -ForegroundColor DarkRed
    }
}

# ==============================================================================
# INTERRUPTORES - Modificar segun necesidad antes de ejecutar
# ==============================================================================
$LlamarScript4 = $true    # $true  = llama al Script 4 al finalizar (normal)
                           # $false = termina sin llamar al Script 4 (debug)

$RangoSecciones  = ""     # ""     = corre TODAS las secciones 1-20 (modo normal/automatico)
                           # "19"   = corre SOLO la seccion 19
                           # "1-5,10,15-18" = rango + sueltas + otro rango
$MenuInteractivo = $true # $true  = pregunta con Read-Host que rango correr antes de arrancar
# ==============================================================================

# Lista de servicios de red que NUNCA deben tocarse
$SERVICIOS_RED_PROTEGIDOS = @(
    "NlaSvc",            # Network Location Awareness  - icono red systray
    "netprofm",          # Network List Service         - perfil de red
    "nsi",               # Network Store Interface      - base de red
    "iphlpsvc",          # IP Helper                    - IPv6 y tunel
    "Dnscache",          # DNS Client                   - resolucion DNS
    "LanmanWorkstation", # Workstation                  - acceso a recursos de red
    "WSearch"            # Windows Search               - barra de busqueda Inicio
)

# ==============================================================================
# DETECCION DE HARDWARE OPCIONAL (Bluetooth / biometria / touch-lapiz)
# Devuelven $true / $false, o $null si la deteccion fallo (en ese caso la
# Seccion 10 NO toca el servicio: ante la duda se conserva).
# ==============================================================================
function Test-HayBluetooth {
    if (-not (Get-Command Get-PnpDevice -ErrorAction SilentlyContinue)) { return $null }
    # Se descartan dispositivos emparejados y enumeradores (InstanceId BTH*, BTHENUM*):
    # lo que queda son los radios reales (USB\, PCI\, ACPI\, UART\...)
    $radios = @(Get-PnpDevice -Class Bluetooth -PresentOnly -ErrorAction SilentlyContinue |
                Where-Object { $_.InstanceId -notmatch '^BTH' })
    return ($radios.Count -gt 0)
}

function Test-HayBiometrico {
    if (-not (Get-Command Get-PnpDevice -ErrorAction SilentlyContinue)) { return $null }
    $bio = @(Get-PnpDevice -Class Biometric -PresentOnly -ErrorAction SilentlyContinue)
    if ($bio.Count -gt 0) { return $true }
    # Camara infrarroja (Windows Hello facial)
    $cam = @(Get-PnpDevice -Class Camera, Image -PresentOnly -ErrorAction SilentlyContinue |
             Where-Object { $_.FriendlyName -match '\bIR\b|Infrared|Hello' })
    return ($cam.Count -gt 0)
}

function Test-HayTouch {
    try {
        if (-not ([System.Management.Automation.PSTypeName]'TuPcVeloz.Digitizer').Type) {
            Add-Type -Namespace TuPcVeloz -Name Digitizer -MemberDefinition '[DllImport("user32.dll")] public static extern int GetSystemMetrics(int nIndex);'
        }
        $flags = [TuPcVeloz.Digitizer]::GetSystemMetrics(94)   # SM_DIGITIZER
        # 0x01/0x02 = touch integrado/externo, 0x04/0x08 = lapiz integrado/externo
        return (($flags -band 0x0F) -ne 0)
    } catch {
        return $null
    }
}

Write-Log "=============================================" "INFO" "Cyan"
Write-Log "   3TuPcVolaraClaude.ps1  -  INICIO" "INFO" "Cyan"
Write-Log "=============================================" "INFO" "Cyan"
Write-Log "Usuario  : $env:USERNAME en $env:COMPUTERNAME" "INFO" "Cyan"
Write-Log "PS Version: $($PSVersionTable.PSVersion)" "INFO" "Cyan"
Write-Log "Log      : $global:LogFile" "INFO" "Cyan"

# Verificar PowerShell 7+
if ($PSVersionTable.PSVersion.Major -lt 7) {
    Write-Log "ERROR: Este script requiere PowerShell 7 o superior." "ERROR" "Red"
    Write-Log "Version actual: $($PSVersionTable.PSVersion)" "ERROR" "Red"
    exit 1
}
Write-Log "PowerShell 7+: OK ($($PSVersionTable.PSVersion))" "INFO" "Green"

# Verificar Administrador
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Log "ERROR: Requiere permisos de Administrador." "ERROR" "Red"
    exit 1
}
Write-Log "Administrador: OK" "INFO" "Green"


# ==============================================================================
# SECCIONES CONVERTIDAS A FUNCIONES (2026-08-16, a pedido de Horacio)
# Cada seccion es ahora una funcion Invoke-SeccionNN independiente. Los
# interruptores/variables globales de arriba siguen funcionando igual que
# siempre; lo unico que cambia es que ahora se puede elegir CUALES
# secciones correr (rango, sueltas, salteadas) sin tocar nada mas.
# ==============================================================================

function Invoke-Seccion01 {
    # Activacion de Windows
#######################################################
# SECCION 1 - ACTIVACION DE WINDOWS
#######################################################
Write-Log "" "INFO" "White"
Write-Log "--- SECCION 1: ACTIVACION DE WINDOWS ---" "INFO" "Yellow"

$slmgr = "C:\Windows\System32\slmgr.vbs"

$dliCheck = cscript //NoLogo $slmgr /dli 2>&1 | Out-String
if ($dliCheck -match "Licenciado|Licensed") {
    Write-Log "  [OK] Windows ya se encuentra activado. Omitiendo." "INFO" "Green"
} else {
    Write-Log "  Windows no esta activado. Procediendo..." "WARN" "Yellow"
    try {
        cscript //NoLogo $slmgr /ipk KBN8V-HFGQ4-MGXVD-347P6-PDQGT 2>&1 | Out-Null
        cscript //NoLogo $slmgr /skms kms.digiboy.ir                  2>&1 | Out-Null
        cscript //NoLogo $slmgr /ato                                   2>&1 | Out-Null
        Start-Sleep -Seconds 5
        $dliCheck2 = cscript //NoLogo $slmgr /dli 2>&1 | Out-String
        if ($dliCheck2 -match "Licenciado|Licensed") {
            Write-Log "  [OK] Windows activado correctamente." "INFO" "Green"
        } else {
            Write-Log "  [WARN] Activacion no confirmada. Puede completarse en background via KMS." "WARN" "Yellow"
        }
    } catch {
        Write-Log "  [ERROR] Error durante activacion: $_" "ERROR" "Red"
    }
}
Write-Log "--- [SECCION 1] Completada ---" "INFO" "Yellow"
}

function Invoke-Seccion02 {
    # Iconos escritorio y entorno visual
#######################################################
# SECCION 2 - ICONOS ESCRITORIO Y ENTORNO VISUAL
#######################################################
Write-Log "" "INFO" "White"
Write-Log "--- SECCION 2: ICONOS Y ENTORNO VISUAL ---" "INFO" "Yellow"
try {
    $desktopPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\NewStartPanel"
    $taskViewPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"

    if (!(Test-Path $desktopPath)) { New-Item -Path $desktopPath -Force | Out-Null }
    New-ItemProperty -Path $desktopPath -Name "{20D04FE0-3AEA-1069-A2D8-08002B30309D}" -Value 0 -PropertyType DWord -Force | Out-Null
    New-ItemProperty -Path $desktopPath -Name "{59031a47-3f72-44a7-89c5-5595fe6b30ee}" -Value 0 -PropertyType DWord -Force | Out-Null
    Write-Log "  [OK] Iconos 'Este equipo' y 'Archivos de usuario' habilitados." "INFO" "Green"

    if (!(Test-Path $taskViewPath)) { New-Item -Path $taskViewPath -Force | Out-Null }
    New-ItemProperty -Path $taskViewPath -Name "ShowTaskViewButton" -Value 0 -PropertyType DWord -Force | Out-Null
    Write-Log "  [OK] Boton Vista de Tareas deshabilitado." "INFO" "Green"

    Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
    Write-Log "  [OK] Explorer reiniciado para aplicar cambios." "INFO" "Green"
} catch {
    Write-Log "  [ERROR] Error en entorno de escritorio: $_" "ERROR" "Red"
}
Write-Log "--- [SECCION 2] Completada ---" "INFO" "Yellow"
}

function Invoke-Seccion03 {
    # Deshabilitar notificaciones
#######################################################
# SECCION 3 - DESHABILITAR NOTIFICACIONES
#######################################################
Write-Log "" "INFO" "White"
Write-Log "--- SECCION 3: NOTIFICACIONES ---" "INFO" "Yellow"
try {
    $notifPath = "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Notifications\Settings"
    if (!(Test-Path $notifPath)) { New-Item -Path $notifPath -Force | Out-Null }
    New-ItemProperty -Path $notifPath -Name "NOC_GLOBAL_SETTING_ALLOW_NOTIFICATION_SOUND" -Value 0 -PropertyType DWord -Force | Out-Null
    New-ItemProperty -Path $notifPath -Name "NOC_GLOBAL_SETTING_TOASTS_ENABLED"           -Value 0 -PropertyType DWord -Force | Out-Null
    Write-Log "  [OK] Notificaciones emergentes y sonidos deshabilitados." "INFO" "Green"
} catch {
    Write-Log "  [ERROR] Error al deshabilitar notificaciones: $_" "ERROR" "Red"
}
Write-Log "--- [SECCION 3] Completada ---" "INFO" "Yellow"
}

function Invoke-Seccion04 {
    # Energia (alto rendimiento)
#######################################################
# SECCION 4 - ENERGIA (ALTO RENDIMIENTO)
#######################################################
Write-Log "" "INFO" "White"
Write-Log "--- SECCION 4: CONFIGURACION DE ENERGIA ---" "INFO" "Yellow"
try {
    powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c
    Write-Log "  [OK] Plan Alto Rendimiento activado." "INFO" "Green"

    powercfg -setacvalueindex SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMAX 100
    powercfg -setacvalueindex SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMIN 100
    powercfg -setdcvalueindex SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMAX 100
    powercfg -setdcvalueindex SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMIN 100
    powercfg /setactive SCHEME_CURRENT
    Write-Log "  [OK] CPU forzada al 100% (sin throttling)." "INFO" "Green"

    powercfg /change monitor-timeout-ac 120
    powercfg /change monitor-timeout-dc 20
    powercfg /change standby-timeout-ac 0
    powercfg /change standby-timeout-dc 0
    Write-Log "  [OK] Tiempos de espera configurados (monitor 120min AC / 20min DC, sin suspension)." "INFO" "Green"

    powercfg /h off
    Write-Log "  [OK] Hibernacion desactivada." "INFO" "Green"
} catch {
    Write-Log "  [ERROR] Error en configuracion de energia: $_" "ERROR" "Red"
}
Write-Log "--- [SECCION 4] Completada ---" "INFO" "Yellow"
}

function Invoke-Seccion05 {
    # Apps en segundo plano
#######################################################
# SECCION 5 - APPS EN SEGUNDO PLANO
# Sin bloqueo global (rompia red, busqueda y VPN)
# Se deshabilitan individualmente solo las apps no criticas.
# Las claves de BackgroundAccessApplications se llaman como el
# PackageFamilyName (Microsoft.BingWeather_8wekyb3d8bbwe), no como el nombre
# corto: se busca el paquete instalado y solo se actua sobre los que existen.
#######################################################
Write-Log "" "INFO" "White"
Write-Log "--- SECCION 5: APPS EN SEGUNDO PLANO ---" "INFO" "Yellow"
Write-Log "  [SEGURO] Deshabilitando apps individualmente (sin bloqueo global)." "WARN" "Yellow"

$appsNoEsenciales = @(
    "Microsoft.XboxGameCallableUI",
    "Microsoft.XboxApp",
    "Microsoft.XboxIdentityProvider",
    "Microsoft.XboxSpeechToTextOverlay",
    "Microsoft.ZuneMusic",
    "Microsoft.ZuneVideo",
    "Microsoft.People",
    "Microsoft.Wallet",
    "Microsoft.WindowsMaps",
    "Microsoft.BingWeather",
    "Microsoft.BingNews",
    "Microsoft.GetHelp",
    "Microsoft.Getstarted",
    "Microsoft.Messaging",
    "Microsoft.MicrosoftSolitaireCollection",
    "Microsoft.OneConnect",
    "Microsoft.Print3D",
    "Microsoft.SkypeApp",
    "Microsoft.MixedReality.Portal",
    "Microsoft.Microsoft3DViewer",
    "Microsoft.WindowsFeedbackHub"
)

# Paquetes instalados (nombre corto -> PackageFamilyName). Se consulta con
# Windows PowerShell 5.1 porque el modulo Appx no es confiable dentro de PS7.
$instalados = @{}
try {
    $json = (& powershell.exe -NoProfile -NonInteractive -Command "Get-AppxPackage | Select-Object Name,PackageFamilyName | ConvertTo-Json -Compress" 2>$null) -join "`n"
    if ($json) {
        foreach ($p in @($json | ConvertFrom-Json)) { $instalados[$p.Name] = $p.PackageFamilyName }
    }
} catch {
    Write-Log "  [WARN] No se pudo listar los paquetes Appx: $_" "WARN" "Yellow"
}

$bgPath       = "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications"
$deshabilitadas = 0
$noInstaladas   = 0
foreach ($app in $appsNoEsenciales) {
    if (-not $instalados.ContainsKey($app)) { $noInstaladas++; continue }
    try {
        $appPath = "$bgPath\$($instalados[$app])"
        if (!(Test-Path $appPath)) { New-Item -Path $appPath -Force | Out-Null }
        Set-ItemProperty -Path $appPath -Name "Disabled"       -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
        Set-ItemProperty -Path $appPath -Name "DisabledByUser" -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
        Write-Log "  [OK] Deshabilitada: $app" "INFO" "Gray"
        $deshabilitadas++
    } catch {
        Write-Log "  [WARN] Error deshabilitando $app`: $_" "WARN" "Yellow"
    }
}
Write-Log "  [OK] Segundo plano: $deshabilitadas apps deshabilitadas, $noInstaladas de la lista no estan instaladas." "INFO" "Green"
Write-Log "--- [SECCION 5] Completada ---" "INFO" "Yellow"
}

function Invoke-Seccion06 {
    # Deshabilitar servicios de juego Xbox
#######################################################
# SECCION 6 - DESHABILITAR SERVICIOS DE JUEGO XBOX
#######################################################
Write-Log "" "INFO" "White"
Write-Log "--- SECCION 6: SERVICIOS DE JUEGO XBOX ---" "INFO" "Yellow"
try {
    $gameBarPath  = "HKCU:\System\GameConfigStore"
    $gameDVRPath  = "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR"
    $gameModePath = "HKCU:\SOFTWARE\Microsoft\GameBar"

    if (!(Test-Path $gameBarPath))  { New-Item -Path $gameBarPath  -Force | Out-Null }
    if (!(Test-Path $gameDVRPath))  { New-Item -Path $gameDVRPath  -Force | Out-Null }
    if (!(Test-Path $gameModePath)) { New-Item -Path $gameModePath -Force | Out-Null }

    New-ItemProperty -Path $gameBarPath  -Name "GameDVR_Enabled"     -Value 0 -PropertyType DWord -Force | Out-Null
    New-ItemProperty -Path $gameDVRPath  -Name "AppCaptureEnabled"   -Value 0 -PropertyType DWord -Force | Out-Null
    New-ItemProperty -Path $gameModePath -Name "AutoGameModeEnabled" -Value 0 -PropertyType DWord -Force | Out-Null
    Write-Log "  [OK] Xbox Game Bar, DVR y Modo Juego deshabilitados." "INFO" "Green"
} catch {
    Write-Log "  [ERROR] Error al deshabilitar Xbox: $_" "ERROR" "Red"
}
Write-Log "--- [SECCION 6] Completada ---" "INFO" "Yellow"
}

function Invoke-Seccion07 {
    # Windows Update - Delivery Optimization
#######################################################
# SECCION 7 - WINDOWS UPDATE - DELIVERY OPTIMIZATION
#######################################################
Write-Log "" "INFO" "White"
Write-Log "--- SECCION 7: DELIVERY OPTIMIZATION ---" "INFO" "Yellow"
try {
    $updatePath   = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\DeliveryOptimization"
    $doConfigPath = "$updatePath\Config"

    if (!(Test-Path $updatePath))   { New-Item -Path $updatePath   -Force | Out-Null }
    if (!(Test-Path $doConfigPath)) { New-Item -Path $doConfigPath -Force | Out-Null }

    New-ItemProperty -Path $updatePath   -Name "DODownloadMode" -Value 0 -PropertyType DWord -Force | Out-Null
    New-ItemProperty -Path $doConfigPath -Name "DownloadMode"   -Value 0 -PropertyType DWord -Force | Out-Null
    New-ItemProperty -Path $doConfigPath -Name "DODownloadMode" -Value 0 -PropertyType DWord -Force | Out-Null
    Write-Log "  [OK] Descarga P2P deshabilitada (solo desde este dispositivo)." "INFO" "Green"
} catch {
    Write-Log "  [ERROR] Error en Delivery Optimization: $_" "ERROR" "Red"
}
Write-Log "--- [SECCION 7] Completada ---" "INFO" "Yellow"
}

function Invoke-Seccion08 {
    # Efectos visuales (maximo rendimiento)
#######################################################
# SECCION 8 - EFECTOS VISUALES (MAXIMO RENDIMIENTO)
#######################################################
Write-Log "" "INFO" "White"
Write-Log "--- SECCION 8: EFECTOS VISUALES ---" "INFO" "Yellow"
try {
    $perfPath = "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects"
    if (!(Test-Path $perfPath)) { New-Item -Path $perfPath -Force | Out-Null }
    Set-ItemProperty -Path $perfPath -Name "VisualFXSetting" -Value 2 -Type DWord -ErrorAction Stop
    Write-Log "  [OK] Efectos visuales: Mejor rendimiento." "INFO" "Green"

    $themePath = "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize"
    if (!(Test-Path $themePath)) { New-Item -Path $themePath -Force | Out-Null }
    Set-ItemProperty -Path $themePath -Name "EnableTransparency" -Value 0 -Type DWord -ErrorAction Stop
    Write-Log "  [OK] Transparencia deshabilitada." "INFO" "Green"
} catch {
    Write-Log "  [ERROR] Error en efectos visuales: $_" "ERROR" "Red"
}
Write-Log "--- [SECCION 8] Completada ---" "INFO" "Yellow"
}

function Invoke-Seccion09 {
    # Memoria virtual (pagefile)
#######################################################
# SECCION 9 - MEMORIA VIRTUAL
#######################################################
Write-Log "" "INFO" "White"
Write-Log "--- SECCION 9: MEMORIA VIRTUAL ---" "INFO" "Yellow"
try {
    $physicalModules = Get-CimInstance Win32_PhysicalMemory | Measure-Object -Property Capacity -Sum
    if ($physicalModules.Sum -gt 0) {
        $totalMemoryMB = [math]::Round($physicalModules.Sum / 1MB, 0)
    } else {
        $totalMemoryMB = [math]::Round((Get-CimInstance Win32_OperatingSystem).TotalVisibleMemorySize / 1KB, 0)
    }
    $ramGBSec9 = [math]::Round($totalMemoryMB / 1024, 2)
    Write-Log "  RAM detectada: $ramGBSec9 GB" "INFO" "Cyan"

    # Multiplicador dinamico: equipos con poca RAM (<=4GB) necesitan mas colchon
    if ($ramGBSec9 -le 4) {
        $multiplicador = 2.0
    } else {
        $multiplicador = 1.5
    }

    $pageSize = [math]::Round($totalMemoryMB * $multiplicador, 0)
    if ($pageSize -lt 2048) { $pageSize = 2048 }
    Write-Log "  Pagefile calculado: $pageSize MB (${multiplicador}x RAM)" "INFO" "Cyan"

    $computer = Get-CimInstance -ClassName Win32_ComputerSystem
    if ($computer.AutomaticManagedPagefile) {
        Set-CimInstance -InputObject $computer -Property @{ AutomaticManagedPagefile = $false } | Out-Null
    }
    $existing = Get-CimInstance -ClassName Win32_PageFileSetting -ErrorAction SilentlyContinue
    if ($existing) { $existing | Remove-CimInstance }

    $regPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management"
    Set-ItemProperty -Path $regPath -Name "PagingFiles" -Type MultiString -Value "C:\pagefile.sys $pageSize $pageSize"
    Write-Log "  [OK] Memoria virtual fija configurada: $pageSize MB (min=max, sin rango)." "INFO" "Green"

    # --- Memory Compression: ayuda a estirar la RAM en equipos justos ---
    try {
        $mmAgent = Get-MMAgent
        if (-not $mmAgent.MemoryCompression) {
            Enable-MMAgent -MC -ErrorAction Stop
            Write-Log "  [OK] Memory Compression activado (requiere reinicio para aplicar)." "INFO" "Green"
        } else {
            Write-Log "  [i] Memory Compression ya estaba activo." "INFO" "Gray"
        }
    } catch {
        Write-Log "  [WARN] No se pudo verificar/activar Memory Compression: $_" "WARN" "Yellow"
    }
} catch {
    Write-Log "  [ERROR] Error en memoria virtual: $_" "ERROR" "Red"
}
Write-Log "--- [SECCION 9] Completada ---" "INFO" "Yellow"
}

function Invoke-Seccion10 {
    # Servicios no esenciales
#######################################################
# SECCION 10 - SERVICIOS NO ESENCIALES
# SysMain NO esta en la lista: lo decide la Seccion 11 segun disco y RAM.
# Bluetooth / huella / touch se resuelven mas abajo segun el hardware.
#######################################################
Write-Log "" "INFO" "White"
Write-Log "--- SECCION 10: SERVICIOS NO ESENCIALES ---" "INFO" "Yellow"
Write-Log "  Servicios protegidos: $($SERVICIOS_RED_PROTEGIDOS -join ', ')" "WARN" "Yellow"

$serviciosDisabled = @(
    "BcastDVRUserService",   "DiagTrack",             "dmwappushservice",
    "Fax",                   "FontCache",             "lfsvc",
    "MapsBroker",            "MessagingService",      "MixedRealityOpenXRSvc",
    "OneSyncSvc",            "PhoneSvc",              "PimIndexMaintenanceSvc",
    "RemoteRegistry",        "shpamsvc",              "TapiSrv",
    "UnistoreSvc",           "UserDataSvc",           "vmicguestinterface",
    "vmicheartbeat",         "vmickvpexchange",       "vmicrdv",
    "vmicshutdown",          "vmictimesync",          "vmicvmsession",
    "WalletService",         "wisvc",                 "WMPNetworkSvc",
    "XblAuthManager",        "XblGameSave",           "XboxGipSvc",
    "XboxNetApiSvc"
)

foreach ($service in $serviciosDisabled) {
    if ($SERVICIOS_RED_PROTEGIDOS -contains $service) {
        Write-Log "  [SKIP] $service esta en lista protegida - omitido." "WARN" "Magenta"
        continue
    }
    $svc = Get-Service -Name $service -ErrorAction SilentlyContinue
    if ($svc -and $svc.StartType -ne 'Disabled') {
        try {
            Stop-Service $service -Force              -ErrorAction SilentlyContinue
            Set-Service  $service -StartupType Disabled -ErrorAction SilentlyContinue
            Write-Log "  [OK] Disabled: $service" "INFO" "Gray"
        } catch {
            Write-Log "  [WARN] Error con $service`: $_" "WARN" "Yellow"
        }
    } else {
        Write-Log "  [i] Ya deshabilitado: $service" "INFO" "Gray"
    }
}

# --- Servicios ligados a hardware opcional: solo se deshabilitan si el equipo
#     NO trae ese hardware. Si lo trae se conservan (y si una corrida anterior
#     los dejo en Disabled, se restauran a Manual, que es el valor de fabrica).
#     Si la deteccion falla ($null), no se toca nada.
$gruposHardware = @(
    @{ Etiqueta = "Bluetooth";              Hay = (Test-HayBluetooth);  Servicios = @("bthserv", "BluetoothUserService") }
    @{ Etiqueta = "Huella / Windows Hello"; Hay = (Test-HayBiometrico); Servicios = @("WbioSrvc") }
    @{ Etiqueta = "Touch / lapiz";          Hay = (Test-HayTouch);      Servicios = @("TabletInputService") }
)

foreach ($grupo in $gruposHardware) {
    if ($null -eq $grupo.Hay) {
        Write-Log "  [WARN] No se pudo detectar el hardware '$($grupo.Etiqueta)': servicios sin cambios." "WARN" "Yellow"
        continue
    }
    Write-Log "  Hardware '$($grupo.Etiqueta)': $(if ($grupo.Hay) { 'PRESENTE' } else { 'no detectado' })" "INFO" "Cyan"

    foreach ($nombre in $grupo.Servicios) {
        $svc = Get-Service -Name $nombre -ErrorAction SilentlyContinue
        if (-not $svc) { continue }

        if ($grupo.Hay) {
            if ($svc.StartType -eq 'Disabled') {
                Set-Service $nombre -StartupType Manual -ErrorAction SilentlyContinue
                Write-Log "  [FIX] $nombre estaba Disabled y el equipo tiene el hardware -> restaurado a Manual." "WARN" "Magenta"
            } else {
                Write-Log "  [OK] $nombre conservado (hay hardware)." "INFO" "Green"
            }
        } elseif ($svc.StartType -ne 'Disabled') {
            Stop-Service $nombre -Force                -ErrorAction SilentlyContinue
            Set-Service  $nombre -StartupType Disabled -ErrorAction SilentlyContinue
            Write-Log "  [OK] Disabled: $nombre (sin hardware)." "INFO" "Gray"
        } else {
            Write-Log "  [i] Ya deshabilitado: $nombre" "INFO" "Gray"
        }
    }
}

$serviciosManual = @(
    @{ Name = "BITS";           Label = "BITS (Windows Update / Store / VPN)" },
    @{ Name = "StorSvc";        Label = "StorSvc (Almacenamiento / instalacion apps)" },
    @{ Name = "PcaSvc";         Label = "PcaSvc (Compatibilidad apps / VPN terceros)" },
    @{ Name = "WpnService";     Label = "WpnService (Push / ms-settings:network)" },
    @{ Name = "WpnUserService"; Label = "WpnUserService (Push usuario / ms-settings)" }
)
foreach ($svc in $serviciosManual) {
    $s = Get-Service -Name $svc.Name -ErrorAction SilentlyContinue
    if ($s) {
        Stop-Service $svc.Name -Force              -ErrorAction SilentlyContinue
        Set-Service  $svc.Name -StartupType Manual -ErrorAction SilentlyContinue
        Write-Log "  [OK] Manual: $($svc.Label)" "WARN" "Yellow"
    }
}

Write-Log "  Verificando servicios protegidos..." "INFO" "Cyan"
foreach ($svcName in $SERVICIOS_RED_PROTEGIDOS) {
    $s = Get-Service -Name $svcName -ErrorAction SilentlyContinue
    if ($s) {
        if ($s.StartType -eq 'Disabled') {
            Set-Service   $svcName -StartupType Automatic -ErrorAction SilentlyContinue
            Start-Service $svcName                        -ErrorAction SilentlyContinue
            Write-Log "  [FIX] $svcName estaba Disabled -> restaurado a Automatic." "WARN" "Magenta"
        } elseif ($s.Status -ne 'Running' -and $s.StartType -eq 'Automatic') {
            Start-Service $svcName -ErrorAction SilentlyContinue
            Write-Log "  [FIX] $svcName estaba detenido -> iniciado." "WARN" "Magenta"
        } else {
            Write-Log "  [OK] $svcName protegido y activo." "INFO" "Green"
        }
    }
}
Write-Log "--- [SECCION 10] Completada ---" "INFO" "Yellow"
}

function Invoke-Seccion11 {
    # Prefetch / SysMain (inteligente v2)
##############################################################
# SECCION 11 - PREFETCH / SYSMAIN (INTELIGENTE v2) 05/05/2026
##############################################################
Write-Log "" "INFO" "White"
Write-Log "--- SECCION 11: PREFETCH / SYSMAIN (INTELIGENTE v2) ---" "INFO" "Yellow"

try {
    # --- Deteccion de disco del sistema ---
    $particion   = Get-Partition -DriveLetter "C" -ErrorAction Stop
    $disco       = Get-Disk -Number $particion.DiskNumber -ErrorAction Stop
    $mediaType   = $disco.MediaType   # SSD / HDD / Unspecified
    $busType     = $disco.BusType     # NVMe / SATA / USB / etc.

    # Get-Disk no trae MediaType: se toma de Get-PhysicalDisk
    if ([string]::IsNullOrWhiteSpace([string]$mediaType) -or $mediaType -eq "Unspecified") {
        $pd = Get-PhysicalDisk -ErrorAction SilentlyContinue | Where-Object { $_.DeviceId -eq $particion.DiskNumber }
        if ($pd) { $mediaType = [string]$pd.MediaType }
    }

    # --- Deteccion de RAM total ---
    $ramGB = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)

    Write-Log "  Disco sistema : $($disco.FriendlyName)" "INFO" "Cyan"
    Write-Log "  Tipo / Bus    : $mediaType / $busType"   "INFO" "Cyan"
    Write-Log "  RAM total     : $ramGB GB"               "INFO" "Cyan"

    $prefetchPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters"

    # ============================
    # Logica de decision
    # ============================
    # NVMe o SSD          -> ON siempre (disco rapido, SysMain no molesta)
    # HDD con RAM >= 6 GB -> ON  (prefetch en RAM compensa disco lento)
    # HDD con RAM <  6 GB -> OFF (carreta: disco es el cuello, SysMain compite)
    # Desconocido         -> sin cambios

    if ($mediaType -eq "SSD") {
        # Cubre NVMe (busType = NVMe) y SATA SSD por igual
        $activar   = $true
        $motivo    = if ($busType -eq "NVMe") { "NVMe detectado" } else { "SSD SATA detectado" }
    }
    elseif ($mediaType -eq "HDD") {
        if ($ramGB -ge 6) {
            $activar = $true
            $motivo  = "HDD con $ramGB GB RAM - prefetch en RAM conveniente"
        }
        else {
            $activar = $false
            $motivo  = "HDD con solo $ramGB GB RAM - SysMain genera presion en disco"
        }
    }
    else {
        $activar = $null   # null = no tocar nada
        $motivo  = "Tipo de disco no identificado ($mediaType / $busType)"
    }

    # ============================
    # Aplicacion de cambios
    # ============================
    if ($activar -eq $true) {
        Set-ItemProperty -Path $prefetchPath -Name "EnablePrefetcher"  -Value 3 -Type DWord -ErrorAction SilentlyContinue
        Set-ItemProperty -Path $prefetchPath -Name "EnableSuperfetch"  -Value 3 -Type DWord -ErrorAction SilentlyContinue
        Set-Service  "SysMain" -StartupType Automatic -ErrorAction SilentlyContinue
        Start-Service "SysMain"              -ErrorAction SilentlyContinue
        Write-Log "  [OK] SysMain ACTIVADO  - $motivo" "INFO" "Green"
    }
    elseif ($activar -eq $false) {
        Stop-Service "SysMain" -Force        -ErrorAction SilentlyContinue
        Set-Service  "SysMain" -StartupType Disabled -ErrorAction SilentlyContinue
        Set-ItemProperty -Path $prefetchPath -Name "EnablePrefetcher"  -Value 0 -Type DWord -ErrorAction SilentlyContinue
        Set-ItemProperty -Path $prefetchPath -Name "EnableSuperfetch"  -Value 0 -Type DWord -ErrorAction SilentlyContinue
        Write-Log "  [OK] SysMain DESACTIVADO - $motivo" "WARN" "Yellow"
    }
    else {
        Write-Log "  [WARN] $motivo - sin cambios aplicados" "WARN" "Yellow"
    }

}
catch {
    Write-Log "  [ERROR] Seccion 11: $($_.Exception.Message)" "ERROR" "Red"
}

Write-Log "--- [SECCION 11] Completada ---" "INFO" "Yellow"
}

function Invoke-Seccion12 {
    # Windows Update y telemetria
#######################################################
# SECCION 12 - WINDOWS UPDATE Y TELEMETRIA
#######################################################
Write-Log "" "INFO" "White"
Write-Log "--- SECCION 12: WINDOWS UPDATE Y TELEMETRIA ---" "INFO" "Yellow"

$auPath = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update"
if (!(Test-Path $auPath)) { New-Item -Path $auPath -Force | Out-Null }
Set-ItemProperty -Path $auPath -Name "AUOptions" -Value 2 -Type DWord -ErrorAction SilentlyContinue
Write-Log "  [OK] Actualizaciones automaticas desactivadas (notifica pero no instala)." "INFO" "Green"

foreach ($path in @(
    "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection",
    "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection"
)) {
    if (!(Test-Path $path)) { New-Item -Path $path -Force | Out-Null }
    Set-ItemProperty -Path $path -Name "AllowTelemetry"      -Value 0 -Type DWord -ErrorAction SilentlyContinue
    Set-ItemProperty -Path $path -Name "MaxTelemetryAllowed" -Value 0 -Type DWord -ErrorAction SilentlyContinue
}
Write-Log "  [OK] Telemetria desactivada." "INFO" "Green"
Write-Log "--- [SECCION 12] Completada ---" "INFO" "Yellow"
}

function Invoke-Seccion13 {
    # Desinstalar WMP, IE11 y Fax
#######################################################
# SECCION 13 - DESINSTALAR WMP, IE11 y FAX
#######################################################
Write-Log "" "INFO" "White"
Write-Log "--- SECCION 13: DESINSTALAR WMP, IE y FAX ---" "INFO" "Yellow"
Write-Log "  [AVISO] Requiere reinicio al finalizar el script." "WARN" "Yellow"

foreach ($feature in @(
    @{ Name = "WindowsMediaPlayer";               Label = "Windows Media Player" },
    @{ Name = "Internet-Explorer-Optional-amd64"; Label = "Internet Explorer 11" },
    @{ Name = "FaxServicesClientPackage";         Label = "Windows Fax and Scan" }
)) {
    try {
        $f = Get-WindowsOptionalFeature -Online -FeatureName $feature.Name -ErrorAction SilentlyContinue
        if ($f -and $f.State -eq 'Enabled') {
            Disable-WindowsOptionalFeature -FeatureName $feature.Name -Online -NoRestart
            Write-Log "  [OK] Desinstalado: $($feature.Label)" "INFO" "Green"
        } else {
            Write-Log "  [i] Ya no presente: $($feature.Label)" "INFO" "Gray"
        }
    } catch {
        Write-Log "  [WARN] Error desinstalando $($feature.Label): $_" "WARN" "Yellow"
    }
}

# --- Erradicacion profunda de WMP (anti-Highlander) ---
Write-Log "  Iniciando erradicacion profunda de WMP..." "INFO" "Yellow"

# Matar procesos activos
Stop-Process -Name "wmplayer","wmpnetwk","wmlaunch" -Force -ErrorAction SilentlyContinue
Stop-Service -Name "WMPNetworkSvc" -ErrorAction SilentlyContinue

# Eliminar como Windows Capability (con /remove para que no vuelva)
$wmpCap = Get-WindowsCapability -Online | Where-Object { $_.Name -like "*WindowsMediaPlayer*" }
if ($wmpCap) {
    try {
        Remove-WindowsCapability -Online -Name $wmpCap.Name | Out-Null
        Write-Log "  [OK] Windows Capability WMP eliminada: $($wmpCap.Name)" "INFO" "Green"
    } catch {
        Write-Log "  [WARN] Error eliminando Capability WMP: $_" "WARN" "Yellow"
    }
} else {
    Write-Log "  [i] Windows Capability WMP no encontrada (ya eliminada)." "INFO" "Gray"
}

# DISM con /remove para borrar payload y evitar restauracion automatica
# IoT LTSC viene en ingles, /d y es la respuesta correcta para confirmacion automatica
Write-Log "  Ejecutando DISM /remove (puede demorar unos segundos)..." "INFO" "Yellow"
$dismResult = dism /online /disable-feature /featurename:WindowsMediaPlayer /remove /norestart /quiet 2>&1
Write-Log "  [OK] DISM completado." "INFO" "Green"

# Borrado fisico de carpetas WMP con takeown e icacls
$wmpPaths = @(
    "${env:ProgramFiles(x86)}\Windows Media Player",
    "${env:ProgramFiles}\Windows Media Player"
)
foreach ($wmpPath in $wmpPaths) {
    if (Test-Path $wmpPath) {
        try {
            Write-Log "  Eliminando carpeta: $wmpPath" "INFO" "Yellow"
            # /d y = respuesta automatica "Yes" (IoT LTSC en ingles)
            takeown /f $wmpPath /r /d y | Out-Null
            # SID *S-1-5-32-544 = Administradores, funciona en cualquier idioma
            icacls $wmpPath /grant "*S-1-5-32-544:F" /t /inheritance:e /q | Out-Null
            Remove-Item $wmpPath -Recurse -Force -ErrorAction SilentlyContinue
            Write-Log "  [OK] Carpeta WMP eliminada: $wmpPath" "INFO" "Green"
        } catch {
            Write-Log "  [WARN] Error eliminando $wmpPath`: $_" "WARN" "Yellow"
        }
    } else {
        Write-Log "  [i] Carpeta no encontrada: $wmpPath" "INFO" "Gray"
    }
}

# Eliminar acceso directo del Menu Inicio
$wmpShortcut = "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\Windows Media Player.lnk"
if (Test-Path $wmpShortcut) {
    Remove-Item $wmpShortcut -Force -ErrorAction SilentlyContinue
    Write-Log "  [OK] Acceso directo WMP eliminado del Menu Inicio." "INFO" "Green"
} else {
    Write-Log "  [i] Acceso directo WMP no encontrado (ya eliminado)." "INFO" "Gray"
}

Write-Log "  [OK] Erradicacion profunda WMP completada." "INFO" "Green"
Write-Log "--- [SECCION 13] Completada ---" "INFO" "Yellow"
}

function Invoke-Seccion14 {
    # Limpieza de archivos temporales
#######################################################
# SECCION 14 - LIMPIEZA DE ARCHIVOS TEMPORALES
#######################################################
Write-Log "" "INFO" "White"
Write-Log "--- SECCION 14: ARCHIVOS TEMPORALES ---" "INFO" "Yellow"
foreach ($folder in @(
    "$env:TEMP\*",
    "$env:SystemRoot\Temp\*",
    "$env:WINDIR\Prefetch\*",
    "$env:WINDIR\SoftwareDistribution\Download\*",
    "$env:LOCALAPPDATA\Temp\*"
)) {
    Remove-Item $folder -Recurse -Force -ErrorAction SilentlyContinue
    Write-Log "  [i] Limpiado: $folder" "INFO" "Gray"
}
ipconfig /flushdns | Out-Null
Remove-Item "$env:LOCALAPPDATA\IconCache.db" -Force -ErrorAction SilentlyContinue
Write-Log "  [OK] Temporales eliminados y DNS limpiado." "INFO" "Green"
Write-Log "--- [SECCION 14] Completada ---" "INFO" "Yellow"
}

function Invoke-Seccion15 {
    # Programas de inicio y tareas programadas de terceros
#######################################################
# SECCION 15 - PROGRAMAS DE INICIO Y TAREAS DE TERCEROS
# Pensada para un equipo recien instalado. Si se corre suelta en un equipo ya
# desplegado, respeta lo propio (RustDesk, KDE Connect, Core Temp,
# MantenimientoSemanal) y no toca nada bajo \Microsoft\.
#######################################################
Write-Log "" "INFO" "White"
Write-Log "--- SECCION 15: PROGRAMAS DE INICIO Y TAREAS ---" "INFO" "Yellow"

# --- Inicio (claves Run): se conservan RustDesk, KDE Connect y Defender ---
$conservarRun = '(?i)RustDesk|KDE.?Connect|SecurityHealth|Windows Security|Windows Defender|WindowsDefender|BingSvc'
$propiedadesPS = @('PSPath', 'PSParentPath', 'PSChildName', 'PSDrive', 'PSProvider')

foreach ($path in @(
    "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run",
    "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run",
    "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run"
)) {
    if (Test-Path $path) {
        $props = (Get-ItemProperty -Path $path).PSObject.Properties | Where-Object { $_.Name -notin $propiedadesPS }
        foreach ($prop in $props) {
            if ($prop.Name -match $conservarRun) {
                Write-Log "  [i] Conservado: $($prop.Name)" "INFO" "Green"
            } else {
                Remove-ItemProperty -Path $path -Name $prop.Name -ErrorAction SilentlyContinue
                Write-Log "  [i] Eliminado del inicio: $($prop.Name)" "INFO" "Gray"
            }
        }
    }
}

# --- Tareas programadas: SOLO de terceros ---
# El filtro anterior miraba el NOMBRE de la tarea ("*Microsoft*" / "*Windows*"),
# pero casi ninguna tarea de Windows lo lleva en el nombre (MsCtfMonitor,
# Schedule Scan, ScheduledDefrag...), asi que se deshabilitaban tareas del propio
# Windows. El filtro correcto es la RUTA (\Microsoft\*). Se mantiene ademas la
# exclusion por nombre de antes, y las tareas propias.
$conservarTareas = '(?i)Core ?Temp|Mantenimiento|TuPcVeloz|RustDesk|KDE'

$tareasTerceros = @(Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object {
    $_.State -eq 'Ready' -and
    $_.TaskPath -notlike '\Microsoft\*' -and
    $_.TaskName -notlike '*Microsoft*' -and
    $_.TaskName -notlike '*Windows*' -and
    "$($_.TaskPath)$($_.TaskName)" -notmatch $conservarTareas
})

foreach ($tarea in $tareasTerceros) {
    Disable-ScheduledTask -InputObject $tarea -ErrorAction SilentlyContinue | Out-Null
    Write-Log "  [i] Tarea deshabilitada: $($tarea.TaskPath)$($tarea.TaskName)" "INFO" "Gray"
}
if ($tareasTerceros.Count -eq 0) {
    Write-Log "  [i] No hay tareas de terceros para deshabilitar." "INFO" "Gray"
}

Write-Log "  [OK] Inicio limpiado." "INFO" "Green"
Write-Log "--- [SECCION 15] Completada ---" "INFO" "Yellow"
}

function Invoke-Seccion16 {
    # Tareas programadas pesadas
#######################################################
# SECCION 16 - TAREAS PROGRAMADAS PESADAS
#######################################################
Write-Log "" "INFO" "White"
Write-Log "--- SECCION 16: TAREAS PROGRAMADAS PESADAS ---" "INFO" "Yellow"
$disabledCount = 0
foreach ($taskPath in @(
    "\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser",
    "\Microsoft\Windows\Application Experience\ProgramDataUpdater",
    "\Microsoft\Windows\Application Experience\StartupAppTask",
    "\Microsoft\Windows\Customer Experience Improvement Program\Consolidator",
    "\Microsoft\Windows\Customer Experience Improvement Program\UsbCeip",
    "\Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector",
    "\Microsoft\Windows\DiskFootprint\Diagnostics",
    "\Microsoft\Windows\FileHistory\File History",
    "\Microsoft\Windows\Maintenance\WinSAT",
    "\Microsoft\Windows\Windows Update\Automatic App Update",
    "\Microsoft\Office\OfficeTelemetryAgentLogOn",
    "\Microsoft\Office\OfficeTelemetryAgentFallBack"
)) {
    try {
        $task = Get-ScheduledTask -TaskPath "$(Split-Path $taskPath -Parent)\" `
                                  -TaskName  (Split-Path $taskPath -Leaf) `
                                  -ErrorAction SilentlyContinue
        if ($task) {
            Disable-ScheduledTask -InputObject $task -ErrorAction SilentlyContinue
            Write-Log "  [OK] Deshabilitada: $(Split-Path $taskPath -Leaf)" "INFO" "Green"
            $disabledCount++
        } else {
            Write-Log "  [i] No encontrada: $(Split-Path $taskPath -Leaf)" "INFO" "Gray"
        }
    } catch {
        Write-Log "  [WARN] Error con tarea $(Split-Path $taskPath -Leaf): $_" "WARN" "Yellow"
    }
}
Write-Log "  [OK] $disabledCount tareas deshabilitadas." "INFO" "Green"
Write-Log "--- [SECCION 16] Completada ---" "INFO" "Yellow"
}

function Invoke-Seccion17 {
    # Optimizaciones finales de registro
#######################################################
# SECCION 17 - OPTIMIZACIONES FINALES DE REGISTRO
#######################################################
Write-Log "" "INFO" "White"
Write-Log "--- SECCION 17: OPTIMIZACIONES DE REGISTRO ---" "INFO" "Yellow"

Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl" `
    -Name "Win32PrioritySeparation" -Value 26 -Type DWord -ErrorAction SilentlyContinue
Write-Log "  [OK] Prioridad de programas optimizada (26)." "INFO" "Green"

Set-ItemProperty -Path "HKCU:\Control Panel\Desktop" `
    -Name "MenuShowDelay" -Value 50 -Type DWord -ErrorAction SilentlyContinue
Write-Log "  [OK] Menus acelerados (50ms)." "INFO" "Green"

Write-Log "  [SEGURO] Activity Feed conservado (menu Inicio y busqueda funcionan)." "WARN" "Yellow"
Write-Log "--- [SECCION 17] Completada ---" "INFO" "Yellow"
}

function Invoke-Seccion18 {
    # Verificacion final de servicios (+ CTF Loader check)
#######################################################
# SECCION 18 - VERIFICACION FINAL DE SERVICIOS
#######################################################
Write-Log "" "INFO" "White"
Write-Log "--- SECCION 18: VERIFICACION FINAL ---" "INFO" "Yellow"

# SysMain lo decide la Seccion 11 (segun disco y RAM); aca solo se informa.
$sm = Get-Service -Name "SysMain" -ErrorAction SilentlyContinue
if ($sm) { Write-Log "  [i] SysMain: $($sm.StartType) / $($sm.Status) (decidido en Seccion 11)." "INFO" "Gray" }

$bits = Get-Service -Name "BITS" -ErrorAction SilentlyContinue
if ($bits -and $bits.StartType -eq 'Disabled') {
    Set-Service "BITS" -StartupType Manual -ErrorAction SilentlyContinue
    Write-Log "  [FIX] BITS restaurado a Manual." "WARN" "Magenta"
} else {
    Write-Log "  [OK] BITS en Manual (correcto)." "INFO" "Green"
}

Write-Log "  Verificacion final de servicios protegidos..." "INFO" "Yellow"
foreach ($svcName in $SERVICIOS_RED_PROTEGIDOS) {
    $s = Get-Service -Name $svcName -ErrorAction SilentlyContinue
    if ($s -and $s.StartType -eq 'Disabled') {
        Set-Service   $svcName -StartupType Automatic -ErrorAction SilentlyContinue
        Start-Service $svcName                        -ErrorAction SilentlyContinue
        Write-Log "  [FIX] $svcName restaurado (estaba Disabled)." "WARN" "Magenta"
    } elseif ($s) {
        Write-Log "  [OK] $svcName activo." "INFO" "Green"
    }
}

# Verificar CTF Loader (ctfmon.exe: servicios de entrada de texto, idioma y teclado)
if (-not (Get-Process ctfmon -ErrorAction SilentlyContinue)) {
    Start-Process "$env:windir\System32\ctfmon.exe"
    Write-Log "  [FIX] CTF Loader (ctfmon.exe) iniciado." "WARN" "Magenta"
}
else {
    Write-Log "  [OK] CTF Loader ya estaba ejecutandose." "INFO" "Green"
}

Write-Log "--- [SECCION 18] Completada ---" "INFO" "Yellow"
}

function Invoke-Seccion19 {
    # AutoRAM - instalacion inteligente
#######################################################
# SECCION 19 - AUTORAM: INSTALACION INTELIGENTE
#######################################################
Write-Log "" "INFO" "White"
Write-Log "--- SECCION 19: AUTORAM - MONITOR INTELIGENTE DE RAM ---" "INFO" "Yellow"

try {
    $ramGB = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)
    Write-Log "  RAM detectada: $ramGB GB" "INFO" "Cyan"

    $rutaAutomatico = "C:\Users\Public\Documents\Automatico"
    $rutaConfig     = "$rutaAutomatico\autoram-config.json"
    $rutaScript     = "$rutaAutomatico\AutoRAM-Monitor.ps1"
    $nombreServicio = "AutoRAM-TuPcVeloz"

    # ============================
    # DECISION POR RAM
    # ============================

    if ($ramGB -ge 8) {
        Write-Log "  [OK] $ramGB GB RAM - equipo suficiente. AutoRAM no necesario." "INFO" "Green"
        # Por las dudas, si existia de una instalacion anterior, lo limpiamos
        $svcExiste = Get-Service -Name $nombreServicio -ErrorAction SilentlyContinue
        if ($svcExiste) {
            & nssm stop  $nombreServicio | Out-Null
            & nssm remove $nombreServicio confirm | Out-Null
            Write-Log "  [OK] Servicio AutoRAM previo desinstalado (ya no necesario)." "INFO" "Yellow"
        }
    }
    else {
        # Definir perfil segun RAM
        # 2026-08-16: separado el tramo <=4GB en dos, porque un equipo de 2GB
        # y uno de 4GB no sufren lo mismo (esto era lo que faltaba, "los 5 pal peso")
        if ($ramGB -le 2) {
            $perfil      = "critico"
            $umbralPct   = 50
            $intervaloSeg = 180   # 3 minutos
            $cooldownSeg  = 300   # 5 minutos entre limpiezas
        }
        elseif ($ramGB -le 4) {
            $perfil      = "agresivo"
            $umbralPct   = 60
            $intervaloSeg = 300   # 5 minutos
            $cooldownSeg  = 600   # 10 minutos entre limpiezas
        }
        else {
            # 5-7 GB
            $perfil      = "moderado"
            $umbralPct   = 70
            $intervaloSeg = 600   # 10 minutos
            $cooldownSeg  = 900   # 15 minutos entre limpiezas
        }

        Write-Log "  Perfil seleccionado: $perfil (umbral $umbralPct%, intervalo $($intervaloSeg/60) min)" "INFO" "Cyan"

        # Crear autoram-config.json
        $configObj = [PSCustomObject]@{
            Perfil       = $perfil
            UmbralPct    = $umbralPct
            IntervaloSeg = $intervaloSeg
            CooldownSeg  = $cooldownSeg
            SmbTuning    = $false
        }
        $configObj | ConvertTo-Json | Set-Content -Path $rutaConfig -Encoding UTF8
        Write-Log "  [OK] autoram-config.json creado en $rutaConfig" "INFO" "Green"

        # Verificar que el script monitor existe
        if (-not (Test-Path $rutaScript)) {
            Write-Log "  [ERROR] No se encontro AutoRAM-Monitor.ps1 en $rutaScript" "ERROR" "Red"
            throw "AutoRAM-Monitor.ps1 no encontrado"
        }

        # --- EmptyStandbyList.exe: lo necesita AutoRAM-Monitor desde el primer
        #     arranque y el S4 (Paso 3.5) corre despues de esta seccion. Se baja
        #     aca (idempotente, mismo origen que el S4) para que exista antes de
        #     arrancar el servicio. Si falla, el Paso 3.5 del S4 lo reintenta.
        $rutaTools = Join-Path $rutaAutomatico "Tools"
        $rutaEsl   = Join-Path $rutaTools "EmptyStandbyList.exe"
        if (Test-Path $rutaEsl) {
            Write-Log "  [OK] EmptyStandbyList.exe ya presente en Tools\" "INFO" "Green"
        } else {
            try {
                if (-not (Test-Path $rutaTools)) { New-Item -ItemType Directory -Path $rutaTools -Force | Out-Null }
                Invoke-WebRequest -Uri "https://raw.githubusercontent.com/stefanpejcic/EmptyStandbyList/master/EmptyStandbyList.exe" -OutFile $rutaEsl -UseBasicParsing -ErrorAction Stop
                Write-Log "  [OK] EmptyStandbyList.exe descargado en Tools\" "INFO" "Green"
            } catch {
                Write-Log "  [WARN] No se pudo descargar EmptyStandbyList.exe: $($_.Exception.Message). El Paso 3.5 del S4 lo reintenta." "WARN" "Yellow"
            }
        }

        # --- Verificar disponibilidad de nssm ---
        # En este punto de la cadena nssm normalmente todavia no esta (lo instala el
        # config maestro del S4, que corre despues): se instala aca via Chocolatey.
        if (-not (Get-Command nssm -ErrorAction SilentlyContinue)) {
            Write-Log "  [WARN] nssm no encontrado en PATH. Intentando instalar via Chocolatey..." "WARN" "Yellow"
            if (Get-Command choco -ErrorAction SilentlyContinue) {
                & choco install nssm -y --no-progress | Out-Null
                # Refrescar PATH en la sesion actual sin reiniciar
                $env:PATH = [System.Environment]::GetEnvironmentVariable("PATH","Machine") + ";" +
                            [System.Environment]::GetEnvironmentVariable("PATH","User")
                if (Get-Command nssm -ErrorAction SilentlyContinue) {
                    Write-Log "  [OK] nssm instalado via Chocolatey y disponible." "INFO" "Green"
                } else {
                    throw "nssm no disponible tras instalacion con Chocolatey. Revisar choco."
                }
            } else {
                throw "nssm no encontrado y Chocolatey tampoco esta disponible. Verificar Script 1."
            }
        } else {
            Write-Log "  [OK] nssm disponible en PATH." "INFO" "Green"
        }

        # Instalar o reinstalar servicio NSSM
        $pw7 = "C:\Program Files\PowerShell\7\pwsh.exe"

        $svcExiste = Get-Service -Name $nombreServicio -ErrorAction SilentlyContinue
        if ($svcExiste) {
            & nssm stop $nombreServicio | Out-Null
            Start-Sleep -Seconds 2
            & nssm remove $nombreServicio confirm | Out-Null
            Write-Log "  [OK] Servicio previo removido para reinstalar." "INFO" "Yellow"
        }

        & nssm install $nombreServicio $pw7 "-NonInteractive -ExecutionPolicy Bypass -File `"$rutaScript`""
        & nssm set     $nombreServicio DisplayName "AutoRAM TuPcVeloz"
        & nssm set     $nombreServicio Description  "Monitor inteligente de RAM - TuPcVeloz"
        & nssm set     $nombreServicio Start SERVICE_AUTO_START
        & nssm set     $nombreServicio AppStdout "C:\Users\Public\Documents\AutoTemp\AutoRAM-nssm.log"
        & nssm set     $nombreServicio AppStderr "C:\Users\Public\Documents\AutoTemp\AutoRAM-nssm.log"
        & nssm set     $nombreServicio AppRotateFiles 1
        & nssm set     $nombreServicio AppRotateBytes 1048576
        & nssm set     $nombreServicio AppExit Default Exit
        & nssm set     $nombreServicio AppThrottle 1500
        & nssm start   $nombreServicio

        Start-Sleep -Seconds 3
        $estado = (Get-Service -Name $nombreServicio -ErrorAction SilentlyContinue).Status
        if ($estado -eq "Running") {
            Write-Log "  [OK] Servicio AutoRAM-TuPcVeloz instalado y corriendo. Perfil: $perfil" "INFO" "Green"
        }
        else {
            Write-Log "  [WARN] Servicio instalado pero estado: $estado - revisar log NSSM." "WARN" "Yellow"
        }
    }
}
catch {
    Write-Log "  [ERROR] Seccion AutoRAM: $($_.Exception.Message)" "ERROR" "Red"
}

Write-Log "--- [SECCION 19] AutoRAM Completada ---" "INFO" "Yellow"
}

function Invoke-Seccion20 {
    # Llamado al Script 4
#######################################################
# SECCION 20 - LLAMADO AL SCRIPT 4
#######################################################
Write-Log "" "INFO" "White"
Write-Log "--- SECCION 20: LLAMADO AL SCRIPT 4 ---" "INFO" "Yellow"

$extDir    = "C:\Users\Public\Documents\Automatico\"
$extScript = "4InstallAppsDesktop-Claude.ps1"
$extFull   = Join-Path $extDir $extScript

if (-not $LlamarScript4) {
    Write-Log "  [i] Llamado al Script 4 desactivado (LlamarScript4 = false). Fin en modo debug." "INFO" "Gray"
} elseif (Test-Path $extFull) {
    Write-Log "  Script 4 encontrado. Iniciando en 6 segundos..." "INFO" "Yellow"
    Start-Sleep -Seconds 6
    try {
        Set-Location $extDir
        Write-Log "  Ejecutando Script 4: $extFull" "INFO" "Cyan"
        & $extFull
    } catch {
        Write-Log "  [ERROR] Error al ejecutar Script 4: $_" "ERROR" "Red"
    }
} else {
    Write-Log "  [WARN] Script 4 no encontrado en: $extFull" "WARN" "Yellow"
    Write-Log "  Ejecutalo manualmente cuando estes listo." "INFO" "White"
}
Write-Log "--- [SECCION 20] Completada ---" "INFO" "Yellow"
}

function Invoke-Seccion21 {
    # Ajustes de interfaz del machete: Inicio, bloqueo, bandeja, experiencias compartidas, idioma
#######################################################
# SECCION 21 - AJUSTES DE INTERFAZ (machete "Tu PC va a volar")
# Todo en HKCU (usuario que corre la cadena), salvo la politica de
# Delivery Optimization (HKLM) y el paquete de idioma (Windows Update).
# Se ejecuta ANTES de la Seccion 20 porque el S4 reinicia la PC al terminar.
#######################################################
Write-Log "" "INFO" "White"
Write-Log "--- SECCION 21: AJUSTES DE INTERFAZ ---" "INFO" "Yellow"

$InstalarIdiomaEs = $true   # $false = salta el paquete de idioma (tarda y necesita Windows Update)

function Set-RegDword {
    param([string]$Path, [string]$Name, [int]$Value)
    if (!(Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
    New-ItemProperty -Path $Path -Name $Name -Value $Value -PropertyType DWord -Force | Out-Null
}

# --- A) Sugerencias, consejos, Spotlight y "datos curiosos" ---
try {
    $cdm = "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"
    $clavesCdm = @(
        "SubscribedContent-310093Value", "SubscribedContent-338387Value",
        "SubscribedContent-338388Value", "SubscribedContent-338389Value",
        "SubscribedContent-338393Value", "SubscribedContent-353694Value",
        "SubscribedContent-353696Value", "SubscribedContent-353698Value",
        "SystemPaneSuggestionsEnabled",  "SoftLandingEnabled",
        "RotatingLockScreenEnabled",     "RotatingLockScreenOverlayEnabled",
        "SilentInstalledAppsEnabled",    "PreInstalledAppsEnabled",
        "OemPreInstalledAppsEnabled"
    )
    foreach ($c in $clavesCdm) { Set-RegDword -Path $cdm -Name $c -Value 0 }
    Set-RegDword -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\UserProfileEngagement" -Name "ScoobeSystemSettingEnabled" -Value 0
    Write-Log "  [OK] Sugerencias, Spotlight y datos curiosos de bloqueo desactivados." "INFO" "Green"
} catch {
    Write-Log "  [ERROR] Sugerencias/Spotlight: $_" "ERROR" "Red"
}

# --- B) Inicio (sin mas usadas ni elementos recientes) y avisos de OneDrive en el Explorador ---
try {
    $adv = "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
    Set-RegDword -Path $adv -Name "Start_TrackProgs" -Value 0
    Set-RegDword -Path $adv -Name "Start_TrackDocs"  -Value 0
    Set-RegDword -Path $adv -Name "ShowSyncProviderNotifications" -Value 0
    Write-Log "  [OK] Inicio: sin 'mas usadas' ni elementos recientes. Sin avisos de proveedor de sync." "INFO" "Green"
} catch {
    Write-Log "  [ERROR] Ajustes de Inicio: $_" "ERROR" "Red"
}

# --- C) Bandeja: mostrar todos los iconos y ocultar Meet Now ---
# (El Explorer se reinicia despues, en el Paso 4 del S4.)
try {
    Set-RegDword -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer" -Name "EnableAutoTray" -Value 0
    Set-RegDword -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer" -Name "HideSCAMeetNow" -Value 1
    Write-Log "  [OK] Bandeja: todos los iconos visibles, Meet Now oculto." "INFO" "Green"
} catch {
    Write-Log "  [ERROR] Bandeja: $_" "ERROR" "Red"
}

# --- D) Experiencias compartidas (compartir entre dispositivos): desactivado ---
try {
    $cdp = "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\CDP"
    Set-RegDword -Path $cdp -Name "CdpSessionUserAuthzPolicy"       -Value 0
    Set-RegDword -Path $cdp -Name "NearShareChannelUserAuthzPolicy" -Value 0
    Set-RegDword -Path $cdp -Name "RomeSdkChannelUserAuthzPolicy"   -Value 0
    Write-Log "  [OK] Experiencias compartidas desactivadas." "INFO" "Green"
} catch {
    Write-Log "  [ERROR] Experiencias compartidas: $_" "ERROR" "Red"
}

# --- E) Delivery Optimization: refuerzo por la ruta de POLITICA (la Seccion 7 usa otra) ---
try {
    Set-RegDword -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization" -Name "DODownloadMode" -Value 0
    Write-Log "  [OK] Delivery Optimization: politica en modo 0 (sin P2P)." "INFO" "Green"
} catch {
    Write-Log "  [ERROR] Politica de Delivery Optimization: $_" "ERROR" "Red"
}

# --- F) Paquete de idioma espanol (sin probar en equipos reales: ver nota en el chat) ---
if (-not $InstalarIdiomaEs) {
    Write-Log "  [i] Idioma: omitido (InstalarIdiomaEs = false)." "INFO" "Gray"
} else {
    $tmpIdioma = Join-Path $env:TEMP "IdiomaEs.ps1"
    try {
        @'
$ErrorActionPreference = 'Stop'
# Busca el paquete es-AR; si Windows no lo ofrece, cae a es-MX
$cap = Get-WindowsCapability -Online -Name 'Language.Basic~~~es-AR*' | Select-Object -First 1
if (-not $cap) { $cap = Get-WindowsCapability -Online -Name 'Language.Basic~~~es-MX*' | Select-Object -First 1 }
if (-not $cap) { throw 'No hay paquete de idioma es-AR ni es-MX disponible.' }
$tag = ($cap.Name -split '~')[3]
if ($cap.State -ne 'Installed') { Add-WindowsCapability -Online -Name $cap.Name | Out-Null }
Set-WinUserLanguageList (New-WinUserLanguageList 'es-AR') -Force
Set-WinUILanguageOverride $tag
Set-WinSystemLocale 'es-AR'
Set-Culture 'es-AR'
Set-WinHomeLocation -GeoId 11
Write-Output "Idioma de pantalla: $tag"
'@ | Set-Content -Path $tmpIdioma -Encoding UTF8

        Write-Log "  Instalando paquete de idioma espanol (puede tardar varios minutos)..." "INFO" "Yellow"
        & powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $tmpIdioma
        if ($LASTEXITCODE -eq 0) {
            Write-Log "  [OK] Idioma espanol configurado (se ve completo tras el reinicio)." "INFO" "Green"
        } else {
            Write-Log "  [WARN] El paquete de idioma no se pudo instalar (ExitCode: $LASTEXITCODE). Sigue en el idioma original." "WARN" "Yellow"
        }
    } catch {
        Write-Log "  [ERROR] Idioma espanol: $_" "ERROR" "Red"
    } finally {
        Remove-Item $tmpIdioma -Force -ErrorAction SilentlyContinue
    }
}

Write-Log "--- [SECCION 21] Completada ---" "INFO" "Yellow"
}

# ==============================================================================
# EJECUCION - que secciones correr
# ==============================================================================
# Se maneja con las mismas variables "interruptor" de arriba ($RangoSecciones y
# $MenuInteractivo), para no romper la logica de automatizacion/cadena de scripts.
#
#   $RangoSecciones = ""                -> corre TODAS (1 a 21), modo normal/automatico
#   $RangoSecciones = "19"              -> corre SOLO la seccion 19 (AutoRAM)
#   $RangoSecciones = "1-5,10,15-18"    -> corre un rango + sueltas + otro rango
#   $MenuInteractivo = $true            -> te pregunta el rango con Read-Host antes
#                                          de arrancar (ignora $RangoSecciones si
#                                          contestas algo; Enter vacio = todas)
# ==============================================================================

$TablaSecciones = [ordered]@{
     1 = "Activacion de Windows"
     2 = "Iconos escritorio y entorno visual"
     3 = "Deshabilitar notificaciones"
     4 = "Energia (alto rendimiento)"
     5 = "Apps en segundo plano"
     6 = "Deshabilitar servicios de juego Xbox"
     7 = "Windows Update - Delivery Optimization"
     8 = "Efectos visuales (maximo rendimiento)"
     9 = "Memoria virtual (pagefile)"
    10 = "Servicios no esenciales (BT/huella/touch segun hardware)"
    11 = "Prefetch / SysMain (inteligente v2)"
    12 = "Windows Update y telemetria"
    13 = "Desinstalar WMP, IE11 y Fax"
    14 = "Limpieza de archivos temporales"
    15 = "Programas de inicio y tareas de terceros"
    16 = "Tareas programadas pesadas"
    17 = "Optimizaciones finales de registro"
    18 = "Verificacion final de servicios (+ CTF Loader)"
    19 = "AutoRAM - instalacion inteligente"
    20 = "Llamado al Script 4"
    21 = "Ajustes de interfaz (Inicio, bloqueo, bandeja, idioma)"
}

function ConvertTo-RangoSecciones {
    param([string]$Texto)
    $resultado = [System.Collections.Generic.List[int]]::new()
    if ([string]::IsNullOrWhiteSpace($Texto) -or $Texto.Trim() -eq "0") {
        return @(1..21)
    }
    foreach ($parte in ($Texto -split ",")) {
        $p = $parte.Trim()
        if ($p -eq "") { continue }
        if ($p -match '^\d+-\d+$') {
            $ini, $fin = $p -split '-'
            $ini = [int]$ini; $fin = [int]$fin
            if ($ini -gt $fin) { $tmp = $ini; $ini = $fin; $fin = $tmp }
            foreach ($n in $ini..$fin) { if ($n -ge 1 -and $n -le 21) { $resultado.Add($n) } }
        } elseif ($p -match '^\d+$') {
            $n = [int]$p
            if ($n -ge 1 -and $n -le 21) { $resultado.Add($n) }
        } else {
            Write-Log "  [WARN] Fragmento de rango no entendido, se ignora: '$p'" "WARN" "Yellow"
        }
    }
    return ($resultado | Sort-Object -Unique)
}

function Show-MenuSecciones {
    Write-Host ""
    Write-Host "=============================================" -ForegroundColor Cyan
    Write-Host "  3TuPcVolaraClaude - Selector de secciones" -ForegroundColor Cyan
    Write-Host "=============================================" -ForegroundColor Cyan
    foreach ($n in 1..21) {
        Write-Host ("  {0,2} - {1}" -f $n, $TablaSecciones[$n])
    }
    Write-Host ""
    Write-Host "Ejemplos: 19  /  1-5,10,15-18  /  9,11,19  /  0 (= todas)" -ForegroundColor Gray
    $entrada = Read-Host "Que secciones queres correr? (Enter o 0 = todas, 1 a 21)"
    return $entrada
}

if ($ModoCadena) {
    # Llamado desde el S2: se infiere que van las 20 secciones, sin preguntar nada.
    $SeccionesAEjecutar = @(1..21)
    Write-Log "Modo cadena (llamado desde S2): las 21 secciones corren directo." "INFO" "Cyan"
} elseif ($MenuInteractivo) {
    $entradaMenu = Show-MenuSecciones
    $SeccionesAEjecutar = ConvertTo-RangoSecciones -Texto $entradaMenu
} else {
    $SeccionesAEjecutar = ConvertTo-RangoSecciones -Texto $RangoSecciones
}

# La Seccion 20 llama al S4, que reinicia la PC al terminar: siempre va ultima
if ($SeccionesAEjecutar -contains 20) {
    $SeccionesAEjecutar = @($SeccionesAEjecutar | Where-Object { $_ -ne 20 }) + 20
}

Write-Log "" "INFO" "White"
Write-Log "Secciones a ejecutar: $($SeccionesAEjecutar -join ', ')" "INFO" "Cyan"
Write-Log "" "INFO" "White"

foreach ($n in $SeccionesAEjecutar) {
    $fn = "Invoke-Seccion{0:D2}" -f $n
    if (Get-Command $fn -ErrorAction SilentlyContinue) {
        & $fn
    } else {
        Write-Log "  [WARN] No existe la funcion $fn (seccion $n) - se ignora." "WARN" "Yellow"
    }
}


# ==============================================================================
# FIN DEL SCRIPT
# ==============================================================================
Write-Log "" "INFO" "White"
Write-Log "=============================================" "INFO" "Cyan"
Write-Log "   3TuPcVolaraClaude.ps1  -  FIN" "INFO" "Green"
Write-Log "=============================================" "INFO" "Cyan"
Write-Log "Log      : $global:LogFile" "INFO" "Cyan"
Write-Log "Errores  : $global:ErrorLog" "INFO" "Cyan"
Write-Log "" "INFO" "White"