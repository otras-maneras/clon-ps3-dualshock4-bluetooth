# Pide la calibracion (0x05) y clasifica cada reporte recibido: tipo, largo y si el CRC-32 es valido.
param([int]$Segundos = 5, [switch]$SinFeature)
$ErrorActionPreference = "Stop"
. "$PSScriptRoot\hid-comun.ps1"

$h = Abrir-Mando
if (-not $SinFeature) { $fb = New-Object byte[] 64; $fb[0] = 5; [void][Hid]::HidD_GetFeature($h, $fb, 64) }
$fs = New-Object IO.FileStream($h, [IO.FileAccess]::ReadWrite, 547, $false)
$buf = New-Object byte[] 547
$stats = @{}; $ejemplos = @{}; $orden = New-Object Collections.Generic.List[string]
$fin = (Get-Date).AddSeconds($Segundos)
while ((Get-Date) -lt $fin) {
    $r = $fs.Read($buf, 0, 547)
    $tipo = '{0:X2}' -f $buf[0]
    if ($buf[0] -eq 0x11) {
        $recv = [BitConverter]::ToUInt32($buf, 74)
        $ok = ($recv -eq (Crc32 ([byte[]](@(0xA1) + $buf[0..73]))))
        $clave = "11 crc=" + $(if ($ok) { 'OK' } else { 'MAL' })
    } else { $clave = "$tipo" }
    $stats[$clave]++
    if ($orden.Count -lt 60) { $orden.Add($clave) }
    if (-not $ejemplos.ContainsKey($clave)) { $ejemplos[$clave] = ($buf[0..79] | % { $_.ToString('X2') }) -join ' ' }
}
$fs.Close()
"Primeros reportes: " + ($orden -join ', ')
$stats.GetEnumerator() | % { "{0,-12} {1,6}   ej: {2}" -f $_.Key, $_.Value, $ejemplos[$_.Key] }
