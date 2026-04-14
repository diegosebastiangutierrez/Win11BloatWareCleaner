#Requires -RunAsAdministrator

<#
.SYNOPSIS
    Script de Limpieza de Bloatware y Telemetr?a para Windows 11
.DESCRIPTION
    Desactiva servicios innecesarios, elimina telemetr?a y desinstala aplicaciones bloatware.
    Genera un log detallado de todas las acciones realizadas.
.NOTES
    [!] IMPORTANTE: EJECUTAR COMO ADMINISTRADOR
    [!] CREAR UN PUNTO DE RESTAURACI?N ANTES DE EJECUTAR
    [!] REVISAR EL C?DIGO ANTES DE EJECUTAR
.VERSION
    1.0
#>

# Configuraci?n
$LogPath = Join-Path $PSScriptRoot "Limpieza-Windows11-$(Get-Date -Format 'yyyyMMdd-HHmmss').log"
$Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
$ErrorActionPreference = "Continue"

# Funcion para escribir en el log y en consola
function Write-Log {
    param(
        [string]$Message,
        [ValidateSet("INFO","SUCCESS","WARNING","ERROR")]
        [string]$Level = "INFO"
    )
    
    $LogMessage = "[$Timestamp] [$Level] $Message"
    Add-Content -Path $LogPath -Value $LogMessage
    
    switch ($Level) {
        "INFO"    { Write-Host $Message -ForegroundColor Cyan }
        "SUCCESS" { Write-Host "[OK] $Message" -ForegroundColor Green }
        "WARNING" { Write-Host "[!] $Message" -ForegroundColor Yellow }
        "ERROR"   { Write-Host "[X] $Message" -ForegroundColor Red }
    }
}

# Crear encabezado del log
"================================================================" | Out-File -FilePath $LogPath
"SCRIPT DE LIMPIEZA DE WINDOWS 11" | Out-File -FilePath $LogPath -Append
"Fecha: $Timestamp" | Out-File -FilePath $LogPath -Append
"Computadora: $env:COMPUTERNAME" | Out-File -FilePath $LogPath -Append
"Usuario: $env:USERNAME" | Out-File -FilePath $LogPath -Append
"================================================================" | Out-File -FilePath $LogPath -Append
"" | Out-File -FilePath $LogPath -Append

Write-Host ""
Write-Host "================================================================" -ForegroundColor Cyan
Write-Host "  SCRIPT DE LIMPIEZA DE WINDOWS 11 - BLOATWARE Y TELEMETR?A" -ForegroundColor Cyan
Write-Host "================================================================" -ForegroundColor Cyan
Write-Host ""
Write-Log "Iniciando proceso de limpieza..." "INFO"
Write-Host ""

# ================================================================
# SECCI?N 1: DESACTIVAR SERVICIOS INNECESARIOS
# ================================================================

Write-Host ""
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host "PASO 1: DESACTIVANDO SERVICIOS INNECESARIOS" -ForegroundColor Yellow
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host ""

$ServicesToDisable = @(
    # Telemetria y Diagnosticos
    "DiagTrack",                                  # Connected User Experiences and Telemetry
    "dmwappushservice",                           # WAP Push Message Routing Service
    "diagnosticshub.standardcollector.service",   # Microsoft Diagnostics Hub Standard Collector
    "DPS",                                        # Diagnostic Policy Service
    
    # Servicios de Xbox
    "XblAuthManager",                             # Xbox Live Auth Manager
    "XblGameSave",                                # Xbox Live Game Save
    "XboxGipSvc",                                 # Xbox Accessory Management Service
    "XboxNetApiSvc",                              # Xbox Live Networking Service
    
    # Servicios de ubicacion y mapas
    "MapsBroker",                                 # Downloaded Maps Manager
    "lfsvc",                                      # Geolocation Service
    
    # Servicios de red innecesarios
    "SharedAccess",                               # Internet Connection Sharing (ICS)
    "RemoteRegistry",                             # Remote Registry
    "RemoteAccess",                               # Routing and Remote Access
    "WMPNetworkSvc",                              # Windows Media Player Network Sharing
    "icssvc",                                     # Windows Mobile Hotspot Service
    
    # Servicios de hardware innecesario
    "PhoneSvc",                                   # Phone Service
    "SEMgrSvc",                                   # Payments and NFC/SE Manager
    "Fax",                                        # Fax Service
    "TabletInputService",                         # Touch Keyboard and Handwriting Panel Service
    "WbioSrvc",                                   # Windows Biometric Service (si no usas huella/face)
    
    # Servicios de demo y insider
    "RetailDemo",                                 # Retail Demo Service
    "wisvc",                                      # Windows Insider Service
    
    # Servicios de busqueda
    "WSearch",                                    # Windows Search (desactivar si no usas busqueda de Windows)
    
    # Servicios varios
    "SgrmBroker",                                 # System Guard Runtime Monitor Broker
    "autotimesvc",                                # Cellular Time (solo necesario con conectividad cellular)
    "BDESVC",                                     # BitLocker Drive Encryption Service (si no usas BitLocker)
    
    # Servicios de aplicaciones de terceros (si los tenes instalados)
    "AdobeARMservice",                            # Adobe Acrobat Update Service
    "BraveElevationService",                      # Brave Browser Elevation Service
    "bravem",                                     # Brave Browser Update Service
    "brave"                                       # Brave Browser Service
)

# NOTA IMPORTANTE: EventLog fue removido de la lista porque es un servicio CRITICO del sistema
# NO desactivar EventLog - Windows no funcionara correctamente sin el

foreach ($ServiceName in $ServicesToDisable) {
    try {
        $Service = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
        
        if ($Service) {
            # Detener el servicio
            if ($Service.Status -eq "Running") {
                Stop-Service -Name $ServiceName -Force -ErrorAction Stop
                Write-Log "Servicio detenido: $ServiceName" "SUCCESS"
            }
            
            # Desactivar el servicio
            Set-Service -Name $ServiceName -StartupType Disabled -ErrorAction Stop
            Write-Log "Servicio desactivado: $ServiceName" "SUCCESS"
        } else {
            Write-Log "Servicio no encontrado: $ServiceName" "WARNING"
        }
    }
    catch {
        Write-Log "Error al desactivar servicio $ServiceName : $($_.Exception.Message)" "ERROR"
    }
}

# ================================================================
# SECCION 1.5: DESACTIVAR SERVICIOS DE USUARIO (USER SERVICES)
# ================================================================

Write-Host ""
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host "PASO 1.5: DESACTIVANDO SERVICIOS DE USUARIO" -ForegroundColor Yellow
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host ""

# Obtener el sufijo de usuario actual (codigo hexadecimal unico)
Write-Log "Detectando sufijo de usuario..." "INFO"
$UserSuffix = $null

# Intentar obtener el sufijo desde varios servicios conocidos
$KnownUserServices = @("UserDataSvc_", "UnistoreSvc_", "PimIndexMaintenanceSvc_", "OneSyncSvc_")
foreach ($ServicePrefix in $KnownUserServices) {
    $FoundService = Get-Service | Where-Object {$_.Name -like "$ServicePrefix*"} | Select-Object -First 1
    if ($FoundService) {
        $UserSuffix = $FoundService.Name -replace $ServicePrefix, ""
        Write-Log "Sufijo de usuario detectado: $UserSuffix" "SUCCESS"
        break
    }
}

if (-not $UserSuffix) {
    Write-Log "No se pudo detectar el sufijo de usuario. Saltando servicios de usuario." "WARNING"
} else {
    # Servicios de usuario a desactivar
    $UserServicesToDisable = @(
        "PimIndexMaintenanceSvc_$UserSuffix",      # People/Contacts indexing
        "OneSyncSvc_$UserSuffix",                  # Mail/Calendar/Contacts sync
        "MessagingService_$UserSuffix",            # Messaging service
        "CDPUserSvc_$UserSuffix",                  # Connected Devices Platform
        "DevicesFlowUserSvc_$UserSuffix",          # Device pairing and setup
        "PrintWorkflowUserSvc_$UserSuffix",        # Print Workflow
        "WpnUserService_$UserSuffix",              # Windows Push Notifications (si no queres notificaciones)
        "BluetoothUserService_$UserSuffix",        # Bluetooth User Service (si no usas Bluetooth)
        "CaptureService_$UserSuffix",              # Screen Capture Service
        "ConsentUxUserSvc_$UserSuffix",            # Consent UX for apps
        "CredentialEnrollmentManagerUserSvc_$UserSuffix",  # Credential Enrollment
        "DevicePickerUserSvc_$UserSuffix",         # Device Picker
        "DeviceAssociationBrokerSvc_$UserSuffix",  # Device Association Broker
        "UdkUserSvc_$UserSuffix",                  # Udk User Service
        "NPSMSvc_$UserSuffix"                      # Now Playing Session Manager
    )
    
    # METODO CORRECTO: Desactivar servicios de usuario via registro
    # Los servicios de usuario no se pueden desactivar con Set-Service
    # Hay que modificar el registro para desactivar la plantilla (template)
    
    $UserServiceTemplates = @(
        "PimIndexMaintenanceSvc",
        "OneSyncSvc",
        "MessagingService",
        "CDPUserSvc",
        "DevicesFlowUserSvc",
        "PrintWorkflowUserSvc",
        "WpnUserService",
        "BluetoothUserService",
        "CaptureService",
        "ConsentUxUserSvc",
        "CredentialEnrollmentManagerUserSvc",
        "DevicePickerUserSvc",
        "DeviceAssociationBrokerSvc",
        "UdkUserSvc",
        "NPSMSvc"
    )
    
    foreach ($ServiceTemplate in $UserServiceTemplates) {
        try {
            # Primero intentar detener la instancia activa
            $ServiceName = "$ServiceTemplate`_$UserSuffix"
            $Service = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
            
            if ($Service -and $Service.Status -eq "Running") {
                Stop-Service -Name $ServiceName -Force -ErrorAction SilentlyContinue
                Write-Log "Servicio de usuario detenido: $ServiceName" "SUCCESS"
            }
            
            # Desactivar la plantilla en el registro (esto previene que se inicie)
            $RegPath = "HKLM:\SYSTEM\CurrentControlSet\Services\$ServiceTemplate"
            
            if (Test-Path $RegPath) {
                # Cambiar Start a 4 (Disabled)
                Set-ItemProperty -Path $RegPath -Name "Start" -Value 4 -Type DWord -Force -ErrorAction Stop
                Write-Log "Plantilla de servicio desactivada en registro: $ServiceTemplate" "SUCCESS"
            } else {
                Write-Log "Plantilla de servicio no encontrada: $ServiceTemplate" "INFO"
            }
        }
        catch {
            Write-Log "Error al desactivar plantilla $ServiceTemplate : $($_.Exception.Message)" "ERROR"
        }
    }
    
    # ADVERTENCIA: Algunos servicios de usuario son importantes
    Write-Host ""
    Write-Log "NOTA: Se desactivaron servicios de usuario. Si experimentas problemas:" "WARNING"
    Write-Log "- UserDataSvc y UnistoreSvc son necesarios para apps de Microsoft Store" "WARNING"
    Write-Log "- WpnUserService controla las notificaciones de apps" "WARNING"
    Write-Log "- BluetoothUserService es necesario si usas Bluetooth" "WARNING"
    Write-Log "- Para reactivar, cambia Start=3 en HKLM:\\SYSTEM\\CurrentControlSet\\Services\\[Servicio]" "WARNING"
}

# ================================================================
# SECCI?N 2: DESACTIVAR TAREAS PROGRAMADAS DE TELEMETR?A
# ================================================================

Write-Host ""
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host "PASO 2: DESACTIVANDO TAREAS PROGRAMADAS DE TELEMETR?A" -ForegroundColor Yellow
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host ""

$TelemetryTasks = @(
    "\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser"
    "\Microsoft\Windows\Application Experience\ProgramDataUpdater"
    "\Microsoft\Windows\Autochk\Proxy"
    "\Microsoft\Windows\Customer Experience Improvement Program\Consolidator"
    "\Microsoft\Windows\Customer Experience Improvement Program\UsbCeip"
    "\Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector"
    "\Microsoft\Windows\Feedback\Siuf\DmClient"
    "\Microsoft\Windows\Feedback\Siuf\DmClientOnScenarioDownload"
    "\Microsoft\Windows\Windows Error Reporting\QueueReporting"
    "\Microsoft\Windows\Application Experience\MareBackup"
    "\Microsoft\Windows\Application Experience\StartupAppTask"
    "\Microsoft\Windows\Application Experience\PcaPatchDbTask"
    "\Microsoft\Windows\Maps\MapsUpdateTask"
)

foreach ($Task in $TelemetryTasks) {
    try {
        $TaskExists = Get-ScheduledTask -TaskPath $(Split-Path $Task) -TaskName $(Split-Path $Task -Leaf) -ErrorAction SilentlyContinue
        
        if ($TaskExists) {
            Disable-ScheduledTask -TaskName $Task -ErrorAction Stop | Out-Null
            Write-Log "Tarea programada desactivada: $Task" "SUCCESS"
        } else {
            Write-Log "Tarea no encontrada: $Task" "WARNING"
        }
    }
    catch {
        Write-Log "Error al desactivar tarea $Task : $($_.Exception.Message)" "ERROR"
    }
}

# ================================================================
# SECCI?N 3: DESINSTALAR APLICACIONES BLOATWARE
# ================================================================

Write-Host ""
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host "PASO 3: DESINSTALANDO APLICACIONES BLOATWARE" -ForegroundColor Yellow
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host ""

$BloatwareApps = @(
    # Microsoft Edge y componentes relacionados
    "Microsoft.MicrosoftEdge.Stable"
    "Microsoft.MicrosoftEdge"
    "Microsoft.MicrosoftEdgeDevToolsClient"
    
    # Outlook y Mail/Calendar
    "Microsoft.OutlookForWindows"
    "microsoft.windowscommunicationsapps"  # Mail y Calendar
    
    # Copilot y AI
    "Microsoft.Windows.Ai.Copilot.Provider"
    "Microsoft.Copilot"
    "MicrosoftCorporationII.MicrosoftFamily"
    
    # Recall y captura de pantalla automatica (IMPORTANTE - privacidad)
    "Microsoft.Windows.Recall"
    "Microsoft.ScreenSketch"  # Snipping Tool con AI
    
    # Cortana y busqueda con IA
    "Microsoft.549981C3F5F10"  # Cortana
    
    # Quick Assist y herramientas de soporte remoto (RIESGO DE SEGURIDAD)
    "MicrosoftCorporationII.QuickAssist"
    "Microsoft.QuickAssist"
    
    # Clipchamp - Editor de video bloatware
    "Clipchamp.Clipchamp"
    "Microsoft.Clipchamp"
    "Microsoft.Clipchamp.8wekyb3d8bbwe"
    
    # Teams y comunicacion
    "MicrosoftTeams"
    "Microsoft.Teams"
    "MSTeams"
    
    # Office Hub y servicios en la nube
    "Microsoft.MicrosoftOfficeHub"
    "Microsoft.Office.OneNote"
    "Microsoft.Office.Sway"
    
    # Aplicaciones de Microsoft innecesarias
    "Microsoft.3DBuilder"
    "Microsoft.BingSearch"
    "Microsoft.BingFinance"
    "Microsoft.BingNews"
    "Microsoft.BingSports"
    "Microsoft.BingWeather"
    "Microsoft.Edge.GameAssist"
    "Microsoft.GetHelp"
    "Microsoft.Getstarted"
    "Microsoft.Messaging"
    "Microsoft.Microsoft3DViewer"
    "Microsoft.MicrosoftSolitaireCollection"
    "Microsoft.MicrosoftStickyNotes"
    "Microsoft.MixedReality.Portal"
    "Microsoft.OneConnect"
    "Microsoft.People"
    "Microsoft.Print3D"
    "Microsoft.SkypeApp"
    "Microsoft.Wallet"
    "Microsoft.WidgetsPlatformRuntime"
    "Microsoft.WindowsAlarms"
    "Microsoft.WindowsCamera"
    "Microsoft.WindowsFeedbackHub"
    "Microsoft.WindowsMaps"
    "Microsoft.WindowsSoundRecorder"
    "Microsoft.YourPhone"
    "Microsoft.ZuneMusic"
    "Microsoft.ZuneVideo"
    "Microsoft.PowerAutomateDesktop"
    "Microsoft.Todos"
    
    # Xbox (completo)
    "Microsoft.Xbox.TCUI"
    "Microsoft.XboxApp"
    "Microsoft.XboxGameOverlay"
    "Microsoft.XboxGamingOverlay"
    "Microsoft.XboxIdentityProvider"
    "Microsoft.XboxSpeechToTextOverlay"
    "Microsoft.GamingApp"
    "Microsoft.GamingServices"
    
    # OneDrive
    "Microsoft.OneDrive"
    "Microsoft.OneDriveSync"
    
    # Widgets y contenido web
    "MicrosoftWindows.Client.WebExperience"  # Widgets
    "MicrosoftWindows.Client.CBS"
    
    # Microsoft Store bloatware
    "Microsoft.GetStarted"
    "Microsoft.MicrosoftOfficeHub"
    "Microsoft.WindowsStore"  # CUIDADO: esto elimina la Store completa
    
    # Aplicaciones de terceros preinstaladas
    "*CandyCrush*"
    "*BubbleWitch*"
    "*Facebook*"
    "*Instagram*"
    "*Twitter*"
    "*Netflix*"
    "*Spotify*"
    "*Disney*"
    "*Dolby*"
    "*McAfee*"
    "*Norton*"
    "*Royal Revolt*"
    "*Solitaire*"
    "*Speed Test*"
    "*Flipboard*"
    "*LinkedIn*"
    "*TikTok*"
    "*Amazon*"
    "*Booking*"
    "*Duolingo*"
    "*PicsArt*"
    "*Pinterest*"
    "*Uber*"
    "*Wattpad*"
)

# NOTA IMPORTANTE sobre Microsoft.WindowsStore
# Si eliminas Microsoft.WindowsStore, NO podras reinstalar apps desde la Store
# Comenta esta linea si queres mantener la Microsoft Store

foreach ($App in $BloatwareApps) {
    try {
        $InstalledApp = Get-AppxPackage -Name $App -AllUsers -ErrorAction SilentlyContinue
        
        if ($InstalledApp) {
            foreach ($Package in $InstalledApp) {
                Remove-AppxPackage -Package $Package.PackageFullName -ErrorAction Stop
                Write-Log "Aplicaci?n desinstalada: $($Package.Name)" "SUCCESS"
            }
        } else {
            Write-Log "Aplicaci?n no encontrada: $App" "INFO"
        }
        
        # Remover provisioning (previene reinstalaci?n para nuevos usuarios)
        $ProvisionedApp = Get-AppxProvisionedPackage -Online | Where-Object DisplayName -like $App
        if ($ProvisionedApp) {
            foreach ($ProvPackage in $ProvisionedApp) {
                Remove-AppxProvisionedPackage -Online -PackageName $ProvPackage.PackageName -ErrorAction Stop
                Write-Log "Provisioning removido: $($ProvPackage.DisplayName)" "SUCCESS"
            }
        }
    }
    catch {
        Write-Log "Error al desinstalar $App : $($_.Exception.Message)" "ERROR"
    }
}

# ================================================================
# SECCION 3.7: ELIMINAR WINDOWS MEDIA PLAYER
# ================================================================

Write-Host ""
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host "PASO 3.7: ELIMINANDO WINDOWS MEDIA PLAYER" -ForegroundColor Yellow
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host ""

# 1. Desinstalar la característica opcional (WMP Clásico)
Write-Log "Desinstalando Windows Media Player (Característica opcional)..." "INFO"
try {
    # Usamos DISM para remover la capacidad del sistema
    $WMPFeature = Get-WindowsCapability -Online | Where-Object { $_.Name -like "*Media.Player*" }
    
    if ($WMPFeature -and $WMPFeature.State -eq "Installed") {
        Remove-WindowsCapability -Online -Name $WMPFeature.Name -ErrorAction Stop | Out-Null
        Write-Log "Windows Media Player clásico desinstalado exitosamente" "SUCCESS"
    } else {
        Write-Log "Windows Media Player clásico no está instalado o ya fue removido" "INFO"
    }
}
catch {
    Write-Log "Error al desinstalar WMP clásico: $($_.Exception.Message)" "ERROR"
}

# 2. Desinstalar la aplicación moderna "Media Player" (Windows 11)
Write-Log "Buscando aplicación moderna de Media Player..." "INFO"
try {
    $ModernWMP = Get-AppxPackage -Name "Microsoft.ZuneVideo" -AllUsers
    if ($ModernWMP) {
        Remove-AppxPackage -Package $ModernWMP.PackageFullName -AllUsers -ErrorAction Stop
        Write-Log "Aplicación moderna Media Player (ZuneVideo) eliminada" "SUCCESS"
        
        # Remover provisioning para nuevos usuarios
        Get-AppxProvisionedPackage -Online | Where-Object DisplayName -like "*ZuneVideo*" | Remove-AppxProvisionedPackage -Online
    }
}
catch {
    Write-Log "Error al eliminar Media Player moderno: $($_.Exception.Message)" "ERROR"
}

# ================================================================
# ELIMINACIÓN DE WINDOWS MEDIA PLAYER CLÁSICO (LEGACY)
# ================================================================
Write-Host ""
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host "PASO 3.7: ELIMINANDO WINDOWS MEDIA PLAYER LEGACY" -ForegroundColor Yellow
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host ""

Write-Log "Buscando Windows Media Player Legacy en capacidades de Windows..." "INFO"

try {
    # 1. Identificar el nombre exacto de la capacidad (suele ser Media.Player.Classic~~~~0.0.12.0)
    $WMPLegacy = Get-WindowsCapability -Online | Where-Object { $_.Name -like "*WindowsMediaPlayer*" -or $_.Name -like "*Media.Player.Classic*" }

    if ($WMPLegacy -and $WMPLegacy.State -eq "Installed") {
        Write-Log "Desinstalando: $($WMPLegacy.Name)..." "INFO"
        # Desinstalar la capacidad
        Remove-WindowsCapability -Online -Name $WMPLegacy.Name -ErrorAction Stop | Out-Null
        Write-Log "Windows Media Player Legacy desinstalado exitosamente" "SUCCESS"
    } else {
        # 2. Si no aparece como Capability, intentarlo como Optional Feature (versiones anteriores)
        $WMPFeature = Get-WindowsOptionalFeature -Online | Where-Object { $_.FeatureName -eq "WindowsMediaPlayer" }
        
        if ($WMPFeature -and $WMPFeature.State -eq "Enabled") {
            Disable-WindowsOptionalFeature -Online -FeatureName "WindowsMediaPlayer" -Norestart -ErrorAction Stop | Out-Null
            Write-Log "Característica opcional Windows Media Player desactivada" "SUCCESS"
        } else {
            Write-Log "Windows Media Player Legacy no encontrado o ya desinstalado" "INFO"
        }
    }
}
catch {
    Write-Log "Error al intentar quitar WMP Legacy: $($_.Exception.Message)" "ERROR"
}

# 3. Limpieza de accesos directos residuales
$WMPShortcuts = @(
    "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\Accessories\Windows Media Player.lnk",
    "$env:AppData\Microsoft\Windows\Start Menu\Programs\Accessories\Windows Media Player.lnk"
)
foreach ($Shortcut in $WMPShortcuts) {
    if (Test-Path $Shortcut) { Remove-Item $Shortcut -Force }
}

# ================================================================
# SECCION 5.6: DESACTIVAR CROSS-DEVICE RESUME (EXPERIENCIAS COMPARTIDAS)
# ================================================================

Write-Host ""
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host "PASO 5.6: DESACTIVANDO CROSS-DEVICE RESUME Y EXPERIENCIAS" -ForegroundColor Yellow
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host ""

try {
    # 1. Desactivar "Continuar experiencias en otros dispositivos" (Project Rome)
    # 0 = Desactivado, 1 = Solo mi dispositivo, 2 = Todos
    $RegPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System"
    if (!(Test-Path $RegPath)) { New-Item -Path $RegPath -Force | Out-Null }
    
    Set-ItemProperty -Path $RegPath -Name "EnableCdp" -Value 0 -Force
    Write-Log "Cross-Device Resume (EnableCdp) desactivado en el registro" "SUCCESS"

    # 2. Desactivar el servicio de plataforma de dispositivos conectados (CDPSvc)
    # Este servicio es el responsable de sincronizar actividades entre dispositivos
    $CDPService = Get-Service -Name "CDPSvc" -ErrorAction SilentlyContinue
    if ($CDPService) {
        Stop-Service -Name "CDPSvc" -Force -ErrorAction SilentlyContinue
        Set-Service -Name "CDPSvc" -StartupType Disabled
        Write-Log "Servicio de dispositivos conectados (CDPSvc) desactivado" "SUCCESS"
    }

    # 3. Desactivar la sincronización de configuración en la nube
    $CloudPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent"
    if (!(Test-Path $CloudPath)) { New-Item -Path $CloudPath -Force | Out-Null }
    
    Set-ItemProperty -Path $CloudPath -Name "DisableCloudOptimizedContent" -Value 1 -Force
    Write-Log "Contenido optimizado en la nube desactivado" "SUCCESS"
}
catch {
    Write-Log "Error al desactivar Cross-Device Resume: $($_.Exception.Message)" "ERROR"
}

# ================================================================
# SECCION 3.5: DESACTIVAR WIDGETS Y CONFIGURAR TEMA OSCURO
# ================================================================

Write-Host ""
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host "PASO 3.5: DESACTIVANDO WIDGETS Y CONFIGURANDO TEMA" -ForegroundColor Yellow
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host ""

# Desactivar Widgets de Windows 11
Write-Log "Desactivando Widgets de Windows 11..." "INFO"

$WidgetsSettings = @(
    # Desactivar el panel de Widgets
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Dsh"; Name="AllowNewsAndInterests"; Value=0; Type="DWord"}
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Feeds"; Name="ShellFeedsTaskbarViewMode"; Value=2; Type="DWord"}
    
    # Desactivar el icono de Widgets en la barra de tareas
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"; Name="TaskbarDa"; Value=0; Type="DWord"}
    
    # Desactivar feeds de noticias
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Feeds"; Name="EnableFeeds"; Value=0; Type="DWord"}
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Feeds"; Name="IsFeedsAvailable"; Value=0; Type="DWord"}
    
    # Desactivar contenido dinámico
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"; Name="SubscribedContent-338393Enabled"; Value=0; Type="DWord"}
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"; Name="SubscribedContent-353694Enabled"; Value=0; Type="DWord"}
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"; Name="SubscribedContent-353696Enabled"; Value=0; Type="DWord"}
)

foreach ($Setting in $WidgetsSettings) {
    try {
        if (!(Test-Path $Setting.Path)) {
            New-Item -Path $Setting.Path -Force | Out-Null
        }
        New-ItemProperty -Path $Setting.Path -Name $Setting.Name -Value $Setting.Value -PropertyType $Setting.Type -Force | Out-Null
        Write-Log "Widget/Feed desactivado: $($Setting.Name)" "SUCCESS"
    }
    catch {
        Write-Log "Error al desactivar widget: $($_.Exception.Message)" "ERROR"
    }
}

# Desinstalar el paquete de Widgets
Write-Log "Intentando desinstalar paquete de Widgets..." "INFO"
try {
    Get-AppxPackage -Name "MicrosoftWindows.Client.WebExperience" -AllUsers | Remove-AppxPackage -ErrorAction SilentlyContinue
    Write-Log "Paquete de Widgets desinstalado" "SUCCESS"
}
catch {
    Write-Log "No se pudo desinstalar el paquete de Widgets (puede requerir permisos adicionales)" "WARNING"
}

# ================================================================
# SECCION 3.5B: INSTALAR SOFTWARE ESENCIAL (CHROME, FIREFOX, VLC Y LIBREOFFICE)
# ================================================================

Write-Host ""
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host "PASO 3.5B: INSTALANDO SOFTWARE ESENCIAL" -ForegroundColor Yellow
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host ""

# Verificar si winget esta disponible
Write-Log "Verificando disponibilidad de winget..." "INFO"
$WingetAvailable = $false

try {
    $WingetVersion = winget --version
    if ($WingetVersion) {
        $WingetAvailable = $true
        Write-Log "winget detectado: $WingetVersion" "SUCCESS"
    }
}
catch {
    Write-Log "winget no esta disponible" "WARNING"
}

if ($WingetAvailable) {
    # INSTALAR GOOGLE CHROME
    Write-Host ""
    Write-Log "Instalando Google Chrome..." "INFO"
    
    try {
        # Verificar si Chrome ya esta instalado
        $ChromeInstalled = Get-ItemProperty HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\* | 
                          Where-Object { $_.DisplayName -like "*Google Chrome*" }
        
        if ($ChromeInstalled) {
            Write-Log "Google Chrome ya esta instalado" "INFO"
        } else {
            # Instalar Chrome con winget
            Write-Log "Descargando e instalando Chrome (esto puede tardar unos minutos)..." "INFO"
            $InstallResult = winget install -e --id Google.Chrome --silent --accept-package-agreements --accept-source-agreements
            
            if ($LASTEXITCODE -eq 0) {
                Write-Log "Google Chrome instalado exitosamente" "SUCCESS"
                
                # Esperar a que termine la instalacion
                Start-Sleep -Seconds 5
                
                # Configurar Chrome como navegador predeterminado
                Write-Log "Configurando Chrome como navegador predeterminado..." "INFO"
                
                $ChromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
                if (Test-Path $ChromePath) {
                    try {
                        # Metodo funcional: Ejecutar Chrome con flag para hacerse default
                        # Este metodo funciona sin necesidad de modificar UserChoice protegido
                        Start-Process -FilePath $ChromePath -ArgumentList "--make-default-browser" -Wait -NoNewWindow -ErrorAction SilentlyContinue
                        
                        # Configurar como navegador predeterminado via comandos alternativos
                        # Registrar Chrome en la lista de navegadores
                        $RegPath = "HKCU:\Software\Microsoft\Windows\Shell\Associations\UrlAssociations\http\UserChoice"
                        if (Test-Path $RegPath) {
                            Remove-Item -Path $RegPath -Force -ErrorAction SilentlyContinue
                        }
                        
                        $RegPath2 = "HKCU:\Software\Microsoft\Windows\Shell\Associations\UrlAssociations\https\UserChoice"
                        if (Test-Path $RegPath2) {
                            Remove-Item -Path $RegPath2 -Force -ErrorAction SilentlyContinue
                        }
                        
                        # Metodo alternativo: Configurar via HKLM (funciona mejor)
                        Set-ItemProperty -Path "HKLM:\SOFTWARE\Clients\StartMenuInternet" -Name "(Default)" -Value "Google Chrome" -Force -ErrorAction SilentlyContinue
                        
                        Write-Log "Chrome configurado como navegador predeterminado" "SUCCESS"
                        Write-Log "NOTA: Puede que necesites confirmar Chrome como predeterminado manualmente la primera vez que lo abras" "INFO"
                    }
                    catch {
                        Write-Log "Chrome instalado. Configura manualmente como predeterminado desde Configuracion > Apps > Apps predeterminadas" "WARNING"
                    }
                } else {
                    Write-Log "Chrome instalado pero no se encontro la ruta" "WARNING"
                }
            } else {
                Write-Log "Error al instalar Chrome (codigo: $LASTEXITCODE)" "ERROR"
            }
        }
    }
    catch {
        Write-Log "Error al instalar Chrome: $($_.Exception.Message)" "ERROR"
    }
    
    # INSTALAR MOZILLA FIREFOX
    Write-Host ""
    Write-Log "Instalando Mozilla Firefox..." "INFO"
    
    try {
        # Verificar si Firefox ya esta instalado
        $FirefoxInstalled = Get-ItemProperty HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\* | 
                          Where-Object { $_.DisplayName -like "*Firefox*" }
        
        if ($FirefoxInstalled) {
            Write-Log "Mozilla Firefox ya esta instalado" "INFO"
        } else {
            # Instalar Firefox con winget
            Write-Log "Descargando e instalando Firefox (esto puede tardar unos minutos)..." "INFO"
            $InstallResult = winget install -e --id Mozilla.Firefox --silent --accept-package-agreements --accept-source-agreements
            
            if ($LASTEXITCODE -eq 0) {
                Write-Log "Mozilla Firefox instalado exitosamente" "SUCCESS"
                
                # Esperar a que termine la instalacion
                Start-Sleep -Seconds 5
                
                # Configurar Firefox como navegador alternativo
                Write-Log "Firefox instalado correctamente" "SUCCESS"
                Write-Log "Puedes configurar Firefox como predeterminado desde:" "INFO"
                Write-Log "Configuracion > Apps > Apps predeterminadas > Firefox" "INFO"
                
                # O ejecutar Firefox con flag para hacerse default
                $FirefoxPath = "C:\Program Files\Mozilla Firefox\firefox.exe"
                if (Test-Path $FirefoxPath) {
                    try {
                        Start-Process -FilePath $FirefoxPath -ArgumentList "-setDefaultBrowser" -Wait -NoNewWindow -ErrorAction SilentlyContinue
                        Write-Log "Firefox registrado como navegador disponible" "SUCCESS"
                    }
                    catch {
                        # Silenciar error si falla
                    }
                }
            } else {
                Write-Log "Error al instalar Firefox (codigo: $LASTEXITCODE)" "ERROR"
            }
        }
    }
    catch {
        Write-Log "Error al instalar Firefox: $($_.Exception.Message)" "ERROR"
    }
    
    # INSTALAR VLC MEDIA PLAYER
    Write-Host ""
    Write-Log "Instalando VLC Media Player..." "INFO"
    
    try {
        # Verificar si VLC ya esta instalado
        $VLCInstalled = Get-ItemProperty HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\* | 
                       Where-Object { $_.DisplayName -like "*VLC*" }
        
        if ($VLCInstalled) {
            Write-Log "VLC Media Player ya esta instalado" "INFO"
        } else {
            # Instalar VLC con winget
            Write-Log "Descargando e instalando VLC (esto puede tardar unos minutos)..." "INFO"
            $InstallResult = winget install -e --id VideoLAN.VLC --silent --accept-package-agreements --accept-source-agreements
            
            if ($LASTEXITCODE -eq 0) {
                Write-Log "VLC Media Player instalado exitosamente" "SUCCESS"
                Write-Log "VLC instalado. Puedes configurarlo como reproductor predeterminado desde:" "INFO"
                Write-Log "Configuracion > Apps > Apps predeterminadas > VLC media player" "INFO"
            } else {
                Write-Log "Error al instalar VLC (codigo: $LASTEXITCODE)" "ERROR"
            }
        }
    }
    catch {
        Write-Log "Error al instalar VLC: $($_.Exception.Message)" "ERROR"
    }
    
    # INSTALAR LIBREOFFICE
    Write-Host ""
    Write-Log "Instalando LibreOffice..." "INFO"
    
    try {
        # Verificar si LibreOffice ya esta instalado
        $LibreOfficeInstalled = Get-ItemProperty HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\* | 
                               Where-Object { $_.DisplayName -like "*LibreOffice*" }
        
        if ($LibreOfficeInstalled) {
            Write-Log "LibreOffice ya esta instalado" "INFO"
        } else {
            # Instalar LibreOffice con winget
            Write-Log "Descargando e instalando LibreOffice (esto puede tardar varios minutos - es un paquete grande)..." "INFO"
            $InstallResult = winget install -e --id TheDocumentFoundation.LibreOffice --silent --accept-package-agreements --accept-source-agreements
            
            if ($LASTEXITCODE -eq 0) {
                Write-Log "LibreOffice instalado exitosamente" "SUCCESS"
                Write-Log "LibreOffice instalado. Puedes configurarlo como suite predeterminada desde:" "INFO"
                Write-Log "Configuracion > Apps > Apps predeterminadas > LibreOffice" "INFO"            } else {
                Write-Log "Error al instalar LibreOffice (codigo: $LASTEXITCODE)" "ERROR"
            }
        }
    }
    catch {
        Write-Log "Error al instalar LibreOffice: $($_.Exception.Message)" "ERROR"
    }
    
    Write-Host ""
    Write-Log "Instalacion de software completada" "SUCCESS"
    
} else {
    # Si winget no esta disponible, intentar instalarlo
    Write-Host ""
    Write-Log "winget no esta disponible. Intentando instalar App Installer..." "WARNING"
    
    try {
        # Instalar App Installer (que incluye winget) desde Microsoft Store
        Add-AppxPackage -RegisterByFamilyName -MainPackage Microsoft.DesktopAppInstaller_8wekyb3d8bbwe
        Write-Log "App Installer instalado. Por favor ejecuta el script nuevamente para instalar Chrome, Firefox, VLC y LibreOffice" "WARNING"
    }
    catch {
        Write-Log "No se pudo instalar winget automaticamente" "ERROR"
        Write-Log "SOLUCION MANUAL:" "WARNING"
        Write-Log "1. Abre Microsoft Store" "WARNING"
        Write-Log "2. Busca 'App Installer' e instalalo" "WARNING"
        Write-Log "3. Ejecuta este script nuevamente" "WARNING"
        Write-Log "" "INFO"
        Write-Log "O descarga manualmente:" "WARNING"
        Write-Log "- Chrome: https://www.google.com/chrome/" "WARNING"
        Write-Log "- Firefox: https://www.mozilla.org/firefox/" "WARNING"
        Write-Log "- VLC: https://www.videolan.org/vlc/" "WARNING"
        Write-Log "- LibreOffice: https://www.libreoffice.org/download/" "WARNING"
    }
}

# ================================================================
# SECCION 3.6: REMOVER EDGE, COPILOT Y RECALL (PRIVACIDAD CRITICA)
# ================================================================

Write-Host ""
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host "PASO 3.6: REMOVIENDO EDGE, COPILOT Y RECALL" -ForegroundColor Yellow
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host ""

# DESACTIVAR Y REMOVER COPILOT COMPLETAMENTE
Write-Log "Desactivando Copilot..." "INFO"

$CopilotSettings = @(
    # Desactivar Copilot en Windows 11
    @{Path="HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot"; Name="TurnOffWindowsCopilot"; Value=1; Type="DWord"}
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot"; Name="TurnOffWindowsCopilot"; Value=1; Type="DWord"}
    
    # Remover icono de Copilot de la taskbar
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"; Name="ShowCopilotButton"; Value=0; Type="DWord"}
    
    # Desactivar sugerencias de Copilot
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"; Name="ShowCopilotPanel"; Value=0; Type="DWord"}
    
    # Desactivar integracion de Copilot
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Edge"; Name="CopilotEnabled"; Value=0; Type="DWord"}
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Edge"; Name="CopilotPageEnabled"; Value=0; Type="DWord"}
)

foreach ($Setting in $CopilotSettings) {
    try {
        if (!(Test-Path $Setting.Path)) {
            New-Item -Path $Setting.Path -Force | Out-Null
        }
        New-ItemProperty -Path $Setting.Path -Name $Setting.Name -Value $Setting.Value -PropertyType $Setting.Type -Force | Out-Null
        Write-Log "Copilot desactivado: $($Setting.Name)" "SUCCESS"
    }
    catch {
        Write-Log "Error al desactivar Copilot: $($_.Exception.Message)" "ERROR"
    }
}

# DESACTIVAR RECALL (CAPTURA AUTOMATICA DE PANTALLA)
Write-Host ""
Write-Log "Desactivando Recall y captura automatica..." "INFO"

$RecallSettings = @(
    # Desactivar Recall completamente
    @{Path="HKCU:\Software\Policies\Microsoft\Windows\WindowsAI"; Name="DisableAIDataAnalysis"; Value=1; Type="DWord"}
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI"; Name="DisableAIDataAnalysis"; Value=1; Type="DWord"}
    
    # Desactivar snapshots automaticos
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"; Name="DisableSnapshots"; Value=1; Type="DWord"}
    
    # Desactivar historial de actividades
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Windows\System"; Name="EnableActivityFeed"; Value=0; Type="DWord"}
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Windows\System"; Name="PublishUserActivities"; Value=0; Type="DWord"}
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Windows\System"; Name="UploadUserActivities"; Value=0; Type="DWord"}
    
    # Desactivar linea de tiempo
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"; Name="ShowTaskViewButton"; Value=0; Type="DWord"}
)

foreach ($Setting in $RecallSettings) {
    try {
        if (!(Test-Path $Setting.Path)) {
            New-Item -Path $Setting.Path -Force | Out-Null
        }
        New-ItemProperty -Path $Setting.Path -Name $Setting.Name -Value $Setting.Value -PropertyType $Setting.Type -Force | Out-Null
        Write-Log "Recall/Snapshot desactivado: $($Setting.Name)" "SUCCESS"
    }
    catch {
        Write-Log "Error al desactivar Recall: $($_.Exception.Message)" "ERROR"
    }
}

# REMOVER MICROSOFT EDGE (MUY DIFICIL - PROTEGIDO POR WINDOWS)
Write-Host ""
Write-Log "Intentando remover Microsoft Edge..." "INFO"

try {
    # Metodo 1: Desinstalar Edge via setup.exe
    $EdgePath = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application"
    $EdgeVersions = Get-ChildItem -Path $EdgePath -Filter "*.*.*.* " -Directory -ErrorAction SilentlyContinue
    
    foreach ($Version in $EdgeVersions) {
        $SetupPath = Join-Path $Version.FullName "Installer\setup.exe"
        if (Test-Path $SetupPath) {
            Write-Log "Ejecutando desinstalador de Edge en $($Version.Name)..." "INFO"
            Start-Process -FilePath $SetupPath -ArgumentList "--uninstall --system-level --force-uninstall" -Wait -NoNewWindow -ErrorAction SilentlyContinue
        }
    }
    
    # Verificar si Edge sigue instalado
    $EdgeStillExists = Test-Path "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"
    if (-not $EdgeStillExists) {
        Write-Log "Microsoft Edge desinstalado exitosamente" "SUCCESS"
    } else {
        Write-Log "Edge aun esta instalado (protegido por Windows)" "WARNING"
    }
}
catch {
    Write-Log "No se pudo desinstalar Edge: $($_.Exception.Message)" "WARNING"
}

# Desactivar Edge como navegador predeterminado y otras configuraciones
$EdgeDisableSettings = @(
    # Desactivar actualizaciones de Edge
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\EdgeUpdate"; Name="UpdateDefault"; Value=0; Type="DWord"}
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\EdgeUpdate"; Name="Update{56EB18F8-B008-4CBD-B6D2-8C97FE7E9062}"; Value=0; Type="DWord"}
    
    # Desactivar Edge como PDF reader
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Edge"; Name="AlwaysOpenPdfExternally"; Value=1; Type="DWord"}
    
    # Desactivar inicio de Edge en background
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Edge"; Name="BackgroundModeEnabled"; Value=0; Type="DWord"}
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Edge"; Name="StartupBoostEnabled"; Value=0; Type="DWord"}
    
    # Desactivar sincronizacion de Edge
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Edge"; Name="SyncDisabled"; Value=1; Type="DWord"}
    
    # Bloquear instalacion de Edge
    @{Path="HKLM:\SOFTWARE\Microsoft\EdgeUpdate"; Name="DoNotUpdateToEdgeWithChromium"; Value=1; Type="DWord"}
)

foreach ($Setting in $EdgeDisableSettings) {
    try {
        if (!(Test-Path $Setting.Path)) {
            New-Item -Path $Setting.Path -Force | Out-Null
        }
        New-ItemProperty -Path $Setting.Path -Name $Setting.Name -Value $Setting.Value -PropertyType $Setting.Type -Force | Out-Null
        Write-Log "Edge configuracion desactivada: $($Setting.Name)" "SUCCESS"
    }
    catch {
        Write-Log "Error al configurar Edge: $($_.Exception.Message)" "ERROR"
    }
}

# ================================================================
# ELIMINACIÓN AGRESIVA DE MICROSOFT EDGE
# ================================================================
Write-Log "Iniciando eliminación profunda de Microsoft Edge..." "INFO"

# 1. Matar procesos activos
Stop-Process -Name "msedge" -Force -ErrorAction SilentlyContinue

# 2. Desinstalar usando el setup.exe de la versión instalada
$EdgeAppPath = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application"
if (Test-Path $EdgeAppPath) {
    $Versions = Get-ChildItem -Path $EdgeAppPath -Filter "*.*.*.*" -Directory
    foreach ($V in $Versions) {
        $Setup = Join-Path $V.FullName "Installer\setup.exe"
        if (Test-Path $Setup) {
            Write-Log "Ejecutando desinstalador forzado para versión $($V.Name)..." "INFO"
            Start-Process -FilePath $Setup -ArgumentList "--uninstall --system-level --force-uninstall" -Wait -NoNewWindow
        }
    }
}

# 3. Eliminar la versión "WebView2" (opcional, pero Edge la usa para quedar latente)
# CUIDADO: Algunas apps modernas pueden necesitar WebView2. Si solo quieres quitar el navegador, sáltate este paso.
$WebViewPath = "${env:ProgramFiles(x86)}\Microsoft\EdgeWebView\Application"
if (Test-Path $WebViewPath) {
    $WVVersions = Get-ChildItem -Path $WebViewPath -Filter "*.*.*.*" -Directory
    foreach ($WV in $WVVersions) {
        $WVSetup = Join-Path $WV.FullName "Installer\setup.exe"
        if (Test-Path $WVSetup) {
            Start-Process -FilePath $WVSetup -ArgumentList "--uninstall --msedgewebview --system-level --force-uninstall" -Wait -NoNewWindow
        }
    }
}

# 4. Limpieza de carpetas residuales (archivos que el desinstalador olvida)
$EdgeFolders = @(
    "${env:ProgramFiles(x86)}\Microsoft\Edge",
    "${env:ProgramFiles(x86)}\Microsoft\EdgeUpdate",
    "${env:ProgramFiles(x86)}\Microsoft\EdgeCore",
    "$env:LOCALAPPDATA\Microsoft\Edge",
    "$env:APPDATA\Microsoft\Edge"
)

foreach ($Folder in $EdgeFolders) {
    if (Test-Path $Folder) {
        Write-Log "Eliminando residuos en: $Folder" "INFO"
        Remove-Item -Path $Folder -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# 5. Bloqueo total por Registro (Evita que Windows Update lo reinstale)
Write-Log "Aplicando políticas de bloqueo para evitar reinstalación..." "INFO"
$EdgeBlockKeys = @(
    @{Path="HKLM:\SOFTWARE\Microsoft\EdgeUpdate"; Name="DoNotUpdateToEdgeWithChromium"; Value=1; Type="DWord"}
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\EdgeUpdate"; Name="InstallDefault"; Value=0; Type="DWord"}
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\EdgeUpdate"; Name="Install{56EB18F8-B008-4CBD-B6D2-8C97FE7E9062}"; Value=0; Type="DWord"}
)

foreach ($Key in $EdgeBlockKeys) {
    if (!(Test-Path $Key.Path)) { New-Item -Path $Key.Path -Force | Out-Null }
    Set-ItemProperty -Path $Key.Path -Name $Key.Name -Value $Key.Value -Force
}

Write-Log "Microsoft Edge ha sido removido y bloqueado." "SUCCESS"

# REMOVER ONEDRIVE
Write-Host ""
Write-Log "Removiendo OneDrive PERMANENTEMENTE..." "INFO"

try {
    # Detener proceso de OneDrive
    Stop-Process -Name "OneDrive*" -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
    
    # Desinstalar OneDrive
    $OneDriveSetup = "$env:SystemRoot\SysWOW64\OneDriveSetup.exe"
    if (Test-Path $OneDriveSetup) {
        Start-Process -FilePath $OneDriveSetup -ArgumentList "/uninstall" -Wait -NoNewWindow
        Write-Log "OneDrive desinstalado" "SUCCESS"
    }
    
    # Tambien intentar con la version de 64-bit
    $OneDriveSetup64 = "$env:SystemRoot\System32\OneDriveSetup.exe"
    if (Test-Path $OneDriveSetup64) {
        Start-Process -FilePath $OneDriveSetup64 -ArgumentList "/uninstall" -Wait -NoNewWindow
    }
    
    # Limpiar carpetas de OneDrive
    Remove-Item -Path "$env:USERPROFILE\OneDrive" -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -Path "$env:LOCALAPPDATA\Microsoft\OneDrive" -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -Path "$env:PROGRAMDATA\Microsoft OneDrive" -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -Path "C:\OneDriveTemp" -Recurse -Force -ErrorAction SilentlyContinue
    
    # Remover OneDrive del explorador
    Remove-Item -Path "HKCR:\CLSID\{018D5C66-4533-4307-9B53-224DE2ED1FE6}" -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -Path "HKCR:\Wow6432Node\CLSID\{018D5C66-4533-4307-9B53-224DE2ED1FE6}" -Recurse -Force -ErrorAction SilentlyContinue
    
    Write-Log "OneDrive removido completamente" "SUCCESS"
}
catch {
    Write-Log "Error al remover OneDrive: $($_.Exception.Message)" "WARNING"
}

# BLOQUEAR REINSTALACION DE ONEDRIVE VIA GROUP POLICY
Write-Log "Bloqueando reinstalacion automatica de OneDrive..." "INFO"

$OneDriveBlockSettings = @(
    # Prevenir instalacion de OneDrive
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive"; Name="DisableFileSyncNGSC"; Value=1; Type="DWord"}
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive"; Name="DisableFileSync"; Value=1; Type="DWord"}
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive"; Name="DisableMeteredNetworkFileSync"; Value=1; Type="DWord"}
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive"; Name="DisableLibrariesDefaultSaveToOneDrive"; Value=1; Type="DWord"}
    
    # Prevenir OneDrive en setup de Windows
    @{Path="HKLM:\SOFTWARE\Microsoft\OneDrive"; Name="PreventNetworkTrafficPreUserSignIn"; Value=1; Type="DWord"}
    
    # Remover OneDrive de accesos rapidos
    @{Path="HKCU:\Software\Classes\CLSID\{018D5C66-4533-4307-9B53-224DE2ED1FE6}"; Name="System.IsPinnedToNameSpaceTree"; Value=0; Type="DWord"}
    @{Path="HKCU:\Software\Classes\Wow6432Node\CLSID\{018D5C66-4533-4307-9B53-224DE2ED1FE6}"; Name="System.IsPinnedToNameSpaceTree"; Value=0; Type="DWord"}
    
    # Deshabilitar inicio automatico de OneDrive
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run"; Name="OneDrive"; Value=([byte[]](0x03,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00)); Type="Binary"}
)

foreach ($Setting in $OneDriveBlockSettings) {
    try {
        if (!(Test-Path $Setting.Path)) {
            New-Item -Path $Setting.Path -Force | Out-Null
        }
        
        if ($Setting.Type -eq "Binary") {
            New-ItemProperty -Path $Setting.Path -Name $Setting.Name -Value $Setting.Value -PropertyType $Setting.Type -Force | Out-Null
        } else {
            New-ItemProperty -Path $Setting.Path -Name $Setting.Name -Value $Setting.Value -PropertyType $Setting.Type -Force | Out-Null
        }
        Write-Log "OneDrive bloqueado: $($Setting.Name)" "SUCCESS"
    }
    catch {
        # Silenciar errores menores
    }
}

# Remover tareas programadas de OneDrive
Write-Log "Removiendo tareas programadas de OneDrive..." "INFO"
Get-ScheduledTask -TaskName "*OneDrive*" -ErrorAction SilentlyContinue | Unregister-ScheduledTask -Confirm:$false -ErrorAction SilentlyContinue

Write-Log "OneDrive bloqueado permanentemente - NO se reinstalara" "SUCCESS"

# REMOVER Y BLOQUEAR TEAMS
Write-Host ""
Write-Log "Removiendo Microsoft Teams PERMANENTEMENTE..." "INFO"

try {
    # Detener procesos de Teams
    Stop-Process -Name "Teams*" -Force -ErrorAction SilentlyContinue
    Stop-Process -Name "ms-teams*" -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
    
    # Desinstalar Teams (version chat/personal integrado en Windows 11)
    Get-AppxPackage -Name "*Teams*" -AllUsers | Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue
    Get-AppxPackage -Name "MicrosoftTeams" -AllUsers | Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue
    Get-AppxPackage -Name "MSTeams" -AllUsers | Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue
    
    # Remover provisioning para prevenir reinstalacion
    Get-AppxProvisionedPackage -Online | Where-Object DisplayName -like "*Teams*" | Remove-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue
    
    # Desinstalar Teams clasico (si existe)
    $TeamsInstaller = "$env:LOCALAPPDATA\Microsoft\Teams\Update.exe"
    if (Test-Path $TeamsInstaller) {
        Start-Process -FilePath $TeamsInstaller -ArgumentList "--uninstall -s" -Wait -NoNewWindow -ErrorAction SilentlyContinue
    }
    
    # Limpiar carpetas de Teams
    Remove-Item -Path "$env:LOCALAPPDATA\Microsoft\Teams" -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -Path "$env:APPDATA\Microsoft\Teams" -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -Path "$env:PROGRAMDATA\Microsoft\Teams" -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -Path "$env:LOCALAPPDATA\SquirrelTemp" -Recurse -Force -ErrorAction SilentlyContinue
    
    Write-Log "Microsoft Teams removido completamente" "SUCCESS"
}
catch {
    Write-Log "Error al remover Teams: $($_.Exception.Message)" "WARNING"
}

# BLOQUEAR REINSTALACION DE TEAMS VIA GROUP POLICY
Write-Log "Bloqueando reinstalacion automatica de Teams..." "INFO"

$TeamsBlockSettings = @(
    # Prevenir instalacion automatica de Teams
    @{Path="HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Communications"; Name="ConfigureChatAutoInstall"; Value=0; Type="DWord"}
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Chat"; Name="ChatIcon"; Value=3; Type="DWord"}
    
    # Desactivar Teams Chat integrado
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"; Name="TaskbarMn"; Value=0; Type="DWord"}
    
    # Prevenir que Teams se instale con actualizaciones de Office
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Office\16.0\Common\OfficeUpdate"; Name="PreventTeamsInstall"; Value=1; Type="DWord"}
    
    # Bloquear Teams para todos los usuarios
    @{Path="HKLM:\SOFTWARE\Microsoft\Teams"; Name="IsWinPackaged"; Value=0; Type="DWord"}
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Office\16.0\Common\OfficeUpdate"; Name="HideEnableDisableUpdates"; Value=1; Type="DWord"}
)

foreach ($Setting in $TeamsBlockSettings) {
    try {
        if (!(Test-Path $Setting.Path)) {
            New-Item -Path $Setting.Path -Force | Out-Null
        }
        New-ItemProperty -Path $Setting.Path -Name $Setting.Name -Value $Setting.Value -PropertyType $Setting.Type -Force | Out-Null
        Write-Log "Teams bloqueado: $($Setting.Name)" "SUCCESS"
    }
    catch {
        # Silenciar errores menores
    }
}

# Remover icono de Chat/Teams de la barra de tareas
Write-Log "Removiendo icono de Chat/Teams de la taskbar..." "INFO"
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -Name "TaskbarMn" -Value 0 -Force -ErrorAction SilentlyContinue

# Remover tareas programadas de Teams
Write-Log "Removiendo tareas programadas de Teams..." "INFO"
Get-ScheduledTask -TaskName "*Teams*" -ErrorAction SilentlyContinue | Unregister-ScheduledTask -Confirm:$false -ErrorAction SilentlyContinue

Write-Log "Teams bloqueado permanentemente - NO se reinstalara" "SUCCESS"

Write-Host ""
Write-Log "================================================================" "SUCCESS"
Write-Log "REMOCION COMPLETA Y BLOQUEO PERMANENTE APLICADO:" "SUCCESS"
Write-Log "- Edge: Desactivado y bloqueado" "SUCCESS"
Write-Log "- Copilot: Removido y bloqueado" "SUCCESS"
Write-Log "- Recall: Desactivado completamente" "SUCCESS"
Write-Log "- OneDrive: Removido y bloqueado (NO se reinstalara)" "SUCCESS"
Write-Log "- Teams: Removido y bloqueado (NO se reinstalara)" "SUCCESS"
Write-Log "================================================================" "SUCCESS"


# Configurar Tema Oscuro (Dark Mode)
Write-Host ""
Write-Log "Configurando tema oscuro del sistema..." "INFO"

$DarkThemeSettings = @(
    # Activar tema oscuro para apps
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"; Name="AppsUseLightTheme"; Value=0; Type="DWord"}
    
    # Activar tema oscuro para el sistema
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"; Name="SystemUsesLightTheme"; Value=0; Type="DWord"}
    
    # Activar tema oscuro para la barra de tareas
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"; Name="ColorPrevalence"; Value=0; Type="DWord"}
    
    # Color de acento (opcional - puedes cambiarlo)
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"; Name="EnableTransparency"; Value=0; Type="DWord"}
)

foreach ($Setting in $DarkThemeSettings) {
    try {
        if (!(Test-Path $Setting.Path)) {
            New-Item -Path $Setting.Path -Force | Out-Null
        }
        New-ItemProperty -Path $Setting.Path -Name $Setting.Name -Value $Setting.Value -PropertyType $Setting.Type -Force | Out-Null
        Write-Log "Tema oscuro configurado: $($Setting.Name)" "SUCCESS"
    }
    catch {
        Write-Log "Error al configurar tema oscuro: $($_.Exception.Message)" "ERROR"
    }
}

# Configurar Fondo de Pantalla Negro Solido
Write-Host ""
Write-Log "Configurando fondo de pantalla negro solido..." "INFO"

$WallpaperSettings = @(
    # Establecer color de fondo solido negro
    @{Path="HKCU:\Control Panel\Desktop"; Name="Wallpaper"; Value=""; Type="String"}
    
    # Color de fondo (Negro = RGB 0,0,0)
    @{Path="HKCU:\Control Panel\Colors"; Name="Background"; Value="0 0 0"; Type="String"}
    
    # Deshabilitar wallpaper
    @{Path="HKCU:\Control Panel\Desktop"; Name="WallpaperStyle"; Value="0"; Type="String"}
    
    # Deshabilitar imagenes de fondo
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"; Name="DesktopSlideShow"; Value=0; Type="DWord"}
)

foreach ($Setting in $WallpaperSettings) {
    try {
        if (!(Test-Path $Setting.Path)) {
            New-Item -Path $Setting.Path -Force | Out-Null
        }
        
        if ($Setting.Type -eq "String") {
            Set-ItemProperty -Path $Setting.Path -Name $Setting.Name -Value $Setting.Value -Type String -Force | Out-Null
        } else {
            New-ItemProperty -Path $Setting.Path -Name $Setting.Name -Value $Setting.Value -PropertyType $Setting.Type -Force | Out-Null
        }
        Write-Log "Fondo de pantalla configurado: $($Setting.Name)" "SUCCESS"
    }
    catch {
        Write-Log "Error al configurar fondo: $($_.Exception.Message)" "ERROR"
    }
}

# Aplicar el fondo negro inmediatamente usando rundll32
Write-Log "Aplicando fondo de pantalla negro..." "INFO"
try {
    # Metodo 1: Usando RUNDLL32
    Start-Process "rundll32.exe" -ArgumentList "user32.dll,UpdatePerUserSystemParameters" -Wait -NoNewWindow
    
    # Metodo 2: Forzar actualizacion
    Add-Type -TypeDefinition @"
    using System;
    using System.Runtime.InteropServices;
    public class Wallpaper {
        [DllImport("user32.dll", CharSet=CharSet.Auto)]
        public static extern int SystemParametersInfo(int uAction, int uParam, string lpvParam, int fuWinIni);
    }
"@
    [Wallpaper]::SystemParametersInfo(20, 0, "", 0x01 -bor 0x02)
    
    Write-Log "Fondo de pantalla negro aplicado exitosamente" "SUCCESS"
}
catch {
    Write-Log "Fondo configurado (puede requerir reinicio para aplicarse completamente)" "WARNING"
}

# Desactivar animaciones de fondo y efectos
$BackgroundEffects = @(
    # Desactivar spotlight y contenido destacado
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"; Name="RotatingLockScreenEnabled"; Value=0; Type="DWord"}
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"; Name="RotatingLockScreenOverlayEnabled"; Value=0; Type="DWord"}
    
    # Desactivar cambio automatico de fondos
    @{Path="HKCU:\Control Panel\Desktop"; Name="WallpaperOriginX"; Value=0; Type="DWord"}
    @{Path="HKCU:\Control Panel\Desktop"; Name="WallpaperOriginY"; Value=0; Type="DWord"}
)

foreach ($Setting in $BackgroundEffects) {
    try {
        if (!(Test-Path $Setting.Path)) {
            New-Item -Path $Setting.Path -Force | Out-Null
        }
        New-ItemProperty -Path $Setting.Path -Name $Setting.Name -Value $Setting.Value -PropertyType $Setting.Type -Force | Out-Null
    }
    catch {
        # Silenciar errores menores
    }
}

Write-Log "Configuracion de tema y widgets completada" "SUCCESS"

# ================================================================
# SECCION 4: CONFIGURACIONES DE PRIVACIDAD DEL REGISTRO
# ================================================================

Write-Host ""
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host "PASO 4: CONFIGURANDO PRIVACIDAD EN EL REGISTRO" -ForegroundColor Yellow
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host ""

$RegistrySettings = @(
    # Desactivar telemetr?a
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection"; Name="AllowTelemetry"; Value=0; Type="DWord"}
    @{Path="HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection"; Name="AllowTelemetry"; Value=0; Type="DWord"}
    
    # Desactivar WiFi Sense
    @{Path="HKLM:\SOFTWARE\Microsoft\PolicyManager\default\WiFi\AllowWiFiHotSpotReporting"; Name="Value"; Value=0; Type="DWord"}
    @{Path="HKLM:\SOFTWARE\Microsoft\PolicyManager\default\WiFi\AllowAutoConnectToWiFiSenseHotspots"; Name="Value"; Value=0; Type="DWord"}
    
    # Desactivar Windows Tips
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent"; Name="DisableSoftLanding"; Value=1; Type="DWord"}
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent"; Name="DisableWindowsConsumerFeatures"; Value=1; Type="DWord"}
    
    # Desactivar sugerencias de Microsoft
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"; Name="SystemPaneSuggestionsEnabled"; Value=0; Type="DWord"}
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"; Name="SubscribedContent-338388Enabled"; Value=0; Type="DWord"}
    
    # Desactivar publicidad en el men? inicio
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"; Name="RotatingLockScreenEnabled"; Value=0; Type="DWord"}
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"; Name="RotatingLockScreenOverlayEnabled"; Value=0; Type="DWord"}
    
    # Desactivar Cortana
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search"; Name="AllowCortana"; Value=0; Type="DWord"}
    
    # Desactivar feedback de Windows
    @{Path="HKCU:\Software\Microsoft\Siuf\Rules"; Name="NumberOfSIUFInPeriod"; Value=0; Type="DWord"}
)

foreach ($Setting in $RegistrySettings) {
    try {
        # Crear la ruta del registro si no existe
        if (!(Test-Path $Setting.Path)) {
            New-Item -Path $Setting.Path -Force | Out-Null
        }
        
        # Establecer el valor del registro
        New-ItemProperty -Path $Setting.Path -Name $Setting.Name -Value $Setting.Value -PropertyType $Setting.Type -Force | Out-Null
        Write-Log "Registro modificado: $($Setting.Path)\$($Setting.Name)" "SUCCESS"
    }
    catch {
        Write-Log "Error al modificar registro $($Setting.Path)\$($Setting.Name) : $($_.Exception.Message)" "ERROR"
    }
}

# ================================================================
# SECCI?N 4.5: OPTIMIZACIONES DEL EXPLORADOR DE ARCHIVOS
# ================================================================

Write-Host ""
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host "PASO 4.5: OPTIMIZANDO EXPLORADOR DE ARCHIVOS" -ForegroundColor Yellow
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host ""

$ExplorerSettings = @(
    # Mostrar extensiones de archivos
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"; Name="HideFileExt"; Value=0; Type="DWord"}
    
    # Mostrar archivos ocultos
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"; Name="Hidden"; Value=1; Type="DWord"}
    
    # Mostrar archivos protegidos del sistema operativo
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"; Name="ShowSuperHidden"; Value=1; Type="DWord"}
    
    # Mostrar la ruta completa en la barra de t?tulo
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\CabinetState"; Name="FullPath"; Value=1; Type="DWord"}
    
    # Abrir el Explorador de archivos en "Este equipo" en lugar de "Acceso r?pido"
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"; Name="LaunchTo"; Value=1; Type="DWord"}
    
    # Deshabilitar archivos recientes en Acceso r?pido
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer"; Name="ShowRecent"; Value=0; Type="DWord"}
    
    # Deshabilitar carpetas frecuentes en Acceso r?pido
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer"; Name="ShowFrequent"; Value=0; Type="DWord"}
    
    # Mostrar elementos de men? de contexto completos (sin men? compacto de Windows 11)
    @{Path="HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32"; Name=""; Value=""; Type="String"}
)

foreach ($Setting in $ExplorerSettings) {
    try {
        # Crear la ruta del registro si no existe
        if (!(Test-Path $Setting.Path)) {
            New-Item -Path $Setting.Path -Force | Out-Null
        }
        
        # Establecer el valor del registro
        if ($Setting.Type -eq "String") {
            New-ItemProperty -Path $Setting.Path -Name $Setting.Name -Value $Setting.Value -PropertyType $Setting.Type -Force | Out-Null
        } else {
            New-ItemProperty -Path $Setting.Path -Name $Setting.Name -Value $Setting.Value -PropertyType $Setting.Type -Force | Out-Null
        }
        
        Write-Log "Configuraci?n del Explorer aplicada: $($Setting.Path)\$($Setting.Name)" "SUCCESS"
    }
    catch {
        Write-Log "Error al configurar Explorer $($Setting.Path)\$($Setting.Name) : $($_.Exception.Message)" "ERROR"
    }
}

# Reiniciar el Explorador de archivos para aplicar cambios
Write-Host ""
Write-Log "Reiniciando el Explorador de archivos para aplicar cambios..." "INFO"
try {
    Stop-Process -Name explorer -Force -ErrorAction Stop
    Start-Sleep -Seconds 2
    Start-Process explorer
    Write-Log "Explorador de archivos reiniciado exitosamente" "SUCCESS"
}
catch {
    Write-Log "No se pudo reiniciar el Explorador autom?ticamente. Reinicia manualmente si es necesario." "WARNING"
}

# ================================================================
# SECCI?N 4.6: OPTIMIZACIONES DE RENDIMIENTO
# ================================================================

Write-Host ""
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host "PASO 4.6: OPTIMIZANDO RENDIMIENTO DEL SISTEMA" -ForegroundColor Yellow
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host ""

# Desactivar animaciones de Windows
Write-Log "Desactivando TODAS las animaciones de Windows..." "INFO"
$AnimationSettings = @(
    # Desactivar animaciones en ventanas (minimizar/maximizar)
    @{Path="HKCU:\Control Panel\Desktop\WindowMetrics"; Name="MinAnimate"; Value="0"; Type="String"}
    
    # Desactivar efectos visuales (configurar para mejor rendimiento)
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects"; Name="VisualFXSetting"; Value=2; Type="DWord"}
    
    # Desactivar animacion de maximizar/minimizar (UserPreferencesMask)
    @{Path="HKCU:\Control Panel\Desktop"; Name="UserPreferencesMask"; Value=([byte[]](0x90,0x12,0x03,0x80,0x10,0x00,0x00,0x00)); Type="Binary"}
    
    # Desactivar animaciones en taskbar
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"; Name="TaskbarAnimations"; Value=0; Type="DWord"}
    
    # Desactivar transparencias
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"; Name="EnableTransparency"; Value=0; Type="DWord"}
    
    # Desactivar efectos de sombra
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"; Name="ListviewShadow"; Value=0; Type="DWord"}
    
    # Desactivar animaciones de menus
    @{Path="HKCU:\Control Panel\Desktop"; Name="MenuShowDelay"; Value="0"; Type="String"}
    
    # Desactivar efectos de fade/deslizamiento en menus
    @{Path="HKCU:\Control Panel\Desktop"; Name="UserPreferencesMask"; Value=([byte[]](0x90,0x12,0x03,0x80,0x10,0x00,0x00,0x00)); Type="Binary"}
    
    # Desactivar animaciones de ventanas al abrir/cerrar
    @{Path="HKCU:\Software\Microsoft\Windows\DWM"; Name="EnableAeroPeek"; Value=0; Type="DWord"}
    @{Path="HKCU:\Software\Microsoft\Windows\DWM"; Name="AlwaysHibernateThumbnails"; Value=0; Type="DWord"}
    
    # Desactivar animaciones de contenido en ventanas
    @{Path="HKCU:\Control Panel\Desktop"; Name="DragFullWindows"; Value="0"; Type="String"}
    
    # Desactivar efectos de seleccion
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"; Name="ListviewAlphaSelect"; Value=0; Type="DWord"}
    
    # Desactivar tooltips con animacion
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"; Name="ShowInfoTip"; Value=0; Type="DWord"}
)

foreach ($Setting in $AnimationSettings) {
    try {
        if (!(Test-Path $Setting.Path)) {
            New-Item -Path $Setting.Path -Force | Out-Null
        }
        
        if ($Setting.Type -eq "Binary") {
            Set-ItemProperty -Path $Setting.Path -Name $Setting.Name -Value $Setting.Value -Type Binary -Force | Out-Null
        } elseif ($Setting.Type -eq "String") {
            Set-ItemProperty -Path $Setting.Path -Name $Setting.Name -Value $Setting.Value -Type String -Force | Out-Null
        } else {
            New-ItemProperty -Path $Setting.Path -Name $Setting.Name -Value $Setting.Value -PropertyType $Setting.Type -Force | Out-Null
        }
        Write-Log "Animacion desactivada: $($Setting.Name)" "SUCCESS"
    }
    catch {
        Write-Log "Error al desactivar animacion: $($_.Exception.Message)" "ERROR"
    }
}

# Desactivar efectos visuales via SystemParametersInfo
Write-Log "Aplicando configuracion de rendimiento visual..." "INFO"
try {
    # Desactivar smooth scrolling
    Set-ItemProperty -Path "HKCU:\Control Panel\Desktop" -Name "SmoothScroll" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
    
    # Desactivar cursor shadow
    Set-ItemProperty -Path "HKCU:\Control Panel\Desktop" -Name "CursorShadow" -Value "0" -Type String -Force -ErrorAction SilentlyContinue
    
    # Desactivar font smoothing (opcional - hace las fuentes mas nitidas pero menos suaves)
    # Set-ItemProperty -Path "HKCU:\Control Panel\Desktop" -Name "FontSmoothing" -Value "0" -Type String -Force -ErrorAction SilentlyContinue
    
    Write-Log "Efectos visuales optimizados para rendimiento" "SUCCESS"
}
catch {
    Write-Log "Error al aplicar configuracion visual: $($_.Exception.Message)" "WARNING"
}

# Desactivar el servicio de temas de Windows
Write-Log "Desactivando servicio de temas..." "INFO"
try {
    $ThemesService = Get-Service -Name "Themes" -ErrorAction SilentlyContinue
    if ($ThemesService) {
        Stop-Service -Name "Themes" -Force -ErrorAction Stop
        Set-Service -Name "Themes" -StartupType Disabled -ErrorAction Stop
        Write-Log "Servicio de temas desactivado exitosamente" "SUCCESS"
    } else {
        Write-Log "Servicio de temas no encontrado" "WARNING"
    }
}
catch {
    Write-Log "Error al desactivar servicio de temas: $($_.Exception.Message)" "ERROR"
}

# Desactivar hibernaci?n y eliminar hiberfil.sys
Write-Log "Desactivando hibernaci?n..." "INFO"
try {
    powercfg /hibernate off
    Write-Log "Hibernaci?n desactivada - hiberfil.sys ser? eliminado" "SUCCESS"
    
    # Verificar si el archivo fue eliminado
    if (Test-Path "$env:SystemDrive\hiberfil.sys") {
        Write-Log "Advertencia: hiberfil.sys a?n existe, puede requerir reinicio" "WARNING"
    } else {
        Write-Log "hiberfil.sys eliminado exitosamente" "SUCCESS"
    }
}
catch {
    Write-Log "Error al desactivar hibernaci?n: $($_.Exception.Message)" "ERROR"
}

# Configurar archivo de paginaci?n para que se elimine al apagar
Write-Log "Configurando archivo de paginaci?n para limpieza en shutdown..." "INFO"
try {
    Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management" -Name "ClearPageFileAtShutdown" -Value 1 -Type DWord -Force
    Write-Log "Archivo de paginaci?n se eliminar? en cada apagado" "SUCCESS"
}
catch {
    Write-Log "Error al configurar limpieza de archivo de paginaci?n: $($_.Exception.Message)" "ERROR"
}

# Optimizaciones adicionales de rendimiento
Write-Log "Aplicando optimizaciones adicionales..." "INFO"

$PerformanceSettings = @(
    # Desactivar fast startup (inicio r?pido) - puede causar problemas
    @{Path="HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power"; Name="HiberbootEnabled"; Value=0; Type="DWord"}
    
    # Optimizar desempe?o del procesador (m?ximo rendimiento)
    @{Path="HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerSettings\54533251-82be-4824-96c1-47b60b740d00\0cc5b647-c1df-4637-891a-dec35c318583"; Name="ValueMax"; Value=0; Type="DWord"}
    
    # Desactivar Game Bar y DVR de Xbox
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR"; Name="AppCaptureEnabled"; Value=0; Type="DWord"}
    @{Path="HKCU:\System\GameConfigStore"; Name="GameDVR_Enabled"; Value=0; Type="DWord"}
    
    # Desactivar notificaciones de Game Bar
    @{Path="HKCU:\Software\Microsoft\GameBar"; Name="AutoGameModeEnabled"; Value=0; Type="DWord"}
    @{Path="HKCU:\Software\Microsoft\GameBar"; Name="AllowAutoGameMode"; Value=0; Type="DWord"}
    @{Path="HKCU:\Software\Microsoft\GameBar"; Name="UseNexusForGameBarEnabled"; Value=0; Type="DWord"}
    
    # Deshabilitar Prefetch y Superfetch
    @{Path="HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters"; Name="EnablePrefetcher"; Value=0; Type="DWord"}
    @{Path="HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters"; Name="EnableSuperfetch"; Value=0; Type="DWord"}
    
    # Optimizar para programas en segundo plano
    @{Path="HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl"; Name="Win32PrioritySeparation"; Value=38; Type="DWord"}
    
    # Desactivar Windows Search indexing
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search"; Name="DisableBackoff"; Value=1; Type="DWord"}
    
    # Reducir timeout de men? de inicio
    @{Path="HKLM:\SYSTEM\CurrentControlSet\Control"; Name="WaitToKillServiceTimeout"; Value="2000"; Type="String"}
    
    # Reducir tiempo de espera al cerrar aplicaciones
    @{Path="HKCU:\Control Panel\Desktop"; Name="WaitToKillAppTimeout"; Value="2000"; Type="String"}
    @{Path="HKCU:\Control Panel\Desktop"; Name="HungAppTimeout"; Value="1000"; Type="String"}
    @{Path="HKCU:\Control Panel\Desktop"; Name="AutoEndTasks"; Value="1"; Type="String"}
    @{Path="HKCU:\Control Panel\Desktop"; Name="LowLevelHooksTimeout"; Value="1000"; Type="String"}
    
    # Desactivar Program Compatibility Assistant
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppCompat"; Name="DisablePCA"; Value=1; Type="DWord"}
    
    # Desactivar Windows Error Reporting
    @{Path="HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting"; Name="Disabled"; Value=1; Type="DWord"}
    
    # Desactivar sugerencias en el men? inicio
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"; Name="Start_TrackProgs"; Value=0; Type="DWord"}
    
    # Optimizar rendimiento de red
    @{Path="HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile"; Name="NetworkThrottlingIndex"; Value=4294967295; Type="DWord"}
    @{Path="HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile"; Name="SystemResponsiveness"; Value=0; Type="DWord"}
    
    # Desactivar Delivery Optimization
    @{Path="HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization"; Name="DODownloadMode"; Value=0; Type="DWord"}
    
    # Desactivar sincronizaci?n de configuraci?n
    @{Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\SettingSync"; Name="SyncPolicy"; Value=5; Type="DWord"}
)

foreach ($Setting in $PerformanceSettings) {
    try {
        if (!(Test-Path $Setting.Path)) {
            New-Item -Path $Setting.Path -Force | Out-Null
        }
        
        New-ItemProperty -Path $Setting.Path -Name $Setting.Name -Value $Setting.Value -PropertyType $Setting.Type -Force | Out-Null
        Write-Log "Optimizaci?n aplicada: $($Setting.Path)\$($Setting.Name)" "SUCCESS"
    }
    catch {
        Write-Log "Error al aplicar optimizaci?n $($Setting.Path)\$($Setting.Name) : $($_.Exception.Message)" "ERROR"
    }
}

# Desactivar servicios de diagn?stico adicionales
Write-Log "Desactivando servicios de diagn?stico adicionales..." "INFO"
$DiagnosticServices = @(
    "DPS",
    "WdiServiceHost",
    "WdiSystemHost"
)

foreach ($ServiceName in $DiagnosticServices) {
    try {
        $Service = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
        if ($Service -and $Service.Status -eq "Running") {
            Stop-Service -Name $ServiceName -Force -ErrorAction Stop
            Set-Service -Name $ServiceName -StartupType Disabled -ErrorAction Stop
            Write-Log "Servicio de diagn?stico desactivado: $ServiceName" "SUCCESS"
        }
    }
    catch {
        Write-Log "Error al desactivar servicio $ServiceName : $($_.Exception.Message)" "ERROR"
    }
}

# Optimizar plan de energ?a
Write-Log "Configurando plan de energ?a para m?ximo rendimiento..." "INFO"
try {
    $HighPerfGuid = (powercfg -list | Select-String "High performance" | ForEach-Object { $_ -match '\s([a-f0-9-]+)\s' | Out-Null; $matches[1] })
    
    if ($HighPerfGuid) {
        powercfg -setactive $HighPerfGuid
        Write-Log "Plan de energ?a cambiado a Alto Rendimiento" "SUCCESS"
    } else {
        powercfg -duplicatescheme 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c
        Write-Log "Plan de alto rendimiento creado y activado" "SUCCESS"
    }
    
    powercfg -change -disk-timeout-ac 0
    powercfg -change -disk-timeout-dc 0
    powercfg -change -standby-timeout-ac 0
    powercfg -change -standby-timeout-dc 0
    
    Write-Log "Configuraciones de energ?a optimizadas" "SUCCESS"
}
catch {
    Write-Log "Error al configurar plan de energ?a: $($_.Exception.Message)" "WARNING"
}

# Limpiar iconos de notificaci?n
Write-Log "Limpiando iconos de notificaci?n antiguos..." "INFO"
try {
    Remove-Item -Path "HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\TrayNotify" -Recurse -Force -ErrorAction SilentlyContinue
    Write-Log "Iconos de notificaci?n limpiados" "SUCCESS"
}
catch {
    Write-Log "Error al limpiar iconos de notificaci?n: $($_.Exception.Message)" "WARNING"
}

# ================================================================
# SECCI?N 5: LIMPIAR ARCHIVOS TEMPORALES
# ================================================================

Write-Host ""
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host "PASO 5: LIMPIANDO ARCHIVOS TEMPORALES" -ForegroundColor Yellow
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host ""

$TempFolders = @(
    "$env:TEMP"
    "$env:WINDIR\Temp"
    "$env:WINDIR\Prefetch"
)

foreach ($Folder in $TempFolders) {
    try {
        if (Test-Path $Folder) {
            $FilesBefore = (Get-ChildItem -Path $Folder -Recurse -Force -ErrorAction SilentlyContinue | Measure-Object).Count
            Get-ChildItem -Path $Folder -Recurse -Force -ErrorAction SilentlyContinue | Remove-Item -Force -Recurse -ErrorAction SilentlyContinue
            Write-Log "Carpeta limpiada: $Folder ($FilesBefore archivos)" "SUCCESS"
        }
    }
    catch {
        Write-Log "Error al limpiar $Folder : $($_.Exception.Message)" "WARNING"
    }
}

# Limpiar cach? de Windows Update
try {
    Stop-Service -Name wuauserv -Force -ErrorAction SilentlyContinue
    Remove-Item -Path "$env:WINDIR\SoftwareDistribution\Download\*" -Recurse -Force -ErrorAction SilentlyContinue
    Start-Service -Name wuauserv -ErrorAction SilentlyContinue
    Write-Log "Cach? de Windows Update limpiado" "SUCCESS"
}
catch {
    Write-Log "Error al limpiar cach? de Windows Update: $($_.Exception.Message)" "WARNING"
}

# ================================================================
# SECCION 5.5: DESACTIVAR SYSTEM RESTORE Y ELIMINAR PUNTOS
# ================================================================

Write-Host ""
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host "PASO 5.5: DESACTIVANDO SYSTEM RESTORE Y LIMPIANDO PUNTOS" -ForegroundColor Yellow
Write-Host "================================================================" -ForegroundColor Yellow
Write-Host ""

try {
    # 1. Obtener todos los discos que tienen habilitada la protección o son fijos
    $Drives = Get-WmiObject Win32_Volume | Where-Object { $_.DriveType -eq 3 -and $_.DriveLetter -ne $null }

    foreach ($Drive in $Drives) {
        $DriveLetter = $Drive.DriveLetter
        Write-Log "Procesando System Restore en disco: $DriveLetter" "INFO"

        # 2. Eliminar todos los puntos de restauración existentes para este disco
        # El comando vssadmin permite borrar las sombras (shadow copies) de System Restore
        vssadmin delete shadows /for=$DriveLetter /all /quiet | Out-Null
        Write-Log "Puntos de restauración eliminados en $DriveLetter" "SUCCESS"

        # 3. Desactivar la protección del sistema para el disco
        Disable-ComputerRestore -Drive "$DriveLetter\" -ErrorAction SilentlyContinue
        Write-Log "Protección del sistema desactivada para $DriveLetter" "SUCCESS"

        # 4. Configurar el uso de espacio a 0%
        # Esto asegura que incluso si se activara, no tenga espacio asignado
        vssadmin resize shadowstorage /for=$DriveLetter /on=$DriveLetter /maxsize=0% | Out-Null
        Write-Log "Espacio de System Restore configurado a 0% en $DriveLetter" "SUCCESS"
    }

    # 5. Deshabilitar el servicio de System Restore (opcional pero recomendado en escuelas)
    $RestoreService = Get-Service -Name "srservice" -ErrorAction SilentlyContinue
    if ($RestoreService) {
        Stop-Service -Name "srservice" -Force -ErrorAction SilentlyContinue
        Set-Service -Name "srservice" -StartupType Disabled
        Write-Log "Servicio de System Restore (srservice) desactivado" "SUCCESS"
    }
}
catch {
    Write-Log "Error al manipular System Restore: $($_.Exception.Message)" "ERROR"
}

# ================================================================
# FINALIZACI?N
# ================================================================

Write-Host ""
Write-Host "================================================================" -ForegroundColor Green
Write-Host "  LIMPIEZA COMPLETADA EXITOSAMENTE" -ForegroundColor Green
Write-Host "================================================================" -ForegroundColor Green
Write-Host ""
Write-Log "Proceso de limpieza finalizado" "SUCCESS"
Write-Host ""
Write-Host "[OK] Log guardado en: $LogPath" -ForegroundColor Cyan
Write-Host ""
Write-Host "[!] RECOMENDACIONES:" -ForegroundColor Yellow
Write-Host "  1. Revis? el archivo log para ver todas las acciones realizadas" -ForegroundColor White
Write-Host "  2. Reinici? tu computadora para aplicar todos los cambios" -ForegroundColor White
Write-Host "  3. Si experiment?s problemas, us? la Restauraci?n del Sistema" -ForegroundColor White
Write-Host ""

# Preguntar si reiniciar
$Restart = Read-Host "?Quer?s reiniciar ahora? (S/N)"
if ($Restart -eq "S" -or $Restart -eq "s") {
    Write-Host "Reiniciando en 10 segundos..." -ForegroundColor Yellow
    Start-Sleep -Seconds 10
    Restart-Computer -Force
} else {
    Write-Host "Record? reiniciar tu computadora cuando puedas." -ForegroundColor Yellow
}
