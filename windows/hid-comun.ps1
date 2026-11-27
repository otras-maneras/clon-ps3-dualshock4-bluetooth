# Funciones compartidas para leer el mando por HID.
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using Microsoft.Win32.SafeHandles;
public static class Hid {
    [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)]
    public static extern SafeFileHandle CreateFile(string n, uint a, uint s, IntPtr sa, uint c, uint f, IntPtr t);
    [DllImport("hid.dll", SetLastError=true)] public static extern bool HidD_GetFeature(SafeFileHandle h, byte[] b, int len);
    [DllImport("hid.dll", SetLastError=true)] public static extern bool HidD_SetOutputReport(SafeFileHandle h, byte[] b, int len);
    [DllImport("hid.dll")] public static extern bool HidD_FlushQueue(SafeFileHandle h);
    static uint[] T;
    public static uint Crc32(byte[] d) {
        if (T == null) { T = new uint[256]; for (uint i = 0; i < 256; i++) { uint c = i; for (int k = 0; k < 8; k++) c = (c & 1) != 0 ? (c >> 1) ^ 0xEDB88320 : c >> 1; T[i] = c; } }
        uint r = 0xFFFFFFFF; foreach (byte b in d) r = T[(r ^ b) & 0xFF] ^ (r >> 8); return ~r;
    }
}
'@ -ErrorAction SilentlyContinue

function Crc32([byte[]]$d) { [Hid]::Crc32($d) }

function Abrir-Mando {
    $dev = Get-PnpDevice -PresentOnly | Where-Object { $_.InstanceId -match '^HID\\\{00001124.*054C_PID&09CC' -and $_.Status -eq 'OK' } | Select-Object -First 1
    if (-not $dev) { throw "NO_CONECTADO" }
    $path = '\\?\' + ($dev.InstanceId -replace '\\', '#') + '#{4d1e55b2-f16f-11cf-88cb-001111000030}'
    $h = [Hid]::CreateFile($path, [Convert]::ToUInt32("C0000000", 16), 3, [IntPtr]::Zero, 3, 0, [IntPtr]::Zero)
    if ($h.IsInvalid) { throw ("No se pudo abrir: " + [Runtime.InteropServices.Marshal]::GetLastWin32Error()) }
    $h
}
