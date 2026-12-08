<#
  Ticket: Kari får ikke installere programmer
  Planter feil: oppretter brukeren kari som vanlig bruker (ikke administrator).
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
if (-not (Get-LocalUser -Name 'kari' -ErrorAction SilentlyContinue)) {
    New-LocalUser -Name 'kari' -FullName 'Kari Nordmann' -Password $password | Out-Null
}
Get-LocalGroup -SID 'S-1-5-32-545' | Add-LocalGroupMember -Member 'kari' -ErrorAction SilentlyContinue
Get-LocalGroup -SID 'S-1-5-32-544' | Remove-LocalGroupMember -Member 'kari' -ErrorAction SilentlyContinue

Write-Host "Feilen er plantet. Lykke til med feilsøkingen!" -ForegroundColor Green
