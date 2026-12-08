<#
  Ticket: Musa oppfører seg rart
  Planter feil: bytter om venstre og høyre museknapp.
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

Set-ItemProperty -Path 'HKCU:\Control Panel\Mouse' -Name SwapMouseButtons -Value '1'
Add-Type -Namespace Win32 -Name Mouse -MemberDefinition '[DllImport("user32.dll")] public static extern bool SwapMouseButton(bool swap);'
[Win32.Mouse]::SwapMouseButton($true) | Out-Null

Write-Host "Feilen er plantet. Lykke til med feilsøkingen!" -ForegroundColor Green
