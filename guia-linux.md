# Mi mando genérico "de PS3" en Linux: conexión por Bluetooth y cómo mejoré la respuesta de los botones

Después de pelearme con el mando en Windows (lo cuento en la [guía de Windows](guia-windows.md)), lo conecté en Linux. La buena noticia es que **en Linux es mucho más fácil**: no hace falta instalar nada. La mala es que los botones se sentían **un poco lentos**, así que me puse a medir qué pasaba.

> **Resumen corto:** el mando se empareja con **PS + Start** y Linux lo reconoce solo como mando de PS4 (DualShock 4), con su driver incluido. Para la lentitud, lo que ayudó fue que el adaptador Bluetooth **no ahorre energía** y quitar el **modo sniff** del enlace. Todo eso lo hace el script [`linux/linux-baja-latencia.sh`](linux/linux-baja-latencia.sh).

---

## Índice

1. [Mi equipo](#1-mi-equipo)
2. [Emparejar el mando](#2-emparejar-el-mando)
3. [Comprobar que funciona](#3-comprobar-que-funciona)
4. [En los juegos](#4-en-los-juegos)
5. [El problema: los botones se sentían lentos](#5-el-problema-los-botones-se-sentían-lentos)
6. [La solución: el script](#6-la-solución-el-script)
7. [Lo que probé y no sirvió (para que no pierdas tiempo)](#7-lo-que-probé-y-no-sirvió-para-que-no-pierdas-tiempo)
8. [Cómo medir tu propio mando](#8-cómo-medir-tu-propio-mando)
9. [Problemas comunes](#9-problemas-comunes)
10. [Deshacer los cambios](#10-deshacer-los-cambios)

---

## 1. Mi equipo

- **Sistema:** Ubuntu 26.04 (kernel 7.0, BlueZ 5.85). Debería funcionar igual en cualquier distribución reciente.
- **Laptop:** la misma de la guía de Windows. Su Bluetooth va **dentro del mismo chip que el WiFi** (Qualcomm QCA6174), y por dentro se conecta como un dispositivo USB (`04ca:3016`).
- **Mando:** el mismo genérico "inalámbrico para PS3", que por Bluetooth dice ser un **"Wireless Controller"** (DualShock 4, `054C:09CC`).

---

## 2. Emparejar el mando

Con la configuración de Bluetooth del escritorio:

1. Con el mando **apagado**, mantén **PS + Start** hasta que las luces parpadeen rápido.
2. **Configuración → Bluetooth** → elige **"Wireless Controller"**.

O desde la terminal:

```bash
bluetoothctl
```

Y dentro de `bluetoothctl` (cambia la dirección por la que te aparezca en el `scan`):

```
scan on
pair AA:BB:CC:DD:EE:FF
trust AA:BB:CC:DD:EE:FF
connect AA:BB:CC:DD:EE:FF
scan off
exit
```

El `trust` hace que después se reconecte solo al presionar **PS**.

---

## 3. Comprobar que funciona

Linux trae un driver para los mandos de PlayStation (`hid-playstation`) que lo toma automáticamente. Para verlo:

```bash
sudo dmesg | grep -i playstation
```

Debe aparecer algo como `Registered DualShock4 controller`. El mando crea tres dispositivos: **Wireless Controller** (botones y palancas), **Motion Sensors** (giroscopio) y **Touchpad**.

Para probar los botones sirve [gamepad-tester.com](https://gamepad-tester.com/) en el navegador, o `evtest` en la terminal:

```bash
sudo apt install evtest
```
```bash
sudo evtest
```

A diferencia de Windows, **aquí los botones salieron bien a la primera**: el driver de Linux no hace caso de la descripción rota que manda el clon.

---

## 4. En los juegos

**No hace falta DS4Windows ni nada parecido.** Los juegos nativos de Linux (casi todos usan SDL) y Steam reconocen el mando de PS4 directamente, y los de Windows que corren con Proton/Wine también.

---

## 5. El problema: los botones se sentían lentos

Funcionaba, pero se sentía un poco "pesado". Para no adivinar, **medí** cada cuánto llegaban los datos del mando. El truco: el **sensor de movimiento** del mando manda datos todo el tiempo, aunque no toques nada, así que sirve para medir sin tener que mover las palancas.

El resultado:

```
Reportes: 2000  (~200 Hz)
Intervalo mediana 2.2 ms | p90 19.0 ms | máx 32.2 ms
```

¿Qué significa? El mando manda unos 200 reportes por segundo, que estaría bien, pero **en ráfagas**: la mayoría llegan casi pegados (2 ms) y cada tanto hay pausas de **20 a 30 ms**. En esas pausas, si aprietas un botón, el juego se entera tarde.

Dos ajustes de Linux empeoraban esas pausas:

1. **Ahorro de energía del adaptador Bluetooth** (*autosuspend*). Linux deja que el adaptador "se duerma" a ratos.
2. **Modo sniff.** Es un modo de ahorro del Bluetooth en el que el mando solo puede transmitir en momentos fijos, en vez de en cualquier momento.

---

## 6. La solución: el script

Hice un script que desactiva esas dos cosas y deja los cambios fijos, aunque reinicies. Descárgalo:

```bash
git clone https://github.com/otras-maneras/clon-ps3-dualshock4-bluetooth.git
```
```bash
cd clon-ps3-dualshock4-bluetooth
```

Y aplícalo:

```bash
sudo ./linux/linux-baja-latencia.sh
```

Después **apaga y prende el mando** para que se conecte con la configuración nueva.

Qué deja instalado:

| Archivo | Para qué |
|---|---|
| `/etc/modprobe.d/btusb-sin-autosuspend.conf` | Que el driver Bluetooth no use ahorro de energía |
| `/etc/udev/rules.d/50-bt-sin-autosuspend.rules` | Que tu adaptador quede siempre encendido |
| `/etc/systemd/system/bt-sin-sniff.service` | Cada vez que arranca el Bluetooth, quita el modo sniff |

Son ajustes **del adaptador**, no del mando: sirven para cualquier mando que conectes.

**Resultado:** al jugar se nota mejor. En números la mejora es moderada (p90 de 19 a 16–17 ms, y los picos más raros desaparecen), pero justamente esos picos son los que se sienten.

> El script detecta solo el mando (por el nombre "Wireless Controller") y el adaptador (`hci0`). Si tu mando tiene otro nombre o tienes varios adaptadores: `sudo MANDO_NOMBRE="Otro nombre" HCI=hci1 ./linux/linux-baja-latencia.sh`.

---

## 7. Lo que probé y no sirvió (para que no pierdas tiempo)

| Prueba | Resultado (p90) | Conclusión |
|---|---|---|
| Apagar el WiFi | 17 ms | No es interferencia del WiFi, aunque comparten chip |
| Quitar el ahorro de energía del WiFi | 17 ms | Tampoco |
| Pedirle al chip Bluetooth que consulte al mando cada 2,5 ms (*QoS*) | 17 ms | El chip acepta, pero no cambia nada |
| Pedirle al mando reportes cada 4 ms, igual que hace DS4Windows | 17 ms | El clon lo ignora |

Para salir de dudas medí también **en el adaptador Bluetooth**, antes de que los datos pasen por el sistema, y las ráfagas ya llegaban así. O sea: **las ráfagas las arma el propio mando**. Es una limitación del clon y desde la PC no se puede corregir más. De todas formas, ~17 ms en el peor caso es parecido a un mando Bluetooth normal.

Si haces estas pruebas tú, el script las tiene como `qos` y `pollrate` (ver abajo). Son temporales: se pierden al reconectar el mando.

---

## 8. Cómo medir tu propio mando

Con el mando conectado y sin tocarlo:

```bash
sudo ./linux/linux-baja-latencia.sh medir
```

Mide durante 10 s cada cuánto llegan los reportes al sistema. Fíjate en el **p90**: es el intervalo que se supera solo el 10% de las veces.

| p90 | Qué significa |
|---|---|
| ~4–8 ms | Excelente, los datos llegan parejos |
| ~15–20 ms | Llegan en ráfagas (como mi clon). Se puede jugar normal |
| 30 ms o más | Algo anda mal: revisa la conexión o aplica el script |

Para saber **dónde** se forman las ráfagas:

```bash
sudo ./linux/linux-baja-latencia.sh medir-hci
```

Esto mide en el adaptador Bluetooth, con `btmon`. Si aquí sale parejo pero `medir` no, el problema está en el sistema y no en el mando.

Pruebas extra (temporales):

```bash
sudo ./linux/linux-baja-latencia.sh qos 2500
```
```bash
sudo ./linux/linux-baja-latencia.sh pollrate 4
```

---

## 9. Problemas comunes

### Después de suspender la laptop vuelve a ir lento
A veces el adaptador se reinicia al volver de la suspensión y pierde el ajuste. Compruébalo:

```bash
hciconfig -a hci0 | grep -i policy
```

Debe decir `Link policy: RSWITCH`. Si también dice `SNIFF`:

```bash
sudo systemctl restart bt-sin-sniff.service
```

Y apaga y prende el mando.

### No conecta
Igual que en Windows, lo más efectivo es **quitarlo y emparejarlo de nuevo**:

```bash
bluetoothctl remove AA:BB:CC:DD:EE:FF
```

Y repite el [paso 2](#2-emparejar-el-mando).

### Uso la misma PC con Windows y Linux (dual boot)
Cada sistema guarda su propia "llave" de emparejamiento, y el mando solo recuerda una. Así que, al cambiar de sistema, lo más probable es que tengas que **emparejarlo de nuevo**. Hay herramientas que copian la llave de Windows a Linux para evitarlo, pero eso no lo probé.

### Sigue sintiéndose lento en un juego
Si `medir` da ~17 ms o menos, el Bluetooth está bien y el retraso viene de otro lado. Lo más común es el **V-Sync** del juego, Steam Input o la capa de Proton/Wine.

---

## 10. Deshacer los cambios

```bash
sudo ./linux/linux-baja-latencia.sh deshacer
```

Quita todo lo que instaló el script. El ahorro de energía del adaptador vuelve después de reiniciar.
