# Cómo logré conectar mi mando genérico "de PS3" a la PC por Bluetooth (después de semanas jugando con cable)

Hace un tiempo me compré un mando genérico de esos que venden como **"control inalámbrico para PS3"**. Era barato, se veía bien y decía Bluetooth en la caja. Lo conecté a la PC con el cable USB y funcionó a la primera… pero cuando quise usarlo **sin cable**, nada. Windows no lo encontraba, y en internet solo encontraba tutoriales viejos, programas abandonados y respuestas que no aplicaban a mi mando.

Así que **jugué semanas con el cable colgando** hasta que me senté a investigarlo en serio. Esta es la guía de todo lo que probé, lo que **no** funcionó y lo que **sí** funcionó, por si tienes el mismo mando y la misma frustración.

> **Resumen corto:** muchos mandos genéricos "de PS3" por cable se presentan como **mando de Xbox 360**, pero por Bluetooth se hacen pasar por **mando de PS4 (DualShock 4)**. Se emparejan con el Bluetooth normal de Windows usando la combinación correcta de botones (en el mío, **PS + Start**). Después se usa **DS4Windows** para que los juegos lo vean como mando de Xbox.

> **¿Usas Linux?** Ahí es más fácil: mira la [guía de Linux](guia-linux.md).

---

## Índice

1. [Mi equipo](#1-mi-equipo)
2. [Lo primero que noté: Windows lo veía como mando de Xbox](#2-lo-primero-que-noté-windows-lo-veía-como-mando-de-xbox)
3. [Por qué un mando de PS3 no conecta por Bluetooth "normal"](#3-por-qué-un-mando-de-ps3-no-conecta-por-bluetooth-normal)
4. [Intento 1: ponerlo en "modo PS3" (no funcionó)](#4-intento-1-ponerlo-en-modo-ps3-no-funcionó)
5. [El descubrimiento: por Bluetooth se hace pasar por mando de PS4](#5-el-descubrimiento-por-bluetooth-se-hace-pasar-por-mando-de-ps4)
6. [Emparejarlo con Windows](#6-emparejarlo-con-windows)
7. [El siguiente problema: los botones no correspondían](#7-el-siguiente-problema-los-botones-no-correspondían)
8. [Limpieza: borrar restos de ScpToolkit](#8-limpieza-borrar-restos-de-scptoolkit)
9. [Instalar DS4Windows (y lo que necesita)](#9-instalar-ds4windows-y-lo-que-necesita)
10. [El último obstáculo: "failed CRC-32 checks"](#10-el-último-obstáculo-failed-crc-32-checks)
11. [¡Funcionando! Uso del día a día](#11-funcionando-uso-del-día-a-día)
12. [Problemas comunes y soluciones](#12-problemas-comunes-y-soluciones)
13. [¿Y con Android?](#13-y-con-android)
14. [Enlaces](#14-enlaces)

---

## 1. Mi equipo

- **PC:** Windows 10 (64 bits) con un adaptador Bluetooth USB genérico que usa el Bluetooth normal de Windows.
- **Mando:** genérico "inalámbrico para PS3", sin marca clara.

Si tu mando es parecido (genérico, vendido como "PS3 / PC / Android"), es muy probable que te pase lo mismo que a mí.

---

## 2. Lo primero que noté: Windows lo veía como mando de Xbox

Con el cable conectado, en el **Administrador de dispositivos** el mando aparecía como:

> **Controlador de Xbox 360 para Windows**

¡Ni siquiera como mando de PlayStation! Muchos genéricos hacen esto a propósito: con cable se presentan como mando de Xbox 360 (modo **XInput**), así funcionan directo en casi cualquier juego de PC.

**Truco para verlo tú:** Administrador de dispositivos → clic derecho sobre el mando → Propiedades → Detalles → **Id. de hardware**. El mío decía `VID_045E&PID_028E`, que es el identificador del mando de Xbox 360 con cable.

---

## 3. Por qué un mando de PS3 no conecta por Bluetooth "normal"

Esto me costó entenderlo. Un mando de PS3 (el original de Sony y los clones que lo imitan bien) **no se empareja como unos audífonos**:

1. **No hace búsqueda.** La PS3 le "graba" por cable USB la dirección Bluetooth del equipo al que debe conectarse. Sin eso, el mando no sabe a quién llamar.
2. **Windows rechaza la conexión** aunque tenga la dirección, porque el mando de PS3 usa una forma de conectar que no es estándar.

Para el mando de PS3 **original** la solución moderna son los drivers gratuitos de Nefarius:

- [**BthPS3**](https://github.com/nefarius/BthPS3): hace que Windows acepte la conexión Bluetooth del mando de PS3.
- [**DsHidMini**](https://docs.nefarius.at/projects/DsHidMini/): el driver del mando. Al conectarlo por cable le graba solo la dirección Bluetooth de tu PC.

> ⚠️ Olvídate de **ScpToolkit** y **MotioninJoy**: están abandonados hace años, dan problemas en Windows 10/11 y dejan drivers basura instalados (más sobre esto en la [sección 8](#8-limpieza-borrar-restos-de-scptoolkit)).

---

## 4. Intento 1: ponerlo en "modo PS3" (no funcionó)

Para que DsHidMini le grabe la dirección, el mando tiene que estar conectado por cable **en modo PS3**, o sea, que Windows lo vea como mando de Sony (`VID_054C&PID_0268`) y no como mando de Xbox.

Muchos genéricos cambian de modo con alguna combinación de botones, así que con el cable conectado probé:

- Mantener **PS** entre 5 y 10 segundos.
- **PS + Select**, **PS + Start**.
- **PS + Triángulo**, **PS + X**, **PS + Cuadrado**.

**Ninguna funcionó.** El mío por cable **siempre** se presenta como mando de Xbox 360. Revisé el historial de dispositivos de Windows y nunca apareció como mando de Sony.

Así que el camino de BthPS3 + DsHidMini quedó descartado para mi mando, y **no los instalé**.

---

## 5. El descubrimiento: por Bluetooth se hace pasar por mando de PS4

Antes de rendirme probé otra cosa: **escanear qué dispositivos Bluetooth había cerca** mientras, **sin cable**, probaba combinaciones de botones en el mando.

Con **PS + Start** las luces empezaron a parpadear rápido, y en el escaneo apareció un dispositivo nuevo:

> **"Wireless Controller"**

¡Ese es el nombre que usa el **mando de PS4 (DualShock 4)**! Resulta que mi mando genérico:

| Conexión | Se presenta como |
|---|---|
| 🔌 Cable USB | Mando de **Xbox 360** |
| 📶 Bluetooth | Mando de **PS4** (DualShock 4) |

Esto era una gran noticia: el mando de PS4 **sí se empareja con el Bluetooth normal de Windows**, sin drivers especiales.

> 💡 **Si tu mando es otro modelo:** prueba las combinaciones de la sección 4 **sin cable** y con el mando apagado, hasta que las luces parpadeen rápido. Esa es la señal de que está en modo emparejamiento. Mientras tanto, ten abierta la ventana de "Agregar dispositivo Bluetooth" de Windows, que también busca dispositivos.

---

## 6. Emparejarlo con Windows

1. Con el mando **apagado**, mantén **PS + Start** hasta que las luces parpadeen rápido.
2. En Windows: **Configuración → Dispositivos → Bluetooth y otros dispositivos → Agregar Bluetooth u otro dispositivo → Bluetooth**.
3. Elige **"Wireless Controller"**. Si te pide PIN, pon `0000`.

En el Administrador de dispositivos ahora aparecía como un mando de Sony (`054C:09CC`, la segunda versión del DualShock 4). ¡Por fin sin cable!

---

## 7. El siguiente problema: los botones no correspondían

Para probarlo abrí el panel de prueba de Windows: tecla **Windows + R** → escribe `joy.cpl` → Enter → selecciona el mando → **Propiedades**.

Y era un desastre: **los botones aparecían como ejes y los ejes como botones**.

Hay dos razones:

1. **El clon le describe mal sus botones a Windows.** Es un defecto del genérico.
2. Aunque estuviera bien, **la mayoría de los juegos de PC solo entienden mandos de Xbox**, no de PS4. Steam lo traduce solo, pero yo **no juego en Steam**.

La solución para las dos cosas es **DS4Windows**, un programa gratuito que:

- lee el mando de PS4 directamente, sin hacer caso de la descripción rota del clon,
- crea un **mando de Xbox 360 virtual** que cualquier juego reconoce,
- muestra la batería y deja reasignar botones, cambiar la luz y ajustar las palancas.

> Si juegas **solo en Steam**, quizá no necesites DS4Windows: Steam reconoce mandos de PS4 directamente. Igual puede tocarte el problema de la conexión de la [sección 10](#10-el-último-obstáculo-failed-crc-32-checks).

---

## 8. Limpieza: borrar restos de ScpToolkit

Antes de instalar nada nuevo revisé si había drivers viejos, y encontré uno: en el Administrador de dispositivos, dentro de **Dispositivos del sistema**, estaba **"Scp Virtual Bus Driver"** con error (driver sin firma). Era un resto de **ScpToolkit**, que alguna vez instalé intentando lo mismo.

Ese driver **choca** con ViGEmBus (el driver que usa DS4Windows), así que hay que quitarlo.

**Cómo lo quité:** abre **PowerShell como administrador**.

1. Busca el nombre del paquete del driver:
   ```powershell
   pnputil /enum-drivers | Select-String -Context 1,4 scpvbus
   ```
   Fíjate en el **"Nombre publicado"**, algo como `oem86.inf`. El número cambia en cada PC.

2. Quita el dispositivo y el driver. Reemplaza `oem86.inf` por el tuyo:
   ```powershell
   Get-PnpDevice -FriendlyName "Scp Virtual Bus Driver" | ForEach-Object { pnputil /remove-device $_.InstanceId }
   pnputil /delete-driver oem86.inf /uninstall /force
   ```

> ⚠️ Hay un servicio de Windows llamado **"SCPolicySvc"**: tiene un nombre parecido pero es de **tarjetas inteligentes** y **no tiene nada que ver**. No lo toques.

Si no tienes ese dispositivo, sáltate este paso.

---

## 9. Instalar DS4Windows (y lo que necesita)

Hacen falta **3 cosas**, en este orden:

| # | Qué | Para qué | Descarga |
|---|---|---|---|
| 1 | **.NET 8 Desktop Runtime** (x64) | Sin esto DS4Windows no abre | [dotnet.microsoft.com/download/dotnet/8.0](https://dotnet.microsoft.com/download/dotnet/8.0). Busca **".NET Desktop Runtime" → Windows x64** |
| 2 | **ViGEmBus** | El driver que crea el mando de Xbox virtual | [github.com/nefarius/ViGEmBus/releases](https://github.com/nefarius/ViGEmBus/releases) |
| 3 | **DS4Windows** | El programa | [github.com/schmaldeo/DS4Windows/releases](https://github.com/schmaldeo/DS4Windows/releases). Descarga el `..._x64.zip` |

Versiones que usé: .NET 8.0.31, ViGEmBus 1.22.0 y DS4Windows 3.9.9.

**Pasos:**

1. Instala **.NET 8 Desktop Runtime** (siguiente, siguiente).
2. Instala **ViGEmBus** y acepta el permiso de administrador. Si quieres comprobarlo: en el Administrador de dispositivos, dentro de *Dispositivos del sistema*, debe aparecer **"Nefarius Virtual Gamepad Emulation Bus"**.
3. **Descomprime DS4Windows** en una carpeta fija (por ejemplo `Documentos\DS4Windows`) y abre `DS4Windows.exe`.
4. La primera vez pregunta **dónde guardar la configuración**:
   - **AppData**: se guarda en tu usuario de Windows. Es lo más recomendable.
   - **Program Folder**: se guarda dentro de la carpeta del programa. También funciona, pero no borres ni muevas esa carpeta por partes. Yo elegí esta sin querer y no pasó nada.
5. Si sale una ventana de bienvenida que ofrece instalar ViGEmBus, ciérrala, porque ya lo instalaste.

> ℹ️ **DS4Windows y ViGEmBus ya no reciben actualizaciones:** sus autores archivaron los proyectos. Aun así siguen funcionando bien en Windows 10, y es lo que usa la mayoría de la gente para esto. Usé el fork de *schmaldeo*, que continuó el DS4Windows original de *Ryochan7*.

---

## 10. El último obstáculo: "failed CRC-32 checks"

Abrí DS4Windows, y el mando aparecía y desaparecía al instante. En el registro (pestaña **Log**) salía esto una y otra vez:

```
Found Controller: XX:XX:XX:XX:XX:XX (BT) (DS4 v.2).
...failed CRC-32 checks 10 times. Disconnecting
```

La "suma de control" (CRC) es una verificación que va en cada paquete de datos de un mando de PS4. Como mi mando dice ser un DualShock 4 original, DS4Windows le exige que esa verificación sea perfecta, y **no hay ninguna opción para desactivarla**.

Primero pensé que el clon mandaba datos corruptos y que no había nada que hacer. Pero antes de rendirme **leí los datos crudos del mando** con un pequeño script en PowerShell que usa la API HID de Windows ([`windows/analizar-hid.ps1`](windows/analizar-hid.ps1)), y descubrí que:

- ✅ el mando manda los paquetes en el formato correcto de un DualShock 4,
- ✅ **la verificación CRC era correcta en el 100% de los paquetes** (casi mil en 5 segundos),
- ✅ también acepta bien las órdenes de luz y vibración.

**El mando estaba bien. El problema era la conexión Bluetooth.**

En el **Visor de eventos** de Windows (*Registros de Windows → Sistema*) aparecían mensajes como estos:

- *"Windows rechazó la conexión de un dispositivo porque este no estableció el cifrado antes de la conexión de nivel de servicio."*
- *"Error en la conexión inicial con el dispositivo HID de Bluetooth…"*. Después de este, **Windows borró solo el emparejamiento**.

Además, en el Administrador de dispositivos el "Bluetooth HID Device" del mando había quedado con **error código 10** ("no se puede iniciar").

### ✅ La solución

Quitar el mando y **emparejarlo de nuevo desde cero**:

1. **Configuración → Bluetooth** → selecciona **"Wireless Controller"** → **Quitar dispositivo**.
2. Mando apagado → **PS + Start** hasta que parpadee rápido.
3. **Agregar dispositivo → Bluetooth → "Wireless Controller"**.
4. Abre DS4Windows otra vez.

Esta vez el registro mostró:

```
Found Controller: XX:XX:XX:XX:XX:XX (BT) (DS4 v.2).
Plugging in virtual X360 controller (XInput slot #1) in output slot #1
Controller 1 is using Profile "Default". Battery level is 100%
```

**¡Sin errores!** 🎉 Y apareció un **"Controlador de Xbox 360 para Windows"** virtual.

> 💡 **Moraleja:** si DS4Windows te dice "failed CRC-32 checks" con un mando genérico, **no asumas que el mando es incompatible**. Prueba primero a **quitar el emparejamiento y emparejarlo de nuevo**.

---

## 11. ¡Funcionando! Uso del día a día

Lo de arriba se hace **una sola vez**. En el día a día:

1. Abre **DS4Windows**. Puedes hacer que arranque solo con Windows en **Settings → "Run at Startup"**.
2. Presiona **PS** en el mando y se conecta solo en un par de segundos.
3. A jugar. Los juegos lo ven como **mando de Xbox 360**.

Lo probé: apagué el mando, lo prendí con PS y **se reconectó solo**, sin repetir el emparejamiento.

**Para comprobar que los botones están bien:** con DS4Windows abierto, en `joy.cpl` selecciona **"Controller (Xbox 360 For Windows)"**, **no** "Wireless Controller", y abre Propiedades. También sirve [gamepad-tester.com](https://gamepad-tester.com/) en el navegador.

**Equivalencia de botones** (PS4 → Xbox):

| PlayStation | Xbox |
|---|---|
| ✖ X | A |
| ⭕ Círculo | B |
| ⬜ Cuadrado | X |
| 🔺 Triángulo | Y |
| L1 / R1 | LB / RB |
| L2 / R2 | LT / RT |
| Select (Share) | Back |
| Start (Options) | Start |
| PS | Guía (botón Xbox) |

**Con cable** sigue funcionando como siempre: es un mando de Xbox 360 directo, sin necesidad de DS4Windows.

---

## 12. Problemas comunes y soluciones

### El mando no se conecta o Windows lo bota
Es lo que más me pasó con este clon, que a veces se reconecta mal. Solución: **quitarlo y emparejarlo de nuevo** (ver [sección 10](#-la-solución)).

### "Bluetooth HID Device" con error código 10
En el Administrador de dispositivos, clic derecho → **Deshabilitar** y luego **Habilitar**. Si sigue igual, quítalo y emparéjalo de nuevo.

### El cursor del mouse se mueve solo
DS4Windows puede usar el panel táctil del mando como mouse, y eso se activa o desactiva con **PS + panel táctil**. Mi genérico a veces lo activaba sin querer. Presiona la combinación otra vez para apagarlo, o desactiva esa función en el perfil.

### Los botones siguen cambiados en algún juego
En DS4Windows: **Profiles → Edit** y reasigna el botón que quieras.

### El juego detecta dos mandos o hace acciones dobles
El juego está viendo a la vez el mando de PS4 original y el de Xbox virtual. Se soluciona con [**HidHide**](https://github.com/nefarius/HidHide/releases), del mismo autor de ViGEmBus, que oculta el mando original a los juegos. Yo no lo necesité.

---

## 13. ¿Y con Android?

Android reconoce los mandos de PS4 sin instalar nada:

1. Mando apagado → **PS + Start**.
2. En el celular: **Ajustes → Bluetooth → Vincular nuevo dispositivo → "Wireless Controller"**.

⚠️ **Ojo:** los mandos tipo PS4 normalmente **recuerdan un solo equipo a la vez**. Si lo emparejas con el celular, lo más probable es que al volver a la PC tengas que **quitarlo y emparejarlo de nuevo** en Windows, y viceversa. Algunos clones recuerdan dos equipos, así que vale la pena probarlo.

---

## 14. Enlaces

**Lo que usé (y funcionó):**
- [.NET 8 Desktop Runtime (Microsoft)](https://dotnet.microsoft.com/download/dotnet/8.0)
- [ViGEmBus (Nefarius)](https://github.com/nefarius/ViGEmBus/releases)
- [DS4Windows (fork de schmaldeo)](https://github.com/schmaldeo/DS4Windows/releases)

**En este repositorio:**
- [Guía de Linux](guia-linux.md): conexión y cómo medir o mejorar la latencia.
- [Scripts de Windows](windows/): escanear Bluetooth, leer y analizar los reportes HID del mando.
- [Notas técnicas](NOTAS-TECNICAS.md): detalles para diagnosticar.

**Útiles según tu caso:**
- [HidHide (Nefarius)](https://github.com/nefarius/HidHide/releases): ocultar el mando original si el juego lo detecta doble.
- [BthPS3 (Nefarius)](https://github.com/nefarius/BthPS3): para mandos de PS3 **originales** o clones que sí entran en modo PS3 por cable.
- [DsHidMini (Nefarius)](https://docs.nefarius.at/projects/DsHidMini/): driver para mandos de PS3, junto con BthPS3.
- [Gamepad Tester](https://gamepad-tester.com/): probar el mando desde el navegador.

**Lo que NO recomiendo:** ScpToolkit y MotioninJoy. Están abandonados y dejan drivers que chocan con todo lo moderno.

---

*Si te sirvió o tu mando se comportó distinto (otra combinación de botones, otro nombre en Bluetooth), cuéntalo en los comentarios: estos genéricos cambian mucho entre modelos y a otros les puede servir.* 🎮
