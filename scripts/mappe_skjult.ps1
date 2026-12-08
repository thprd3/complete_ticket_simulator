<#
  Ticket: Prosjektmappen er forsvunnet
  Planter feil: oppretter Dokumenter\Prosjekt og setter den som skjult.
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

$docs = [Environment]::GetFolderPath('MyDocuments')
$folder = Join-Path $docs 'Prosjekt'
New-Item -ItemType Directory -Path $folder -Force | Out-Null
Set-Content -Path "$folder\Plan.txt" -Value 'Prosjektplan, versjon 3.' -Encoding UTF8
$item = Get-Item $folder
$item.Attributes = $item.Attributes -bor [IO.FileAttributes]::Hidden
# Sørg for at skjulte filer ikke vises
Set-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' `
    -Name Hidden -Value 2 -Type DWord

Write-Host "Feilen er plantet. Lykke til med feilsøkingen!" -ForegroundColor Green
