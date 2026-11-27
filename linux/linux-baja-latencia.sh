#!/usr/bin/env bash
# Ajustes de latencia y mediciones para mandos Bluetooth tipo DualShock 4 ("Wireless Controller")
# en Linux, pensado para clones "de PS3" que por Bluetooth se hacen pasar por mando de PS4.
# Ver guia-linux.md.
#
# Detecta solo el mando (por nombre) y el adaptador (hci0). Se puede forzar con variables:
#   MANDO_NOMBRE="Wireless Controller"   nombre HID del mando
#   MANDO_MAC=AA:BB:CC:DD:EE:FF          dirección del mando
#   HCI=hci0                             adaptador Bluetooth
#   ej.: sudo MANDO_MAC=AA:BB:CC:DD:EE:FF ./linux-baja-latencia.sh medir
#
# Uso:
#   sudo ./linux-baja-latencia.sh            -> aplica los ajustes (persistentes)
#   sudo ./linux-baja-latencia.sh deshacer   -> los quita
#   sudo ./linux-baja-latencia.sh medir      -> mide cada cuánto llegan reportes (10 s)
#   sudo ./linux-baja-latencia.sh medir-hci  -> mide lo mismo pero en el adaptador Bluetooth (antes de BlueZ)
#   sudo ./linux-baja-latencia.sh qos [us]   -> pide al chip consultar al mando más seguido (prueba, hasta desconectar)
#   sudo ./linux-baja-latencia.sh pollrate [n] -> pide al mando reportes cada n ms, como DS4Windows (BTPollRate)
set -euo pipefail

MANDO_NOMBRE=${MANDO_NOMBRE:-Wireless Controller}
HCI=${HCI:-hci0}
MODPROBE=/etc/modprobe.d/btusb-sin-autosuspend.conf
UDEV=/etc/udev/rules.d/50-bt-sin-autosuspend.rules
SERVICE=/etc/systemd/system/bt-sin-sniff.service

[[ $EUID -eq 0 ]] || { echo "Ejecuta con sudo"; exit 1; }

# Dirección del mando: la de MANDO_MAC o la del dispositivo HID conectado con ese nombre.
detectar_mac() {
  local u
  for u in /sys/class/hidraw/hidraw*/device/uevent; do
    [[ -f $u ]] || continue
    if grep -qx "HID_NAME=${MANDO_NOMBRE}" "$u"; then sed -n 's/^HID_UNIQ=//p' "$u" | tr a-f A-F; return; fi
  done
}
MAC=${MANDO_MAC:-$(detectar_mac)}
MAC=${MAC^^}
necesita_mando() { [[ -n $MAC ]] || { echo "No encuentro el mando \"$MANDO_NOMBRE\" conectado. Prende el mando o usa MANDO_MAC=..."; exit 1; }; }

medir() {
  local ev
  ev=$(grep -lx "${MANDO_NOMBRE} Motion Sensors" /sys/class/input/event*/device/name 2>/dev/null | head -1 | xargs -r dirname | xargs -r dirname | xargs -r basename || true)
  [[ -n $ev ]] || { echo "No encuentro \"${MANDO_NOMBRE} Motion Sensors\". ¿Está conectado el mando?"; exit 1; }
  echo "Midiendo en /dev/input/$ev (sensor de movimiento, emite en cada reporte) durante 10 s..."
  python3 -I - "$ev" <<'EOF'
import struct, time, sys
f = open('/dev/input/' + sys.argv[1], 'rb'); fmt = 'llHHi'; sz = struct.calcsize(fmt)
t0 = time.time(); syn = []
while time.time() - t0 < 10:
    s, u, typ, code, val = struct.unpack(fmt, f.read(sz))
    if typ == 0 and code == 0: syn.append(s + u / 1e6)
d = sorted(b - a for a, b in zip(syn, syn[1:]))
print(f"Reportes: {len(syn)}  (~{len(syn)/10:.0f} Hz)")
if d: print(f"Intervalo mediana {d[len(d)//2]*1e3:.1f} ms | p90 {d[int(len(d)*.9)]*1e3:.1f} ms | máx {d[-1]*1e3:.1f} ms")
EOF
  echo "Modo del enlace:"; hcitool con
}

medir_hci() {
  # Captura 6 s de tráfico HCI y mide cada cuánto llegan los paquetes del mando desde el adaptador.
  local f; f=$(mktemp --suffix=.btsnoop)
  echo "Capturando tráfico Bluetooth 6 s (no hace falta tocar el mando)..."
  timeout 6 btmon -w "$f" >/dev/null 2>&1 || true
  python3 -I - "$f" <<'EOF'
import struct, sys, collections
d = open(sys.argv[1], 'rb').read()
assert d[:8] == b'btsnoop\0', 'archivo raro'
i = 16; ts = collections.defaultdict(list)
while i + 24 <= len(d):
    olen, ilen, flags, drops, t = struct.unpack('>IIIIq', d[i:i+24]); p = d[i+24:i+24+ilen]; i += 24 + ilen
    if flags & 0xffff == 5 and len(p) >= 4:          # ACL recibido
        h, ln = struct.unpack('<HH', p[:4])
        if (h >> 12) & 3 != 1: ts[h & 0xfff].append((t, ln, p))   # inicio de paquete (no continuación)
if not ts: print("No se vieron paquetes ACL"); sys.exit()
h, v = max(ts.items(), key=lambda kv: len(kv[1]))
t = [x[0] for x in v]; iv = sorted((b - a) / 1000 for a, b in zip(t, t[1:]))
print(f"Handle {h}: {len(t)} paquetes ACL (~{len(t)/((t[-1]-t[0])/1e6):.0f}/s), tamaño típico {collections.Counter(x[1] for x in v).most_common(1)[0][0]} bytes")
print(f"Intervalo en el adaptador: mediana {iv[len(iv)//2]:.1f} ms | p90 {iv[int(len(iv)*.9)]:.1f} ms | máx {iv[-1]:.1f} ms")
# Reloj interno del mando (reporte 0x11: ACL4 + L2CAP4 + a1 11 + 2 bytes; timestamp en offset 21-22, contador en 18)
r = [x for x in v if len(x[2]) > 23 and x[2][8] == 0xA1 and x[2][9] == 0x11]
if len(r) > 10:
    st = [struct.unpack('<H', x[2][21:23])[0] for x in r]
    dt = sorted(((b - a) & 0xffff) * 16 / 3 / 1000 for a, b in zip(st, st[1:]))   # unidades de 5.33 µs
    dc = collections.Counter((((r[k+1][2][18] >> 2) - (r[k][2][18] >> 2)) & 63) for k in range(len(r)-1))
    print(f"Reloj del mando entre reportes: mediana {dt[len(dt)//2]:.1f} ms | p90 {dt[int(len(dt)*.9)]:.1f} ms | máx {dt[-1]:.1f} ms")
    print(f"Saltos del contador: {dict(dc.most_common(4))}")
    print("Primeros 3 bytes de control del último reporte:", r[-1][2][10:13].hex(' '))
EOF
  rm -f "$f"
}

qos() {
  # Pide al chip Bluetooth latencia garantizada para el enlace del mando (HCI QoS Setup),
  # para que lo consulte más seguido en vez de cada ~19 ms. Dura hasta que el mando se desconecta.
  necesita_mando
  local lat=${1:-2500} h f
  h=$(hcitool con | awk -v m="$MAC" 'toupper($3)==m {print $5}')
  [[ -n $h ]] || { echo "El mando no está conectado"; exit 1; }
  le32() { printf '%02x %02x %02x %02x' $(( $1 & 255 )) $(( ($1>>8) & 255 )) $(( ($1>>16) & 255 )) $(( ($1>>24) & 255 )); }
  f=$(mktemp --suffix=.btsnoop)
  btmon -w "$f" >/dev/null 2>&1 & local pid=$!; sleep 0.5
  # handle, flags=0, service type=2 (garantizado), token rate=16000 B/s, peak=0, latencia, variación=sin límite
  hcitool cmd 0x02 0x0007 $(printf '%02x %02x' $(( h & 255 )) $(( h >> 8 ))) 00 02 $(le32 16000) 00 00 00 00 $(le32 "$lat") ff ff ff ff >/dev/null
  sleep 1; kill $pid 2>/dev/null; wait $pid 2>/dev/null || true
  echo "Pedido: latencia ${lat} µs en handle $h. Respuesta del chip:"
  btmon -r "$f" 2>/dev/null | grep -E -A9 "QoS Setup Complete|QoS Setup \(0x02\|0x0007\)" | grep -E "Status|Latency|Service|Complete|Command Status" || echo "  (sin respuesta: el chip puede no soportarlo)"
  rm -f "$f"
}

pollrate() {
  # Envía al mando el mismo reporte de salida 0x11 que DS4Windows (byte 1 = 0xC0 | n, luz azul),
  # para pedirle reportes cada n ms en vez de lo que use por defecto. Dura hasta que el driver mande otro.
  necesita_mando
  local n=${1:-4} raw=""
  for u in /sys/class/hidraw/hidraw*/device/uevent; do
    grep -qi "HID_UNIQ=${MAC}" "$u" && raw=/dev/$(basename "$(dirname "$(dirname "$u")")")
  done
  [[ -n $raw ]] || { echo "No encontré el hidraw del mando"; exit 1; }
  python3 -I - "$raw" "$n" <<'EOF'
import sys, zlib
out = bytearray(78)
out[0] = 0x11; out[1] = 0xC0 | int(sys.argv[2]); out[3] = 0x07; out[4] = 0x04
out[10] = 64                                   # luz azul, igual que en Windows
crc = zlib.crc32(bytes([0xA2]) + bytes(out[:74])) & 0xffffffff
out[74:78] = crc.to_bytes(4, 'little')
with open(sys.argv[1], 'wb', buffering=0) as f: f.write(out)
print(f"Enviado a {sys.argv[1]}: byte1=0x{out[1]:02X} (pedido de reporte cada {sys.argv[2]} ms)")
EOF
}

aplicar() {
  # 1) Que el adaptador Bluetooth USB no entre en ahorro de energía (autosuspend).
  echo "options btusb enable_autosuspend=n" > "$MODPROBE"
  echo N > /sys/module/btusb/parameters/enable_autosuspend 2>/dev/null || true
  local usb vid pid
  usb=$(readlink -f "/sys/class/bluetooth/$HCI/device" 2>/dev/null)/..
  if [[ -f $usb/idVendor ]]; then
    vid=$(cat "$usb/idVendor"); pid=$(cat "$usb/idProduct")
    cat > "$UDEV" <<EOF
# Adaptador Bluetooth $vid:$pid ($HCI): siempre encendido, sin autosuspend
ACTION=="add|change", SUBSYSTEM=="usb", ATTR{idVendor}=="$vid", ATTR{idProduct}=="$pid", TEST=="power/control", ATTR{power/control}="on"
EOF
    udevadm control --reload
    echo on > "$usb/power/control"
    echo "Adaptador $HCI ($vid:$pid): autosuspend desactivado."
  else
    echo "Aviso: $HCI no es un adaptador USB; solo se desactivó el autosuspend de btusb."
  fi

  # 2) Quitar SNIFF/HOLD de la política del enlace (el modo sniff agrupa los paquetes y mete retraso).
  cat > "$SERVICE" <<EOF
[Unit]
Description=Bluetooth sin modo sniff (menos latencia en mandos)
After=bluetooth.service
Requires=bluetooth.service

[Service]
Type=oneshot
ExecStartPre=/bin/sleep 2
ExecStart=/usr/bin/hciconfig $HCI lp RSWITCH

[Install]
WantedBy=bluetooth.service
EOF
  systemctl daemon-reload
  systemctl enable --now bt-sin-sniff.service

  echo "Listo. Apaga y prende el mando (o: bluetoothctl disconnect <MAC>) para que el enlace nuevo use la política sin sniff."
  hciconfig -a "$HCI" | grep -i "link policy"
}

deshacer() {
  systemctl disable --now bt-sin-sniff.service 2>/dev/null || true
  rm -f "$SERVICE" "$MODPROBE" "$UDEV"
  systemctl daemon-reload; udevadm control --reload
  hciconfig "$HCI" lp RSWITCH,HOLD,SNIFF
  echo "Ajustes quitados (el autosuspend vuelve tras reiniciar)."
}

case "${1:-aplicar}" in
  aplicar) aplicar ;;
  deshacer) deshacer ;;
  medir) medir ;;
  medir-hci) medir_hci ;;
  qos) qos "${2:-2500}" ;;
  pollrate) pollrate "${2:-4}" ;;
  *) echo "Opciones: aplicar | deshacer | medir | medir-hci | qos [latencia_us] | pollrate [ms]"; exit 1 ;;
esac
