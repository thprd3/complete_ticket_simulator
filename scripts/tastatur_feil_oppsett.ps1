<#
  Ticket: Tastaturet skriver feil tegn
  Planter feil: bytter tastaturoppsettet til amerikansk (US) for brukerens språk.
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

$list = Get-WinUserLanguageList
$lcid = '{0:x4}' -f ([Globalization.CultureInfo]::new($list[0].LanguageTag).LCID)
$list[0].InputMethodTips.Clear()
$list[0].InputMethodTips.Add("$($lcid):00000409")   # 00000409 = US-tastatur
Set-WinUserLanguageList -LanguageList $list -Force

Write-Host "Feilen er plantet. Lykke til med feilsøkingen!" -ForegroundColor Green
