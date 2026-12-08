<#
  Ticket: Disken er nesten full
  Planter feil: lager en stor fil (opptil 8 GB, maks 60 % av ledig plass) i C:\ProgramData.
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

$free = (Get-PSDrive C).Free
$size = [long][Math]::Min(8GB, [Math]::Floor($free * 0.6))
$folder = 'C:\ProgramData\UpdateCache'
New-Item -ItemType Directory -Path $folder -Force | Out-Null
fsutil file createnew "$folder\cache_0001.bin" $size | Out-Null

Write-Host "Feilen er plantet. Lykke til med feilsøkingen!" -ForegroundColor Green
