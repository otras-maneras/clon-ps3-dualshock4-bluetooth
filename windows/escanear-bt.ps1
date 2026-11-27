# Busca dispositivos Bluetooth clasicos NO emparejados durante ~90 s y muestra los nuevos.
Add-Type -AssemblyName System.Runtime.WindowsRuntime
[Windows.Devices.Enumeration.DeviceInformation, Windows.Devices.Enumeration, ContentType = WindowsRuntime] | Out-Null
[Windows.Devices.Bluetooth.BluetoothDevice, Windows.Devices.Bluetooth, ContentType = WindowsRuntime] | Out-Null

$asTask = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
    $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and
    $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' } | Select-Object -First 1

function Await($op, [Type]$t) {
    $task = $asTask.MakeGenericMethod($t).Invoke($null, @($op))
    $task.Wait(-1) | Out-Null
    $task.Result
}

$sel = [Windows.Devices.Bluetooth.BluetoothDevice]::GetDeviceSelectorFromPairingState($false)
$vistos = @{}
$fin = (Get-Date).AddSeconds(90)
"Escaneando 90 s..."
while ((Get-Date) -lt $fin) {
    $res = Await ([Windows.Devices.Enumeration.DeviceInformation]::FindAllAsync($sel)) ([Windows.Devices.Enumeration.DeviceInformationCollection])
    foreach ($d in $res) {
        if (-not $vistos.ContainsKey($d.Id)) {
            $vistos[$d.Id] = 1
            "{0}  NUEVO: '{1}'  {2}" -f (Get-Date -Format HH:mm:ss), $d.Name, $d.Id
        }
    }
}
"Fin. Total dispositivos no emparejados vistos: $($vistos.Count)"
