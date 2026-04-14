# Scripts de Limpieza para Windows 11

## 📋 Contenido

Este paquete contiene dos scripts de PowerShell:

1. **1-Auditoria-Servicios.ps1** - Script de auditoría que genera un log con todos los servicios
2. **2-Limpieza-Bloatware.ps1** - Script principal de limpieza de bloatware y telemetría

## ⚠️ ADVERTENCIAS IMPORTANTES

### ANTES DE EJECUTAR:

1. **CREAR UN PUNTO DE RESTAURACIÓN DEL SISTEMA**
   - Ir a Panel de Control > Sistema > Protección del Sistema
   - Hacer clic en "Crear" y darle un nombre descriptivo

2. **HACER BACKUP DE DATOS IMPORTANTES**
   - Aunque estos scripts no tocan archivos personales, siempre es mejor prevenir

3. **LEER Y ENTENDER QUÉ HACE CADA SCRIPT**
   - Los scripts están comentados para que sepas qué hace cada sección

4. **EJECUTAR EN HORARIO DONDE PUEDAS REINICIAR**
   - Algunos cambios requieren reinicio para aplicarse completamente

## 🚀 INSTRUCCIONES DE USO

### Paso 1: Auditoría de Servicios (Opcional pero recomendado)

1. Clic derecho en `1-Auditoria-Servicios.ps1`
2. Seleccionar "Ejecutar con PowerShell" (como Administrador)
3. Se generará un archivo `.log` en la misma carpeta
4. Revisar el log para identificar servicios adicionales que quieras desactivar

**Ejemplo de salida:**
```
Servicios-Windows11-20260115-143022.log
```

### Paso 2: Ejecutar el Script de Limpieza

#### Método 1: Ejecutar directo
1. Clic derecho en `2-Limpieza-Bloatware.ps1`
2. Seleccionar "Ejecutar con PowerShell" (como Administrador)
3. Esperar a que finalice (puede tardar varios minutos)
4. Revisar el log generado
5. Reiniciar cuando se te pregunte

#### Método 2: Desde PowerShell (Recomendado)
```powershell
# Abrir PowerShell como Administrador
# Navegar a la carpeta donde están los scripts
cd "C:\ruta\a\tus\scripts"

# Ejecutar el script de auditoría primero (opcional)
.\1-Auditoria-Servicios.ps1

# Ejecutar el script de limpieza
.\2-Limpieza-Bloatware.ps1
```

## 📝 QUÉ HACE EL SCRIPT DE LIMPIEZA

### 1. Servicios que Desactiva:
- **Telemetría de Windows** (DiagTrack, dmwappushservice)
- **Servicios de Xbox** (XblAuthManager, XblGameSave, XboxGipSvc, XboxNetApiSvc)
- **Servicios innecesarios** (RetailDemo, MapsBroker, Geolocalización, Windows Insider, etc.)
- **Servicios remotos** (RemoteRegistry, RemoteAccess)
- **Otros** (Fax, Phone Service, Windows Media Player Network Sharing)

### 2. Tareas Programadas que Desactiva:
- Microsoft Compatibility Appraiser
- Customer Experience Improvement Program
- Windows Error Reporting
- Feedback y telemetría
- Actualizaciones de mapas

### 3. Aplicaciones que Desinstala:
- **Microsoft**: 3D Builder, Bing Apps, Xbox Apps, Groove Music, Movies & TV
- **Bloatware de terceros**: Candy Crush, Facebook, Netflix, McAfee, etc.
- **Apps innecesarias**: Get Help, Tips, Messaging, Your Phone

### 4. Configuraciones de Privacidad:
- Desactiva telemetría en el registro
- Desactiva WiFi Sense
- Desactiva Windows Tips
- Desactiva sugerencias y publicidad en menú inicio
- Desactiva Cortana
- Desactiva feedback de Windows

### 5. Limpieza:
- Archivos temporales
- Caché de Windows
- Prefetch
- Caché de Windows Update

## 🛡️ SOLUCIÓN DE PROBLEMAS

### Si PowerShell no te deja ejecutar el script:

```powershell
# Abrir PowerShell como Administrador y ejecutar:
Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process -Force
```

Luego ejecutar el script normalmente.

### Si algo sale mal:

1. **Restaurar el sistema**
   - Panel de Control > Sistema > Protección del Sistema > Restaurar Sistema
   - Elegir el punto de restauración que creaste

2. **Reactivar un servicio específico**
   ```powershell
   Set-Service -Name "NombreDelServicio" -StartupType Automatic
   Start-Service -Name "NombreDelServicio"
   ```

3. **Reinstalar una app de Microsoft Store**
   - Abrir Microsoft Store
   - Buscar la app
   - Instalar

## 📊 LOGS GENERADOS

Ambos scripts generan archivos `.log` con timestamp:
- `Servicios-Windows11-YYYYMMDD-HHMMSS.log`
- `Limpieza-Windows11-YYYYMMDD-HHMMSS.log`

Estos logs contienen información detallada de:
- ✓ Acciones exitosas
- ⚠ Advertencias
- ✗ Errores encontrados
- Fecha y hora de cada acción

## 🎯 PERSONALIZACIÓN

### Para modificar el script de limpieza:

1. **Agregar servicios a desactivar:**
   Editar el array `$ServicesToDisable` en la línea ~75

2. **Agregar aplicaciones a desinstalar:**
   Editar el array `$BloatwareApps` en la línea ~180

3. **Mantener alguna app o servicio:**
   Comentar o eliminar la línea correspondiente con `#`

**Ejemplo:**
```powershell
# Esta línea desinstalará Spotify
"*Spotify*"

# Esta línea NO desinstalará Spotify (comentada)
# "*Spotify*"
```

## ⚙️ SERVICIOS QUE NO SE DEBEN DESACTIVAR

El script NO toca estos servicios críticos:
- Windows Defender
- Windows Update
- Audio de Windows
- Conexiones de red básicas
- Servicios de seguridad

## 📱 COMPATIBILIDAD

- ✅ Windows 11 (todas las versiones)
- ✅ Windows 10 (mayoría de las versiones)
- ⚠️ Requiere permisos de Administrador
- ⚠️ PowerShell 5.1 o superior

## 🔄 DESPUÉS DE LA LIMPIEZA

### Cambios inmediatos:
- Menos procesos en segundo plano
- Reducción en uso de RAM
- Menos tráfico de red
- Mayor privacidad

### Para revertir cambios:
1. Usar punto de restauración del sistema
2. O reactivar servicios manualmente según necesites

## 💡 CONSEJOS ADICIONALES

1. **Ejecutar el script cada 3-6 meses**
   - Windows Update puede reinstalar bloatware

2. **Revisar el log después de cada ejecución**
   - Para identificar errores o advertencias

3. **No ejecutar durante tareas importantes**
   - Puede consumir recursos del sistema temporalmente

4. **Mantener Windows Defender activo**
   - Los scripts no lo desactivan, es tu protección principal

## 📞 SOPORTE

Si tenés problemas:
1. Revisar el archivo `.log` generado
2. Buscar el error específico en Google
3. Restaurar el sistema si es necesario
4. Revisar el código del script (está comentado)

## 📄 LICENCIA

Estos scripts son de uso libre. Usarlos bajo tu propia responsabilidad.

---

**Última actualización:** 15 de Enero de 2026
**Versión:** 1.0
