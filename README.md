# Mando genérico "de PS3" por Bluetooth (se hace pasar por DualShock 4)

Guías y scripts para usar sin cable, en **Windows** y **Linux**, esos mandos genéricos que se venden como "inalámbrico para PS3" pero que **por Bluetooth se presentan como un mando de PS4**.

> La historia completa está en mi blog: **[ENLACE AL POST]**

## ¿Es tu mando?

Probablemente sí, si te pasa esto:

| | Lo que ves |
|---|---|
| **Con cable USB** | Windows lo detecta como **"Controlador de Xbox 360"** (`VID_045E&PID_028E`) y nunca como mando de Sony |
| **Por Bluetooth** | Con el mando apagado, **PS + Start** hace parpadear rápido las luces y aparece como **"Wireless Controller"** (`054C:09CC`, DualShock 4 v2) |
| **Lo que no sirve** | BthPS3, DsHidMini, ScpToolkit y MotioninJoy: el mando no entra en "modo PS3" |

Si tu mando es otro modelo, prueba otras combinaciones (PS + Select, PS + Triángulo…) **sin cable** hasta que las luces parpadeen rápido.

## Guías

- **[Windows](guia-windows.md):** emparejarlo, DS4Windows + ViGEmBus para que los juegos lo vean como mando de Xbox, y cómo resolví el error *"failed CRC-32 checks"*.
- **[Linux](guia-linux.md):** funciona sin instalar nada. Además: cómo medí y mejoré la respuesta de los botones.
- **[Notas técnicas](NOTAS-TECNICAS.md):** IDs, formato de los reportes, mediciones y cómo diagnosticar problemas.

## Scripts

| Carpeta | Qué hay |
|---|---|
| [`windows/`](windows/) | PowerShell: escanear Bluetooth, leer los reportes HID crudos y comprobar el CRC, probar los reportes de salida. Uso: `powershell -NoProfile -ExecutionPolicy Bypass -File windows\analizar-hid.ps1` (con DS4Windows cerrado) |
| [`linux/`](linux/) | `linux-baja-latencia.sh`: aplica los ajustes de latencia del Bluetooth y mide cada cuánto llegan los datos del mando. Necesita `bluez` (`hciconfig`, `hcitool`, `btmon`) y `python3` |

## Estado

Probado con un solo mando genérico, en Windows 10 22H2 (DS4Windows 3.9.9, ViGEmBus 1.22.0) y Ubuntu 26.04 (kernel 7.0, BlueZ 5.85). Estos clones cambian mucho entre modelos: si el tuyo se comporta distinto, [abre un issue](../../issues) y cuéntalo.

## Licencia

[MIT](LICENSE). Los scripts se usan bajo tu propio riesgo. Este proyecto no tiene relación con Sony, Microsoft ni con los autores de DS4Windows o ViGEmBus.
