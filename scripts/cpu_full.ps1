<#
  Ticket: PC-en er plutselig veldig treg
  Planter feil: starter skjulte PowerShell-prosesser som bruker all CPU (lav prioritet).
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

$code = 'while ($true) { $x = 1 + 1 }'
1..[Environment]::ProcessorCount | ForEach-Object {
    $p = Start-Process powershell.exe -ArgumentList '-NoProfile', '-Command', $code `
        -WindowStyle Hidden -PassThru
    $p.PriorityClass = 'BelowNormal'   # så PC-en fortsatt er til å bruke
}

Write-Host "Feilen er plantet. Lykke til med feilsøkingen!" -ForegroundColor Green
