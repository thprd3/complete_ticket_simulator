<#
  Ticket: Ukjent konto er aktiv
  Planter feil: aktiverer den innebygde gjestekontoen (Guest/Gjest).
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

# Gjestekontoen har alltid en SID som slutter på -501, uansett språk.
Get-LocalUser | Where-Object { $_.SID.Value -like '*-501' } | Enable-LocalUser

Write-Host "Feilen er plantet. Lykke til med feilsøkingen!" -ForegroundColor Green
