<#
  Ticket: Får ikke lagret budsjettet
  Planter feil: oppretter en fil og setter den som skrivebeskyttet (read-only).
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

New-Item -ItemType Directory -Path 'C:\Data' -Force | Out-Null
Set-Content -Path 'C:\Data\Budsjett 2026.txt' -Value "Budsjett 2026`r`nInntekter: 100 000`r`nUtgifter: 80 000" -Encoding UTF8
Set-Content -Path 'C:\Data\Notater.txt' -Value 'Diverse notater.' -Encoding UTF8
Set-ItemProperty -Path 'C:\Data\Budsjett 2026.txt' -Name IsReadOnly -Value $true

Write-Host "Feilen er plantet. Lykke til med feilsøkingen!" -ForegroundColor Green
