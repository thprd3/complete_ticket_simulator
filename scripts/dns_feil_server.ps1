<#
  Ticket: Nettsider laster ikke, men ping til IP fungerer
  Planter feil: setter DNS-serveren på aktivt nettverkskort til en adresse som ikke svarer.
  Kjøres som administrator på elevens VM.
#>

# --- Sikkerhetssjekk: kjør bare på virtuelle maskiner ---------------------
$cs = Get-CimInstance Win32_ComputerSystem
if ("$($cs.Manufacturer) $($cs.Model)" -notmatch 'Virtual|VMware|QEMU|KVM|Xen|Hyper-V') {
    Write-Host "Dette scriptet skal bare kjøres på en virtuell maskin. Avbryter." -ForegroundColor Red
    exit 1
}
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
        ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "Start PowerShell som administrator og prøv igjen." -ForegroundColor Red
    exit 1
}
# --------------------------------------------------------------------------

$adapter = Get-NetAdapter | Where-Object Status -eq 'Up' | Select-Object -First 1
Set-DnsClientServerAddress -InterfaceIndex $adapter.ifIndex -ServerAddresses '10.255.255.1'
Clear-DnsClientCache

Write-Host "Feilen er plantet. Lykke til med feilsøkingen!" -ForegroundColor Green
