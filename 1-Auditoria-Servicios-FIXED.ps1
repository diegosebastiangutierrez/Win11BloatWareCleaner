#Requires -RunAsAdministrator

# Script de Auditoria de Servicios de Windows 11 - Version Mejorada
# Genera un archivo log con todos los servicios de Windows
# NOTA: Ejecutar como Administrador

$LogPath = Join-Path $PSScriptRoot "Servicios-Windows11-$(Get-Date -Format 'yyyyMMdd-HHmmss').log"
$Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"

function Write-LogEntry {
    param([string]$Message)
    Add-Content -Path $LogPath -Value $Message
}

Write-LogEntry "================================================================"
Write-LogEntry "AUDITORIA DE SERVICIOS DE WINDOWS 11"
Write-LogEntry "Fecha: $Timestamp"
Write-LogEntry "Computadora: $env:COMPUTERNAME"
Write-LogEntry "================================================================"
Write-LogEntry ""

Write-Host "Iniciando auditoria de servicios..." -ForegroundColor Cyan
Write-Host "Generando archivo: $LogPath" -ForegroundColor Yellow
Write-Host ""

# Obtener todos los servicios (ignorando errores de permisos)
$Services = Get-Service -ErrorAction SilentlyContinue | Sort-Object DisplayName

Write-LogEntry "TOTAL DE SERVICIOS ENCONTRADOS: $($Services.Count)"
Write-LogEntry ""
Write-LogEntry "================================================================"
Write-LogEntry "LISTADO COMPLETO DE SERVICIOS"
Write-LogEntry "================================================================"
Write-LogEntry ""

$contador = 0
foreach ($Service in $Services) {
    $contador++
    Write-Host "Procesando servicio $contador de $($Services.Count)..." -NoNewline -ForegroundColor Gray
    Write-Host "`r" -NoNewline
    
    try {
        # Usar Get-CimInstance en lugar de Get-WmiObject (mas moderno)
        $ServiceDetails = Get-CimInstance -ClassName Win32_Service -Filter "Name='$($Service.Name)'" -ErrorAction SilentlyContinue
        
        Write-LogEntry "-----------------------------------------------------------"
        Write-LogEntry "Nombre del Servicio: $($Service.Name)"
        Write-LogEntry "Nombre para Mostrar: $($Service.DisplayName)"
        Write-LogEntry "Estado: $($Service.Status)"
        
        if ($ServiceDetails) {
            Write-LogEntry "Tipo de Inicio: $($ServiceDetails.StartMode)"
            Write-LogEntry "Descripcion: $($ServiceDetails.Description)"
            Write-LogEntry "Ruta Ejecutable: $($ServiceDetails.PathName)"
        } else {
            Write-LogEntry "Tipo de Inicio: No disponible"
            Write-LogEntry "Descripcion: No disponible"
            Write-LogEntry "Ruta Ejecutable: No disponible"
        }
        Write-LogEntry ""
    }
    catch {
        Write-LogEntry "ERROR al obtener detalles del servicio: $($Service.Name)"
        Write-LogEntry ""
    }
}

Write-Host "Analisis de servicios completado.                              " -ForegroundColor Green
Write-Host ""

Write-LogEntry ""
Write-LogEntry "================================================================"
Write-LogEntry "SERVICIOS COMUNMENTE CONSIDERADOS INNECESARIOS"
Write-LogEntry "================================================================"
Write-LogEntry ""
Write-LogEntry "NOTA: Revisar cuidadosamente antes de desactivar"
Write-LogEntry ""

$CommonUnneededServices = @(
    "DiagTrack",
    "dmwappushservice",
    "RetailDemo",
    "XblAuthManager",
    "XblGameSave",
    "XboxGipSvc",
    "XboxNetApiSvc",
    "WSearch",
    "TabletInputService",
    "MapsBroker",
    "lfsvc",
    "SharedAccess",
    "RemoteRegistry",
    "RemoteAccess",
    "SysMain",
    "WbioSrvc",
    "WMPNetworkSvc",
    "wisvc",
    "Fax",
    "PhoneSvc",
    "PrintNotify",
    "Spooler",
    "stisvc",
    "icssvc",
    "SEMgrSvc"
)

Write-LogEntry "Servicios sugeridos para revision:"
Write-LogEntry ""

foreach ($ServiceName in $CommonUnneededServices) {
    $Service = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
    if ($Service) {
        Write-LogEntry "[ENCONTRADO] $ServiceName - $($Service.DisplayName) - Estado: $($Service.Status)"
    } else {
        Write-LogEntry "[NO EXISTE] $ServiceName - No esta instalado en este sistema"
    }
}

Write-LogEntry ""
Write-LogEntry "================================================================"
Write-LogEntry "SERVICIOS DE TELEMETRIA Y DIAGNOSTICO"
Write-LogEntry "================================================================"
Write-LogEntry ""

$TelemetryServices = @(
    "DiagTrack",
    "dmwappushservice",
    "diagnosticshub.standardcollector.service",
    "DPS",
    "WdiServiceHost",
    "WdiSystemHost"
)

foreach ($ServiceName in $TelemetryServices) {
    $Service = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
    if ($Service) {
        Write-LogEntry "[TELEMETRIA] $ServiceName - $($Service.DisplayName) - Estado: $($Service.Status)"
    } else {
        Write-LogEntry "[TELEMETRIA NO EXISTE] $ServiceName"
    }
}

Write-LogEntry ""
Write-LogEntry "================================================================"
Write-LogEntry "SERVICIOS ACTUALMENTE EN EJECUCION (RUNNING)"
Write-LogEntry "================================================================"
Write-LogEntry ""

$RunningServices = Get-Service | Where-Object {$_.Status -eq "Running"} | Sort-Object DisplayName

Write-LogEntry "Total de servicios en ejecucion: $($RunningServices.Count)"
Write-LogEntry ""

foreach ($Service in $RunningServices) {
    Write-LogEntry "$($Service.Name) - $($Service.DisplayName)"
}

Write-LogEntry ""
Write-LogEntry "================================================================"
Write-LogEntry "SERVICIOS DESACTIVADOS (DISABLED)"
Write-LogEntry "================================================================"
Write-LogEntry ""

$DisabledServices = Get-Service | Where-Object {$_.StartType -eq "Disabled"} | Sort-Object DisplayName

Write-LogEntry "Total de servicios desactivados: $($DisabledServices.Count)"
Write-LogEntry ""

foreach ($Service in $DisabledServices) {
    Write-LogEntry "$($Service.Name) - $($Service.DisplayName)"
}

Write-LogEntry ""
Write-LogEntry "================================================================"
Write-LogEntry "FIN DE LA AUDITORIA"
Write-LogEntry "================================================================"
Write-LogEntry "Servicios procesados: $contador"
Write-LogEntry "Fecha de finalizacion: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"

Write-Host ""
Write-Host "================================================================" -ForegroundColor Green
Write-Host "AUDITORIA COMPLETADA EXITOSAMENTE" -ForegroundColor Green
Write-Host "================================================================" -ForegroundColor Green
Write-Host ""
Write-Host "Archivo generado: $LogPath" -ForegroundColor Cyan
Write-Host ""
Write-Host "INFORMACION DEL LOG:" -ForegroundColor Yellow
Write-Host "- Listado completo de servicios con detalles" -ForegroundColor White
Write-Host "- Servicios comunmente innecesarios marcados" -ForegroundColor White
Write-Host "- Servicios de telemetria identificados" -ForegroundColor White
Write-Host "- Servicios actualmente en ejecucion" -ForegroundColor White
Write-Host "- Servicios desactivados" -ForegroundColor White
Write-Host ""
Write-Host "USA LOS 'Nombre del Servicio' (no el 'Nombre para Mostrar')" -ForegroundColor Yellow
Write-Host "en el script de limpieza para desactivar servicios." -ForegroundColor Yellow
Write-Host ""
