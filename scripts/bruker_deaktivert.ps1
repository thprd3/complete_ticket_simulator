<#
  Ticket: Ola kommer ikke inn
  Planter feil: oppretter brukeren ola og deaktiverer kontoen.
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

$password = ConvertTo-SecureString ('Aa1!' + [guid]::NewGuid().ToString('N')) -AsPlainText -Force
if (-not (Get-LocalUser -Name 'ola' -ErrorAction SilentlyContinue)) {
    New-LocalUser -Name 'ola' -FullName 'Ola Nordmann' -Password $password | Out-Null
    Get-LocalGroup -SID 'S-1-5-32-545' | Add-LocalGroupMember -Member 'ola'
}
Disable-LocalUser -Name 'ola'

Write-Host "Feilen er plantet. Lykke til med feilsøkingen!" -ForegroundColor Green
