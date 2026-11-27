# Envia un reporte de salida 0x11 (luz/vibracion) como DS4Windows y analiza como responde el mando.
# -Flags 0x07 = normal DS4Windows ; 0x03 = modo "Copycat"
param([int]$Flags = 0x07, [int]$Largo = 334, [int]$Segundos = 3)
$ErrorActionPreference = "Stop"
. "$PSScriptRoot\hid-comun.ps1"

$h = Abrir-Mando
$fb = New-Object byte[] 64; $fb[0] = 5; [void][Hid]::HidD_GetFeature($h, $fb, 64)
$fs = New-Object IO.FileStream($h, [IO.FileAccess]::ReadWrite, 547, $false)

$out = New-Object byte[] $Largo
$out[0] = 0x11; $out[1] = 0xC0 -bor 4; $out[3] = $Flags; $out[4] = 0x04
$out[8] = 0; $out[9] = 0; $out[10] = 64   # luz azul
$crc = Crc32 ([byte[]](@(0xA2) + $out[0..73]))
[BitConverter]::GetBytes([uint32]$crc).CopyTo($out, 74)

$w = New-Object byte[] 547; $out.CopyTo($w, 0)
try { $fs.Write($w, 0, 547); $fs.Flush(); "Escritura OK ($Largo bytes, flags=0x{0:X2})" -f $Flags } catch { "Escritura FALLO: $($_.Exception.InnerException.Message)" }

$buf = New-Object byte[] 547; $stats = @{}; $orden = New-Object Collections.Generic.List[string]; $ej = @{}
$fin = (Get-Date).AddSeconds($Segundos)
try {
    while ((Get-Date) -lt $fin) {
        $r = $fs.Read($buf, 0, 547)
        if ($buf[0] -eq 0x11) { $ok = ([BitConverter]::ToUInt32($buf, 74) -eq (Crc32 ([byte[]](@(0xA1) + $buf[0..73])))); $k = "11 crc=" + $(if ($ok) {'OK'} else {'MAL'}) } else { $k = '{0:X2}' -f $buf[0] }
        $stats[$k]++; if ($orden.Count -lt 40) { $orden.Add($k) }
        if (-not $ej.ContainsKey($k)) { $ej[$k] = ($buf[0..79] | % { $_.ToString('X2') }) -join ' ' }
    }
} catch { "Lectura FALLO: $($_.Exception.InnerException.Message)" }
$fs.Close()
"Primeros: " + ($orden -join ', ')
$stats.GetEnumerator() | % { "{0,-12} {1,6}   ej: {2}" -f $_.Key, $_.Value, $ej[$_.Key] }
