# Lee reportes HID crudos del mando (054C:09CC por Bluetooth) y los muestra en hex.
# Uso: leer-hid.ps1 [-Segundos 20] [-Feature05]
param([int]$Segundos = 20, [switch]$Feature05)
$ErrorActionPreference = "Stop"

Add-Type -TypeDefinition @'
using System;
using System.IO;
using System.Runtime.InteropServices;
using Microsoft.Win32.SafeHandles;
public static class Hid {
    [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)]
    public static extern SafeFileHandle CreateFile(string n, uint a, uint s, IntPtr sa, uint c, uint f, IntPtr t);
    [DllImport("hid.dll")] public static extern bool HidD_GetPreparsedData(SafeFileHandle h, out IntPtr p);
    [DllImport("hid.dll")] public static extern bool HidD_FreePreparsedData(IntPtr p);
    [DllImport("hid.dll")] public static extern int HidP_GetCaps(IntPtr p, byte[] caps);
    [DllImport("hid.dll", SetLastError=true)] public static extern bool HidD_GetFeature(SafeFileHandle h, byte[] b, int len);
    public static int[] Caps(SafeFileHandle h) {
        IntPtr p; HidD_GetPreparsedData(h, out p);
        byte[] c = new byte[64]; HidP_GetCaps(p, c); HidD_FreePreparsedData(p);
        // UsagePage, Usage, InputLen, OutputLen, FeatureLen
        return new int[] { BitConverter.ToUInt16(c,2), BitConverter.ToUInt16(c,0), BitConverter.ToUInt16(c,4), BitConverter.ToUInt16(c,6), BitConverter.ToUInt16(c,8) };
    }
}
'@

$dev = Get-PnpDevice -PresentOnly | Where-Object { $_.InstanceId -match '^HID\\\{00001124.*054C_PID&09CC' -and $_.Status -eq 'OK' } | Select-Object -First 1
if (-not $dev) { "NO_CONECTADO"; exit 1 }
$path = '\\?\' + ($dev.InstanceId -replace '\\', '#') + '#{4d1e55b2-f16f-11cf-88cb-001111000030}'
$h = [Hid]::CreateFile($path, [Convert]::ToUInt32("C0000000",16), 3, [IntPtr]::Zero, 3, 0, [IntPtr]::Zero)
if ($h.IsInvalid) { "No se pudo abrir: " + [Runtime.InteropServices.Marshal]::GetLastWin32Error(); exit 1 }
$c = [Hid]::Caps($h)
"Caps: UsagePage=0x{0:X} Usage=0x{1:X} InputLen={2} OutputLen={3} FeatureLen={4}" -f $c[0],$c[1],$c[2],$c[3],$c[4]

if ($Feature05) {
    $fb = New-Object byte[] ([Math]::Max($c[4], 41)); $fb[0] = 5
    "Feature 0x05: " + [Hid]::HidD_GetFeature($h, $fb, $fb.Length) + "  " + (($fb | % { $_.ToString('X2') }) -join ' ') + '  err=' + [Runtime.InteropServices.Marshal]::GetLastWin32Error()
}

$fs = New-Object IO.FileStream($h, [IO.FileAccess]::ReadWrite, $c[2], $false)
$buf = New-Object byte[] $c[2]
$fin = (Get-Date).AddSeconds($Segundos); $ultimo = ''; $n = 0
while ((Get-Date) -lt $fin) {
    $r = $fs.Read($buf, 0, $buf.Length); $n++
    $hex = ($buf[0..([Math]::Min($r,80)-1)] | % { $_.ToString('X2') }) -join ' '
    if ($hex -ne $ultimo) { "{0:HH:mm:ss.fff} [{1}] {2}" -f (Get-Date), $r, $hex; $ultimo = $hex }
}
"Reportes leidos: $n"
$fs.Close()
