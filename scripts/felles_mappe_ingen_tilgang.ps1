<#
  Ticket: Får ikke åpnet felles mappe
  Planter feil: oppretter C:\Felles og legger inn en "Nekt"-regel (deny) for gruppen Users.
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

$path = 'C:\Felles'
New-Item -ItemType Directory -Path $path -Force | Out-Null
Set-Content -Path "$path\Les meg.txt" -Value 'Felles dokumenter for avdelingen.' -Encoding UTF8

# Nekt gruppen Users lesetilgang. SID-en S-1-5-32-545 er "Users"/"Brukere"
# på alle språkversjoner av Windows.
icacls $path /deny '*S-1-5-32-545:(OI)(CI)(RX)' | Out-Null

Write-Host "Feilen er plantet. Lykke til med feilsøkingen!" -ForegroundColor Green
