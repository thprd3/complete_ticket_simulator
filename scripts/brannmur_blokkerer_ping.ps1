<#
  Ticket: PC-en svarer ikke på ping
  Planter feil: åpner for ping, og legger så inn en blokkeringsregel med et uskyldig navn.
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

# Den innebygde regelen for ping heter det samme på alle språk.
Enable-NetFirewallRule -Name 'FPS-ICMP4-ERQ-In' -ErrorAction SilentlyContinue
New-NetFirewallRule -DisplayName 'Core Networking - Diagnostics' -Direction Inbound `
    -Protocol ICMPv4 -IcmpType 8 -Action Block | Out-Null

Write-Host "Feilen er plantet. Lykke til med feilsøkingen!" -ForegroundColor Green
