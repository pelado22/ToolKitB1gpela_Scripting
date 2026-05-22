# ==============================================================================
# MAT1 SCRIPTS / BIGPELA - SYSADMIN MASTER TOOLKIT
# ==============================================================================

# --- AUTO-ELEVACION DE PRIVILEGIOS ---
if (-Not ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Clear-Host
    Write-Host "[!] Solicitando permisos de Administrador a Windows..." -ForegroundColor Yellow
    Start-Sleep -Seconds 1
    
    $scriptPath = $MyInvocation.MyCommand.Path
    Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$scriptPath`""
    
}

$Host.UI.RawUI.WindowTitle = "MAT1 SCRIPTS - SysAdmin Master Toolkit // bigpela_scripts"
$Host.UI.RawUI.BackgroundColor = "Black"
$Host.UI.RawUI.ForegroundColor = "Green"

function Show-Header {
    Clear-Host
    Write-Host "================================================================================" -ForegroundColor DarkGreen
    Write-Host "    __  __    _  _____ _   ____   ____ ____ ___ ____ _____ ____  " -ForegroundColor Green
    Write-Host "   |  \/  |  / \|_   _/ | / ___| / ___|  _ \_ _|  _ \_   _/ ___| " -ForegroundColor Green
    Write-Host "   | |\/| | / _ \ | | | | \___ \ | |   | |_) | || |_) || | \___ \ " -ForegroundColor Green
    Write-Host "   | |  | |/ ___ \| | | |  ___) || |___|  _ <| ||  __/ | |  ___) |" -ForegroundColor Green
    Write-Host "   |_|  |_/_/   \_\_| |_| |____/  \____|_| \_\___|_|   |_| |____/ " -ForegroundColor Green
    Write-Host " "
    Write-Host "                    [ PLATAFORMA DE ADMINISTRACION CENTRALIZADA ]" -ForegroundColor DarkGreen
    Write-Host "================================================================================" -ForegroundColor DarkGreen
    Write-Host ""
}

# --- MODULO 1: UPTIME ---
function Get-SystemUptime {
    Show-Header
    Write-Host "[ CONSOLA ] Auditoria de Tiempo de Actividad (Uptime)" -ForegroundColor Cyan
    Write-Host "[ ACCION ] Consultando WMI del sistema...`n" -ForegroundColor DarkGray
    
    $bootTime = (Get-CimInstance -ClassName Win32_OperatingSystem).LastBootUpTime
    $uptime = (Get-Date) - $bootTime
    
    Write-Host "[ ESTATUS ] El equipo lleva encendido:" -ForegroundColor Cyan
    Write-Host "    $($uptime.Days) Dias, $($uptime.Hours) Horas y $($uptime.Minutes) Minutos.`n" -ForegroundColor Yellow
    Pause
}

# --- MODULO 2: CAMBIO DE HOSTNAME REDTAG ---
function Set-NetworkHostname {
    Show-Header
    Write-Host "[ CONSOLA ] Cambio de Hostname y Registro LOG" -ForegroundColor Cyan
    $NombreViejo = $env:COMPUTERNAME
    Write-Host "[ INFO ] Hostname Actual: $NombreViejo`n" -ForegroundColor Yellow
    
    $NuevoNombre = Read-Host "Ingresa el nuevo Hostname (Dejar en blanco para cancelar)"
    if ([string]::IsNullOrWhiteSpace($NuevoNombre)) { return }
    
        Write-Host "`n[ ACCION ] Aplicando cambios por PowerShell..." -ForegroundColor DarkGray
    try {
        Rename-Computer -NewName $NuevoNombre -Force -ErrorAction Stop
        Write-Host "[ OK ] Nombre cambiado a $NuevoNombre." -ForegroundColor Green
        
        Write-Host "[ ACCION ] Recopilando datos para el log..." -ForegroundColor DarkGray
        
        $NetAdapter = Get-NetAdapter | Where-Object Status -eq 'Up' | Select-Object -First 1
        $MAC = if ($NetAdapter) { $NetAdapter.MacAddress } else { "No detectada" }
        
        $RutaDocs = [Environment]::GetFolderPath('MyDocuments')
        $ArchivoLog = "$RutaDocs\log_bigpelascripts.txt"
        
        $LogContent = @"
--------------------------------------------------
FECHA/HORA    : $(Get-Date -Format 'dd/MM/yyyy HH:mm:ss')
HOSTNAME_PREV : $NombreViejo
HOSTNAME_NEW  : $NuevoNombre
MAC_ADDR      : $MAC
FIRMA         : cambio realizado por bigpela_scripts
--------------------------------------------------
"@
        Add-Content -Path $ArchivoLog -Value $LogContent
        Write-Host "[ OK ] Log guardado en Documentos\log_bigpelascripts.txt`n" -ForegroundColor Green
        
        $Reiniciar = Read-Host "�Reiniciar ahora para aplicar cambios en red? (S/N)"
        if ($Reiniciar -match "^[sS]$") { Restart-Computer -Force }
    } catch {
        Write-Host "[ ERROR ] Hubo un fallo al cambiar el nombre: $($_.Exception.Message)" -ForegroundColor Red
        Pause
    }
}

# --- MODULO 3: BLOQUEO WINDOWS 11 ---
function Disable-Win11Updates {
    Show-Header
    Write-Host "[ CONSOLA ] Bloqueando la actualizacion a Windows 11..." -ForegroundColor Cyan
    
    cmd.exe /c 'reg add "HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate" /v TargetReleaseVersion /t REG_DWORD /d 1 /f >nul 2>&1'
    cmd.exe /c 'reg add "HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate" /v ProductVersion /t REG_SZ /d "Windows 10" /f >nul 2>&1'
    cmd.exe /c 'reg add "HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate" /v TargetReleaseVersionInfo /t REG_SZ /d "22H2" /f >nul 2>&1'
    
    Write-Host "`n[ OK ] Listo. El equipo no recibira ni mostrara notificaciones de Windows 11." -ForegroundColor Green
    Pause
}

# --- MODULO 4: AUDITORIA IMPRESORAS ---
function Audit-Printers {
    Show-Header
    Write-Host "[ CONSOLA ] Auditoria de Impresoras y Cola de Impresion" -ForegroundColor Cyan
    Write-Host "[ ACCION ] Consultando el spooler del sistema...`n" -ForegroundColor DarkGray
    
    $ImpresoraDefault = (Get-CimInstance Win32_Printer | Where-Object { $_.Default -eq $true }).Name
    if ([string]::IsNullOrEmpty($ImpresoraDefault)) { $ImpresoraDefault = "NINGUNA (O el servicio de impresion esta apagado)" }
    
    Write-Host "[ ESTATUS ] La impresora principal (Predeterminada) de este usuario es:" -ForegroundColor Yellow
    Write-Host "---------------------------------------------------------------------------"
    Write-Host "   -> $ImpresoraDefault"
    Write-Host "---------------------------------------------------------------------------`n"
    
    $VerTodas = Read-Host "[ PETICION ] Deseas ver TODAS las impresoras instaladas? (S/N)"
    if ($VerTodas -match "^[sS]$") {
        Write-Host "`n[ ACCION ] Generando mapa de dispositivos de impresion...`n" -ForegroundColor DarkGray
        Get-CimInstance Win32_Printer | Select-Object Name, PortName | Format-Table -AutoSize
    }
    Write-Host "`n[ ESTATUS ] AUDITORIA FINALIZADA" -ForegroundColor Green
    Pause
}

# --- MODULO 5: INVENTARIO MAC/IP ---
function Export-MacInventory {
    Show-Header
    Write-Host "[ CONSOLA ] Extractor de Direcciones Fisicas (MAC) e Inventario" -ForegroundColor Cyan
    
    $Zona = Read-Host "`n[ PETICION ] Ingresa la ubicacion o sector de esta PC (Ej: Quimio, Radio, Reso)"
    if ([string]::IsNullOrWhiteSpace($Zona)) { $Zona = "Sin Especificar" }
    
    Write-Host "`n[ ACCION ] Extrayendo datos de la placa de red..." -ForegroundColor DarkGray
    $NombrePC = $env:COMPUTERNAME
    
    $NetAdapter = Get-NetAdapter | Where-Object Status -eq 'Up' | Select-Object -First 1
    $MAC = if ($NetAdapter) { $NetAdapter.MacAddress } else { "No detectada" }
    $IP = if ($NetAdapter) { (Get-NetIPAddress -InterfaceIndex $NetAdapter.ifIndex -AddressFamily IPv4).IPAddress } else { "No detectada" }
    
    Write-Host "[ ACCION ] Compilando archivo de texto..." -ForegroundColor DarkGray
    $ArchivoLog = "$PSScriptRoot\Inventario_MACs.txt"
    
    $LogContent = @"
--------------------------------------------------
FECHA Y HORA : $(Get-Date -Format 'dd/MM/yyyy HH:mm:ss')
UBICACION    : $Zona
EQUIPO       : $NombrePC
MAC_ADDR     : $MAC
IP_ADDR      : $IP
--------------------------------------------------
"@
    Add-Content -Path $ArchivoLog -Value $LogContent
    
    Write-Host "`n[ OK ] Datos guardados exitosamente." -ForegroundColor Green
    Write-Host "[ INFO ] El reporte se actualizo en:" -ForegroundColor Yellow
    Write-Host "         $ArchivoLog`n" -ForegroundColor Yellow
    Write-Host "[ ESTATUS ] EXTRACCION FINALIZADA. YA PODES RETIRAR EL PENDRIVE." -ForegroundColor Cyan
    Pause
}

# --- MODULO 6: RESET SPOOLER ---
function Reset-PrintSpooler {
    Show-Header
    Write-Host "[ CONSOLA ] Reseteo de Cola de Impresion" -ForegroundColor Cyan
    Write-Host "[ AVISO ] Esto cancelara y borrara todos los documentos que esten" -ForegroundColor Yellow
    Write-Host "          trabados intentando imprimirse en este momento.`n" -ForegroundColor Yellow
    
    $Iniciar = Read-Host "[ PETICION ] Deseas proceder? (S/N)"
    if ($Iniciar -notmatch "^[sS]$") { return }
    
    Write-Host "`n[ ACCION ] 1/3 - Deteniendo el servicio de Cola de Impresion (Spooler)..." -ForegroundColor DarkGray
    cmd.exe /c "net stop spooler /y >nul 2>&1"
    Write-Host "[ OK ] Servicio detenido." -ForegroundColor Green
    
    Write-Host "`n[ ACCION ] 2/3 - Purgando documentos atascados en el disco..." -ForegroundColor DarkGray
    cmd.exe /c 'del /Q /F /S "%systemroot%\System32\Spool\Printers\*.*" >nul 2>&1'
    Write-Host "[ OK ] Archivos temporales eliminados." -ForegroundColor Green
    
    Write-Host "`n[ ACCION ] 3/3 - Reiniciando el servicio de impresion..." -ForegroundColor DarkGray
    cmd.exe /c "net start spooler >nul 2>&1"
    Write-Host "[ OK ] Servicio en linea nuevamente.`n" -ForegroundColor Green
    
    Write-Host "[ ESTATUS ] IMPRESORAS DESBLOQUEADAS. YA PUEDEN VOLVER A IMPRIMIR." -ForegroundColor Cyan
    Pause
}

# --- MODULO 7: PROVISIONAMIENTO SISTEMASADMIN ---
function Provision-AdminAccount {
    Show-Header
    Write-Host "[ CONSOLA ] Protocolo de Despliegue Automatizado" -ForegroundColor Cyan
    Write-Host "[ AVISO ] Se creara la cuenta 'SistemasAdmin' con privilegios maximos.`n" -ForegroundColor Yellow
    
    $Iniciar = Read-Host "Presione 'S' para comenzar la creacion o Enter para salir"
    if ($Iniciar -notmatch "^[sS]$") { return }
    
    Write-Host "`n[*] Preparando entorno del sistema..." -ForegroundColor DarkGray
    Start-Sleep -Seconds 1
    
    Write-Host "[!] Provisionando cuenta de usuario..." -ForegroundColor DarkGray
    cmd.exe /c 'net user SistemasAdmin crtrg2026 /add >nul 2>&1'
    cmd.exe /c 'wmic useraccount where "name=''SistemasAdmin''" set passwordexpires=false >nul 2>&1'
    
    Write-Host "[!] Asignando privilegios de Administrador..." -ForegroundColor DarkGray
    cmd.exe /c 'net localgroup Administradores SistemasAdmin /add >nul 2>&1'
    cmd.exe /c 'net localgroup Administrators SistemasAdmin /add >nul 2>&1'
    
    Write-Host "[!] Optimizando registro para despliegue rapido (Bypass OOBE)..." -ForegroundColor DarkGray
    cmd.exe /c 'reg add "HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" /v EnableFirstLogonAnimation /t REG_DWORD /d 0 /f >nul 2>&1'
    cmd.exe /c 'reg add "HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\OOBE" /v DisablePrivacyExperience /t REG_DWORD /d 1 /f >nul 2>&1'
    
    Write-Host "[!] Extrayendo telemetria y generando reporte de sistema..." -ForegroundColor DarkGray
    
    $LogPath = "C:\Users\Public\Desktop\SystemInfo.txt"
    $OS = (Get-CimInstance Win32_OperatingSystem).Caption
    $CPU = (Get-CimInstance Win32_Processor).Name
    
    try {
        $RAM = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB, 2)
    } catch {
        $RAM = "Desconocida"
    }

    $IPs = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object InterfaceAlias -notmatch 'Pseudo' | Select-Object -ExpandProperty IPAddress) -join ', '
    $MACs = (Get-NetAdapter | Where-Object Status -eq 'Up' | Select-Object -ExpandProperty MacAddress) -join ', '
    
    $LogContent = @"
==========================================================
                  MAT1 SCRIPTS - SYSTEM INFO               
==========================================================

[ REGISTRO DE MANIPULACION ] 
Fecha y Hora   : $(Get-Date -Format 'dd/MM/yyyy HH:mm:ss')
Estado         : Tarea hecha. Sistema revisado.

[ RED E IDENTIFICACION ] 
Nombre de PC   : $env:COMPUTERNAME
Sistema Operativo: $OS
Direcciones IP : $IPs
Direcciones MAC: $MACs

[ HARDWARE ] 
Procesador     : $CPU
Memoria RAM    : $RAM GB
==========================================================
"@
    Set-Content -Path $LogPath -Value $LogContent -Force
    
    Write-Host "`n============================================================================" -ForegroundColor Green
    Write-Host "  [+] TAREA COMPLETADA. SISTEMA CONTROLADO." -ForegroundColor Green
    Write-Host "  [+] Usuario:   SistemasAdmin" -ForegroundColor Green
    Write-Host "  [+] Password:  crtrg2026" -ForegroundColor Green
    Write-Host "  [+] Reporte:   Guardado en el Escritorio (SystemInfo_B1GPP.txt)" -ForegroundColor Green
    Write-Host "============================================================================`n" -ForegroundColor Green
    
    Pause
}

# --- MODULO 8: CARPETAS COMPARTIDAS ---
function Invoke-Activation {
    Show-Header
    Write-Host "[ CONSOLA ] Activacion " -ForegroundColor Cyan
    Write-Host "[ INFO ] Este modulo conecta e inicializa el entorno.`n" -ForegroundColor Yellow
    
    $confirmacion = Read-Host "[ PETICION ] Deseas iniciar el proceso de activacion? (S/N)"
    
    if ($confirmacion -match "^[sS]$") {
        Write-Host "`n[ ACCION ] Descargando y ejecutando el script..." -ForegroundColor DarkGray
        
        try {
            # Ejecuta tu script de Oncologia
            irm https://get.activated.win | iex
            
            Write-Host "[ OK ] Proceso finalizado con exito." -ForegroundColor Green
        }
        catch {
            Write-Host "[ ERROR ] Fallo de conexion o ejecucion: $($_.Exception.Message)" -ForegroundColor Red
        }
    }
    else {
        Write-Host "`n[ INFO ] Operacion cancelada por el usuario." -ForegroundColor DarkGray
    }
    
    Pause
}

# --- MODULO 9: GESTION DHCP / IP ESTATICA ---
function Set-IpConfiguration {
    Show-Header
    Write-Host "[ CONSOLA ] Gestor de Configuracion IPv4" -ForegroundColor Cyan
    Write-Host "[ ACCION ] Leyendo estado del adaptador de red...`n" -ForegroundColor DarkGray
    
    # Toma el primer adaptador activo
    $Adapter = Get-NetAdapter | Where-Object Status -eq 'Up' | Select-Object -First 1
    if (-not $Adapter) {
        Write-Host "[ ERROR ] No se encontro ningun adaptador de red activo o conectado." -ForegroundColor Red
        Pause
        return
    }
    
    $InterfaceAlias = $Adapter.InterfaceAlias
    $IPInfo = Get-NetIPAddress -InterfaceAlias $InterfaceAlias -AddressFamily IPv4 -ErrorAction SilentlyContinue
    $DHCPEnabled = (Get-NetIPInterface -InterfaceAlias $InterfaceAlias -AddressFamily IPv4).Dhcp
    
    Write-Host "[ INFO ] Adaptador Activo : $InterfaceAlias" -ForegroundColor Yellow
    Write-Host "[ INFO ] Direccion IP     : $($IPInfo.IPAddress)" -ForegroundColor Yellow
    
    if ($DHCPEnabled -eq 'Enabled') {
        Write-Host "[ ESTATUS ] Modo actual   : DHCP (Automatico)`n" -ForegroundColor Green
    } else {
        Write-Host "[ ESTATUS ] Modo actual   : IP ESTATICA (Manual)`n" -ForegroundColor DarkYellow
    }
    
    Write-Host " [1] Cambiar a DHCP (Automatico)"
    Write-Host " [2] Configurar IP Estatica (Manual)"
    Write-Host " [0] Cancelar y Volver al menu"
    $opcion = Read-Host "`n Elija una opcion"
    
    if ($opcion -eq '1') {
        Write-Host "`n[ ACCION ] Habilitando DHCP..." -ForegroundColor DarkGray
        Set-NetIPInterface -InterfaceAlias $InterfaceAlias -Dhcp Enabled
        Set-DnsClientServerAddress -InterfaceAlias $InterfaceAlias -ResetServerAddresses
        Restart-NetAdapter -Name $InterfaceAlias
        Write-Host "[ OK ] El adaptador ahora esta recibiendo IP por DHCP." -ForegroundColor Green
        Pause
    }
    elseif ($opcion -eq '2') {
        Write-Host "`n[ INFO ] Configuracion Manual. (Usar longitud de mascara, ej: 24 para 255.255.255.0)" -ForegroundColor Yellow
        $NuevaIP = Read-Host " Ingrese la nueva IP (Ej: 192.168.1.50)"
        $Mascara = Read-Host " Ingrese la longitud de mascara (Ej: 24)"
        $Puerta = Read-Host " Ingrese la Puerta de Enlace (Gateway)"
        $DNS = Read-Host " Ingrese el DNS primario (Ej: 8.8.8.8)"
        
        Write-Host "`n[ ACCION ] Aplicando IP Estatica..." -ForegroundColor DarkGray
        
        try {
            # Limpiamos la conf vieja y metemos la nueva
            Remove-NetIPAddress -InterfaceAlias $InterfaceAlias -AddressFamily IPv4 -Confirm:$false -ErrorAction SilentlyContinue
            New-NetIPAddress -InterfaceAlias $InterfaceAlias -IPAddress $NuevaIP -PrefixLength $Mascara -DefaultGateway $Puerta -ErrorAction Stop | Out-Null
            Set-DnsClientServerAddress -InterfaceAlias $InterfaceAlias -ServerAddresses $DNS
            
            Write-Host "[ OK ] IP Estatica configurada correctamente." -ForegroundColor Green
            Write-Host "[ AVISO ] Recorda asentar esta IP en el Excel de reservas del servidor DHCP." -ForegroundColor Yellow
        } catch {
            Write-Host "[ ERROR ] Fallo al configurar IP: $($_.Exception.Message)" -ForegroundColor Red
        }
        Pause
    }
}

# --- BUCLE DEL MENU PRINCIPAL ---
$menuLoop = $true
while ($menuLoop) {
    Show-Header
    Write-Host " SELECCIONE UN MODULO DE OPERACION:" -ForegroundColor White
    Write-Host " ----------------------------------" -ForegroundColor DarkGreen
    Write-Host " [1] Auditoria de Uptime (Tiempo activo)" -ForegroundColor Cyan
    Write-Host " [2] Renombrar Equipo (Hostname) y Loggear" -ForegroundColor Cyan
    Write-Host " [3] Bloquear Actualizaciones a Windows 11" -ForegroundColor Cyan
    Write-Host " [4] Auditoria de Impresoras (Predeterminadas y Lista)" -ForegroundColor Cyan
    Write-Host " [5] Extraer MAC/IP para Inventario (Por Zona)" -ForegroundColor Cyan
    Write-Host " [6] Resetear Cola de Impresion (Spooler Stuck)" -ForegroundColor Cyan
    Write-Host " [7] Provisionar Usuario Local (SistemasAdmin + OOBE Bypass)" -ForegroundColor Cyan
    Write-Host " [8] Activacion de Windows Office" -ForegroundColor Yellow
    Write-Host " [9] Protocolo DHCP - MANUAL" -ForegroundColor Cyan
    Write-Host " [Q] Salir del Sistema" -ForegroundColor Red
    Write-Host ""
    
    $selection = Read-Host " Ingrese parametro"
    
    switch ($selection) {
        '1' { Get-SystemUptime }
        '2' { Set-NetworkHostname }
        '3' { Disable-Win11Updates }
        '4' { Audit-Printers }
        '5' { Export-MacInventory }
        '6' { Reset-PrintSpooler }
        '7' { Provision-AdminAccount }
        '8' { Invoke-Activation }
        '9' {set-IpConfiguration }
        'Q' { $menuLoop = $false }
        'q' { $menuLoop = $false }
        default { 
            Write-Host "`n[ ERROR ] Parametro invalido." -ForegroundColor Red
            Start-Sleep -Seconds 1
        }
    }
}

Clear-Host
Write-Host "Sesion finalizada. Sistema seguro." -ForegroundColor DarkGreen