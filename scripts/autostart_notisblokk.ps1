<#
  Ticket: Merkelig vindu ved innlogging
  Planter feil: legger Notisblokk med en melding i autostart for brukeren (Run-nøkkelen).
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

$file = "$env:PUBLIC\Documents\VIKTIG.txt"
Set-Content -Path $file -Value 'Hei! Denne meldingen kommer hver gang du logger inn :)' -Encoding UTF8
Set-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' `
    -Name 'UpdateHelper' -Value "notepad.exe `"$file`""
Start-Process notepad.exe -ArgumentList "`"$file`""

Write-Host "Feilen er plantet. Lykke til med feilsøkingen!" -ForegroundColor Green
