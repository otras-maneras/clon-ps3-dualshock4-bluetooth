# Notas técnicas

Detalles concretos del sistema y de cómo diagnosticar, para retomar el tema más adelante. La explicación paso a paso está en [guia-windows.md](guia-windows.md) y [guia-linux.md](guia-linux.md).

> Las direcciones MAC están reemplazadas: `AA:BB:CC:DD:EE:FF` es la del mando y `XX:XX:XX:XX:XX:XX` la del adaptador de la PC. Usa las tuyas.

# Windows 10

Estado al **29/09/2026**, funcionando.

---

## Hardware

| Qué | Dato |
|---|---|
| PC | Windows 10 Home Single Language 22H2 (19045), x64 |
| Adaptador Bluetooth | "Bluetooth USB Module" `USB\VID_04CA&PID_3016` (Lite-On/Atheros), MAC `XX:XX:XX:XX:XX:XX`, stack de Microsoft |
| Mando por USB | `USB\VID_045E&PID_028E`: Xbox 360 wired (XInput). **Nunca** pasa a modo PS3 (`054C:0268`) |
| Mando por Bluetooth | Nombre **"Wireless Controller"**, emula DualShock 4 v2 **`054C:09CC`**, MAC **`AA:BB:CC:DD:EE:FF`** |
| Modo emparejamiento | **PS + Start** (luces parpadeando rápido) |

## Software instalado

| Componente | Versión | Dónde |
|---|---|---|
| .NET Desktop Runtime | 8.0.31 | sistema (también hay 7.0.x) |
| ViGEmBus | 1.22.0 (el log lo reporta como 1.21.442.0) | driver del sistema, dispositivo "Nefarius Virtual Gamepad Emulation Bus" |
| DS4Windows (fork schmaldeo) | 3.9.9 portable | carpeta donde se descomprimió DS4Windows |
| Config DS4Windows | modo "Program Folder" | `DS4Windows\*.xml`, `Profiles\` |
| Log DS4Windows | — | `DS4Windows\Logs\ds4windows_log.txt` |

- **No instalados:** BthPS3, DsHidMini (no sirven: el mando no entra en modo PS3 por USB), HidHide, Steam.
- **Eliminado:** ScpToolkit `ScpVBus` (`oem86.inf`, era `ROOT\SYSTEM\0001`). Hoy ese InstanceId lo ocupa ViGEmBus.
- DS4Windows y ViGEmBus están **archivados** en GitHub: sin actualizaciones, pero funcionan.
- No se usa Steam, por eso DS4Windows (Steam Input haría el mismo trabajo).

## Archivos de este proyecto

| Archivo | Qué hace |
|---|---|
| `guia-windows.md` | Guía paso a paso en Windows |
| `guia-linux.md` | Guía en Linux: conexión y latencia |
| `windows/escanear-bt.ps1` | Busca dispositivos Bluetooth no emparejados durante 90 s (WinRT) |
| `windows/hid-comun.ps1` | Funciones compartidas: abrir el HID del mando, CRC-32, P/Invoke `hid.dll` |
| `windows/leer-hid.ps1` | Vuelca reportes HID crudos en hex. `-Feature05` pide la calibración primero |
| `windows/analizar-hid.ps1` | Pide feature `0x05` y clasifica los reportes: tipo y CRC OK/MAL |
| `windows/probar-salida.ps1` | Envía un output report `0x11` (luz azul) como DS4Windows y analiza la respuesta. `-Flags 0x03` = modo copycat |
| `linux/linux-baja-latencia.sh` | **Linux:** ajustes de latencia del Bluetooth y mediciones (ver sección "Linux" al final) |

> **Cerrar DS4Windows antes de usar los scripts HID**: si no, compiten por el dispositivo.

Ejemplo:
```bash
powershell -NoProfile -ExecutionPolicy Bypass -File windows\analizar-hid.ps1 -Segundos 5
```

## Hallazgos técnicos clave

- **Por Bluetooth** manda primero reportes `0x01` (formato básico, 547 bytes de buffer). Al leer el **feature report `0x05`** cambia a reportes **`0x11` con CRC-32 válido** (semilla `0xA1` + bytes 0..73, CRC en offset 74), igual que un DS4 original.
- Acepta output reports `0x11` de 334 bytes (CRC con semilla `0xA2`) sin romperse.
- El descriptor HID "nativo" que ve Windows (`joy.cpl` → "Wireless Controller") muestra botones y ejes mezclados. Da igual: DS4Windows lee los bytes crudos.
- El error de DS4Windows `failed CRC-32 checks 10 times` **no era del protocolo**: era una conexión Bluetooth rota. Se arregló volviendo a emparejar.
- DS4Windows no tiene opción para ignorar el CRC. El código relevante está en `DS4Library/DS4Device.cs`: `CRC32_NUM_ATTEMPTS`, `VidPidFeatureSet.OnlyInputData0x01`. Como el clon usa el VID/PID de Sony, no entra en la lista de excepciones de `DS4Devices.cs`. Existe la opción por dispositivo **"Copycat"**, que cambia los flags de salida de `0x07` a `0x03`; no hizo falta.

## Problemas conocidos y cómo resolverlos

### 1. Windows bota o desempareja el mando
En el Visor de eventos → Sistema aparecen:
- `BTHUSB` Id 24: *"…no estableció el cifrado antes de la conexión de nivel de servicio"*
- `HidBth` Id 4: *"Error en la conexión inicial con el dispositivo HID de Bluetooth…"*
- `BTHUSB` Id 10: *"…ya no es un dispositivo emparejado"*

**Solución:** quitar "Wireless Controller" en Configuración → Bluetooth, poner **PS + Start** y emparejar de nuevo.

Para revisar los eventos:
```powershell
Get-WinEvent -LogName System -MaxEvents 30 | ? { $_.ProviderName -match 'BTH|HidBth' } | fl TimeCreated, ProviderName, Id, Message
```

### 2. "Bluetooth HID Device" con error código 10
El mando está emparejado y conectado, pero no aparece el dispositivo `HID\{00001124...}_VID&0002054C_PID&09CC`.

**Solución** (como administrador):
```powershell
pnputil /restart-device "BTHENUM\{00001124-0000-1000-8000-00805F9B34FB}_VID&0002054C_PID&09CC\7&XXXXXXXX&4&AABBCCDDEEFF_C00000000"
```
Si no basta, volver a emparejar. El InstanceId cambia si cambia el emparejamiento; se busca con:
```powershell
Get-PnpDevice | ? InstanceId -match '054C_PID&09CC|AABBCCDDEEFF' | ft Status, Present, FriendlyName, InstanceId
```

### 3. DS4Windows "failed CRC-32 checks"
1. Cerrar DS4Windows.
2. Correr `windows\analizar-hid.ps1`.
3. Si sale todo `11 crc=OK`, el problema es la conexión: volver a emparejar y reabrir DS4Windows.
4. Si sale `crc=MAL` o reportes `01` constantes, es algo nuevo. Opciones:
   - probar la opción **Copycat** en DS4Windows (Settings → Device Options),
   - compilar DS4Windows parcheado sin la comprobación de CRC,
   - o escribir un puente propio HID → ViGEm (`Nefarius.ViGEm.Client.dll` ya está en la carpeta de DS4Windows).

### 4. El cursor del mouse se mueve solo
El touchpad-mouse de DS4Windows se activa o desactiva con PS + panel táctil. Se vio "Touchpad Movement On/Off" en el log al reconectar. Se puede desactivar en el perfil Default.

### 5. El juego detecta el mando doble (PS4 + Xbox)
Instalar **HidHide** (Nefarius) para ocultar el "Wireless Controller" original a los juegos. No está instalado todavía.

## Comprobación rápida de que todo está bien

```powershell
Get-PnpDevice -PresentOnly | ? { $_.InstanceId -match '054C_PID&09CC|VID_045E' -or $_.FriendlyName -match 'ViGEm|Virtual Gamepad' } | ft Status, FriendlyName, InstanceId
Get-Content ".\DS4Windows\Logs\ds4windows_log.txt" -Tail 10   # desde la carpeta de DS4Windows
```

Estado correcto:
- "Nefarius Virtual Gamepad Emulation Bus" en OK,
- el HID `054C:09CC` en OK,
- con DS4Windows abierto, un "Controlador de Xbox 360 para Windows" virtual,
- en el log: `Found Controller: AA:BB:CC:DD:EE:FF (BT) (DS4 v.2)` y `Battery level is …%` sin errores de CRC.

---

# Linux (Ubuntu 26.04)

Estado al **26/11/2026**, funcionando. Misma laptop, mismo mando.

## Cómo funciona en Linux

- **No hace falta DS4Windows ni nada instalado.** Se empareja con el Bluetooth normal (PS + Start) y el kernel lo toma con el driver nativo **`hid-playstation`** como DualShock 4 (`054C:09CC`).
- Crea 3 dispositivos: `Wireless Controller` (botones/palancas, `js0`), `... Motion Sensors` y `... Touchpad`.
- BlueZ 5.85 con `UserspaceHID` por defecto (el HID pasa por `uhid`, ruta `/devices/virtual/misc/uhid/...`).
- El Bluetooth **no es un adaptador aparte**: es la parte BT del combo WiFi+BT **Qualcomm QCA6174** (`04ca:3016`, interno, comparte antena con el WiFi `wlp2s0`).

## Problema: respuesta de botones algo lenta

Se midió con `linux/linux-baja-latencia.sh`. El mando manda ~200 reportes/s pero **en ráfagas**: muchos pegados (~2 ms) y pausas de 17–35 ms.

| Prueba | p90 intervalo | ¿Ayudó? |
|---|---|---|
| Inicial | 19 ms (máx 32) | — |
| Sin autosuspend del adaptador + sin modo sniff (`aplicar`) | 16–17 ms (máx 28–35) | **Sí, se nota al jugar. Es lo que quedó instalado** |
| WiFi apagado / WiFi sin power_save | 17 ms | No → no es coexistencia WiFi/BT |
| HCI QoS Setup 2500 µs (el chip responde Success) | 17 ms | Casi nada |
| Output report `0xC4` (BTPollRate=4, como DS4Windows) | 17 ms | No, el clon lo ignora |

**Medición en el adaptador (`medir-hci`, con btmon):** las ráfagas ya llegan así desde la radio, no las arma BlueZ. **Conclusión: las ráfagas las genera el propio mando**; desde la PC no se puede bajar más. ~17 ms p90 es normal para un mando Bluetooth.

Otros hallazgos:
- El clon **no llena el timestamp ni el contador** del reporte 0x11 (siempre 0), así que no sirven para medir.
- Los bytes 1–2 del reporte de entrada 0x11 vienen como `c0 00`.
- El driver `hid-playstation` manda sus output reports con `0xC0` (sin poll rate); DS4Windows mandaba `0xC4`. No cambió nada.

## Qué quedó instalado (persistente, sobrevive reinicios)

| Archivo | Qué hace |
|---|---|
| `/etc/modprobe.d/btusb-sin-autosuspend.conf` | `options btusb enable_autosuspend=n` |
| `/etc/udev/rules.d/50-bt-sin-autosuspend.rules` | Pone `power/control=on` al adaptador (aquí `04ca:3016`) |
| `/etc/systemd/system/bt-sin-sniff.service` | Tras arrancar `bluetooth.service` ejecuta `hciconfig hci0 lp RSWITCH` (quita SNIFF/HOLD) |

Estos ajustes son del adaptador, no del mando: cada vez que el mando se conecta ya usa esta configuración.

## Script `linux/linux-baja-latencia.sh`

Detecta solo el mando (por nombre HID "Wireless Controller") y el adaptador (`hci0`). Se puede forzar con `MANDO_MAC=...`, `MANDO_NOMBRE=...` o `HCI=...`.

```bash
sudo ./linux/linux-baja-latencia.sh              # aplicar (lo que quedó instalado)
sudo ./linux/linux-baja-latencia.sh deshacer     # quitarlo todo
sudo ./linux/linux-baja-latencia.sh medir        # intervalos de reporte vistos por el kernel (sensor de movimiento, 10 s)
sudo ./linux/linux-baja-latencia.sh medir-hci    # intervalos en el adaptador (btmon, 6 s)
sudo ./linux/linux-baja-latencia.sh qos [us]     # prueba: HCI QoS Setup (temporal, hasta desconectar)
sudo ./linux/linux-baja-latencia.sh pollrate [n] # prueba: output report 0xC0|n (temporal)
```

## Comprobación rápida de que todo está bien

```bash
bluetoothctl info AA:BB:CC:DD:EE:FF | grep Connected      # Connected: yes
hciconfig -a hci0 | grep -i policy                        # Link policy: RSWITCH   (sin SNIFF)
cat /sys/module/btusb/parameters/enable_autosuspend       # N
systemctl is-enabled bt-sin-sniff.service                 # enabled
sudo ./linux/linux-baja-latencia.sh medir                       # p90 ~17 ms es lo normal de este mando
```

Si después de **suspender/hibernar** la laptop vuelve a sentirse lento y `Link policy` muestra otra vez `SNIFF`, el adaptador se reinició y perdió el ajuste: `sudo systemctl restart bt-sin-sniff.service` y reconectar el mando.

## Si vuelve a ir lento: por dónde seguir

1. Medir con `medir`. Si da ~17 ms p90, el Bluetooth está como siempre: el retraso viene del juego (Steam Input, Proton/Wine, V-Sync).
2. Si da mucho peor, revisar la tabla de comprobación de arriba.
3. Pendiente sin probar: `UserspaceHID=false` en `/etc/bluetooth/input.conf` (no hizo falta, porque las ráfagas no venían de BlueZ).
4. Única mejora de hardware posible: un adaptador Bluetooth USB externo (chip Intel o Realtek) con antena propia; aun así, las ráfagas del mando probablemente sigan.
