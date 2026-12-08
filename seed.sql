-- Eksempeldata. Kjøres med:  flask --app app init-db --seed
--
-- Tickets kobles til tema via navnet, så rekkefølgen og id-ene
-- ikke spiller noen rolle. Scriptene ligger i scripts-mappen.

INSERT IGNORE INTO topics (name) VALUES
    ('Nettverk'),
    ('Brukere og rettigheter'),
    ('Tjenester og prosesser'),
    ('Windows-innstillinger'),
    ('Lagring og filer'),
    ('Sikkerhet');

-- Nettverk --------------------------------------------------------------

INSERT INTO tickets (topic_id, title, description, difficulty, script_name, solution)
SELECT id, 'Ingen nettilgang',
    'En bruker melder at PC-en ikke kommer på nett. Andre maskiner på samme nettverk fungerer fint. Finn ut hva som er galt og rett feilen.',
    1, 'nett_adapter_deaktivert.ps1',
    'Feil: Nettverkskortet er deaktivert.

Slik finner du feilen:
- Nettverkstilkoblinger (Win+R → ncpa.cpl) viser kortet som «Deaktivert».
- ipconfig viser ikke kortet i det hele tatt.
- PowerShell: Get-NetAdapter viser Status = Disabled.

Løsning: Høyreklikk kortet → Aktiver.
PowerShell: Enable-NetAdapter -Name "Ethernet"

Kontroll: ping 8.8.8.8 og åpne en nettside.'
FROM topics WHERE name = 'Nettverk';

INSERT INTO tickets (topic_id, title, description, difficulty, script_name, solution)
SELECT id, 'Nettsider laster ikke, men ping til IP fungerer',
    'Brukeren kan pinge 8.8.8.8, men ingen nettsider åpnes i nettleseren. Finn årsaken og rett feilen.',
    2, 'dns_feil_server.ps1',
    'Feil: DNS-serveren er satt manuelt til 10.255.255.1, som ikke svarer.

Slik finner du feilen:
- ping 8.8.8.8 virker, men ping www.vg.no gir «fant ikke verten».
- nslookup www.vg.no får tidsavbrudd mot 10.255.255.1.
- ipconfig /all viser DNS-server 10.255.255.1.

Løsning: Nettverkskortets egenskaper → IPv4 → «Hent DNS-serveradresse automatisk».
PowerShell: Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ResetServerAddresses

Kontroll: nslookup www.vg.no og åpne en nettside.
Læringspoeng: Forskjellen på IP-tilkobling og navneoppslag.'
FROM topics WHERE name = 'Nettverk';

-- Brukere og rettigheter ------------------------------------------------

INSERT INTO tickets (topic_id, title, description, difficulty, script_name, solution)
SELECT id, 'Får ikke åpnet felles mappe',
    'En bruker får "Ingen tilgang" når hun prøver å åpne mappen C:\\Felles. Det fungerte i går.',
    2, 'felles_mappe_ingen_tilgang.ps1',
    'Feil: C:\\Felles har en «Nekt»-regel (Les og kjør) for gruppen Brukere.

Slik finner du feilen:
- Mappens Egenskaper → Sikkerhet → Avansert viser en oppføring med Type = Nekt.
- icacls C:\\Felles viser (DENY) for BUILTIN\\Brukere / Users.

Løsning: Fjern Nekt-oppføringen i Avansert-vinduet.
Kommandolinje: icacls C:\\Felles /remove:d *S-1-5-32-545

Kontroll: Åpne mappen og filen «Les meg.txt».
Læringspoeng: Nekt overstyrer alltid Tillat.'
FROM topics WHERE name = 'Brukere og rettigheter';

-- Tjenester og prosesser ------------------------------------------------

INSERT INTO tickets (topic_id, title, description, difficulty, script_name, solution)
SELECT id, 'Utskrift henger',
    'Ingenting skjer når brukerne skriver ut. Utskriftskøen ser ut til å ha stoppet helt.',
    1, 'utskrift_spooler_deaktivert.ps1',
    'Feil: Tjenesten Print Spooler (Utskriftskø) er stoppet og satt til Deaktivert.

Slik finner du feilen:
- services.msc → Print Spooler har status Stoppet og oppstartstype Deaktivert.
- PowerShell: Get-Service Spooler

Løsning: Sett oppstartstype til Automatisk og start tjenesten.
PowerShell: Set-Service Spooler -StartupType Automatic; Start-Service Spooler

Kontroll: Skriv ut en testside til «Microsoft Print to PDF».
Læringspoeng: Å bare starte tjenesten holder ikke – den er borte igjen etter omstart.'
FROM topics WHERE name = 'Tjenester og prosesser';

-- Nettverk --------------------------------------------------------------

INSERT INTO tickets (topic_id, title, description, difficulty, script_name, solution)
SELECT id, 'VG åpner seg ikke',
    'Brukeren får ikke opp www.vg.no i nettleseren. Alle andre nettsider fungerer helt fint, og kollegaene kommer inn på VG uten problemer.',
    1, 'hosts_blokkerer_vg.ps1',
    'Feil: hosts-filen peker vg.no og www.vg.no til 127.0.0.1.

Slik finner du feilen:
- ping www.vg.no svarer fra 127.0.0.1.
- nslookup www.vg.no gir riktig adresse, fordi nslookup spør DNS-serveren direkte og hopper over hosts-filen.
- Åpne C:\\Windows\\System32\\drivers\\etc\\hosts og se linjene nederst.

Løsning: Åpne hosts i Notisblokk startet som administrator, slett de to linjene og lagre. Kjør ipconfig /flushdns.

Kontroll: Åpne www.vg.no.
Læringspoeng: Rekkefølgen i navneoppslag (hosts-filen før DNS), og hvorfor ping og nslookup kan gi forskjellig svar.'
FROM topics WHERE name = 'Nettverk';

INSERT INTO tickets (topic_id, title, description, difficulty, script_name, solution)
SELECT id, 'Nettleseren finner ingen nettsider',
    'Ingen nettsider åpnes i nettleseren, men ping til 8.8.8.8 og til www.google.no fungerer fint fra kommandolinjen.',
    1, 'proxy_feil.ps1',
    'Feil: Det er slått på en proxy-server (10.255.255.2:8080) som ikke finnes.

Slik finner du feilen:
- ping og nslookup virker, fordi de ikke bruker proxy. Bare nettleseren feiler.
- Nettleseren sier gjerne at proxy-serveren ikke svarer.
- Innstillinger → Nettverk og Internett → Proxy → «Bruk en proxy-server» er på.

Løsning: Slå av «Bruk en proxy-server».

Kontroll: Åpne en nettside.
Læringspoeng: Hvilke programmer bruker proxy, og hvilke gjør det ikke.'
FROM topics WHERE name = 'Nettverk';

INSERT INTO tickets (topic_id, title, description, difficulty, script_name, solution)
SELECT id, 'Ikke nett etter at noen "fikset" PC-en',
    'En kollega prøvde å hjelpe brukeren med nettverksinnstillingene i går. Nå kommer ikke PC-en på nett i det hele tatt. Andre PC-er på samme nettverk fungerer.',
    1, 'statisk_ip_feil.ps1',
    'Feil: Kortet har statisk IP 192.168.250.77/24 uten standard gateway og DNS.

Slik finner du feilen:
- ipconfig viser 192.168.250.77 og ingen standard gateway.
- ipconfig /all viser «DHCP aktivert: Nei».
- Adressen passer ikke med de andre maskinene i nettet.

Løsning: Nettverkskortets egenskaper → IPv4 → «Hent IP-adresse automatisk» og «Hent DNS-serveradresse automatisk».
PowerShell:
  Set-NetIPInterface -InterfaceAlias "Ethernet" -Dhcp Enabled
  Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ResetServerAddresses
  ipconfig /renew
Henger den gamle adressen igjen: Remove-NetIPAddress -IPAddress 192.168.250.77

Kontroll: ipconfig viser adresse og gateway fra DHCP, og ping 8.8.8.8 virker.'
FROM topics WHERE name = 'Nettverk';

INSERT INTO tickets (topic_id, title, description, difficulty, script_name, solution)
SELECT id, 'PC-en svarer ikke på ping',
    'Driftsavdelingen har åpnet for ping i brannmuren på alle PC-er, men akkurat denne PC-en svarer fortsatt ikke når de pinger den fra en annen maskin.',
    2, 'brannmur_blokkerer_ping.ps1',
    'Feil: En innkommende brannmurregel blokkerer ping (ICMPv4 Echo Request). Den har det tilforlatelige navnet «Core Networking - Diagnostics». Den vanlige Tillat-regelen for ping er på, men Blokker vinner.

Slik finner du feilen:
- Ping fra en annen maskin får tidsavbrudd.
- wf.msc → Innkommende regler → sorter på Handling og se etter regler med Blokker.
- PowerShell: Get-NetFirewallRule -Direction Inbound -Action Block | Select DisplayName, Enabled

Løsning: Slett eller deaktiver blokkeringsregelen.
PowerShell: Remove-NetFirewallRule -DisplayName "Core Networking - Diagnostics"

Kontroll: Ping maskinen fra en annen maskin.
Læringspoeng: Blokker overstyrer Tillat, og navnet på en regel kan villede – sjekk hva regelen faktisk gjør.'
FROM topics WHERE name = 'Nettverk';

-- Brukere og rettigheter ------------------------------------------------

INSERT INTO tickets (topic_id, title, description, difficulty, script_name, solution)
SELECT id, 'Ola kommer ikke inn',
    'Ola får beskjed om at kontoen hans er deaktivert når han prøver å logge inn på PC-en. Han har også glemt passordet sitt. Sørg for at han kan logge inn igjen.',
    1, 'bruker_deaktivert.ps1',
    'Feil: Den lokale kontoen ola er deaktivert, og passordet er ukjent.

Slik finner du feilen:
- lusrmgr.msc → Brukere: ola har pil ned på ikonet.
- net user ola viser «Konto aktiv: Nei».
- PowerShell: Get-LocalUser ola

Løsning:
1. lusrmgr.msc → ola → Egenskaper → fjern haken for «Kontoen er deaktivert».
2. Høyreklikk ola → Angi passord.
3. Gjerne: huk av «Brukeren må endre passord ved neste pålogging».
PowerShell: Enable-LocalUser ola; Set-LocalUser ola -Password (Read-Host -AsSecureString)

Kontroll: Logg inn som ola.
Læringspoeng: God praksis ved tilbakestilling av passord.'
FROM topics WHERE name = 'Brukere og rettigheter';

INSERT INTO tickets (topic_id, title, description, difficulty, script_name, solution)
SELECT id, 'Kari får ikke installere programmer',
    'Kari er ny IT-ansvarlig og skal være lokal administrator på denne PC-en. Når hun prøver å installere et program, blir hun likevel spurt om brukernavn og passord til en administrator.',
    1, 'bruker_ikke_admin.ps1',
    'Feil: Kari er bare medlem av gruppen Brukere, ikke Administratorer.

Slik finner du feilen:
- net user kari viser lokale gruppemedlemskap.
- lusrmgr.msc → Grupper → Administratorer viser at kari ikke er med.

Løsning: Legg kari til i gruppen Administratorer.
PowerShell: Add-LocalGroupMember -Group "Administratorer" -Member kari  (på engelsk Windows: "Administrators")
Kari må logge ut og inn igjen før endringen virker.

Kontroll: net user kari.
Læringspoeng: Prinsippet om minste privilegium. Når bør en bruker være administrator?'
FROM topics WHERE name = 'Brukere og rettigheter';

INSERT INTO tickets (topic_id, title, description, difficulty, script_name, solution)
SELECT id, 'Får ikke lagret budsjettet',
    'Brukeren får ikke lagret endringer i filen C:\\Data\\Budsjett 2026.txt. Notisblokk vil bare lagre som en ny fil. Andre filer i samme mappe går fint å endre.',
    1, 'fil_skrivebeskyttet.ps1',
    'Feil: Filen «Budsjett 2026.txt» har attributtet Skrivebeskyttet.

Slik finner du feilen:
- Filens Egenskaper → Generelt → «Skrivebeskyttet» er huket av.
- attrib "C:\\Data\\Budsjett 2026.txt" viser R.
- Sikkerhet-fanen ser normal ut – det er ikke NTFS-rettighetene som er problemet.

Løsning: Fjern haken for Skrivebeskyttet.
Kommandolinje: attrib -r "C:\\Data\\Budsjett 2026.txt"

Kontroll: Endre og lagre filen i Notisblokk.
Læringspoeng: Forskjellen på filattributter og NTFS-rettigheter.'
FROM topics WHERE name = 'Brukere og rettigheter';

-- Tjenester og prosesser ------------------------------------------------

INSERT INTO tickets (topic_id, title, description, difficulty, script_name, solution)
SELECT id, 'Ingen lyd',
    'Det kommer ingen lyd fra PC-en, og lydikonet nede i hjørnet har et rødt kryss. Brukeren har ikke endret noe selv.',
    1, 'lyd_tjeneste_stoppet.ps1',
    'Feil: Tjenesten Windows Audio (Audiosrv) er stoppet og satt til Deaktivert.

Slik finner du feilen:
- services.msc → Windows Audio har status Stoppet og oppstartstype Deaktivert.
- PowerShell: Get-Service Audiosrv
- Feilsøkeren for lyd foreslår ofte å starte tjenesten.

Løsning: Sett oppstartstype til Automatisk og start tjenesten.
PowerShell: Set-Service Audiosrv -StartupType Automatic; Start-Service Audiosrv

Kontroll: Lydikonet har ikke lenger rødt kryss.
Merk: Har VM-en ingen lydenhet, kan det se rart ut også etter at feilen er rettet. Se da på tjenesten.'
FROM topics WHERE name = 'Tjenester og prosesser';

INSERT INTO tickets (topic_id, title, description, difficulty, script_name, solution)
SELECT id, 'PC-en er plutselig veldig treg',
    'PC-en har blitt veldig treg, og viften går for fullt selv om brukeren bare har nettleseren åpen.',
    1, 'cpu_full.ps1',
    'Feil: Skjulte PowerShell-prosesser, én per prosessorkjerne, kjører en evig løkke og bruker all CPU.

Slik finner du feilen:
- Oppgavebehandling → Prosesser/Detaljer, sortert etter CPU.
- Vis kolonnen «Kommandolinje» i Detaljer, eller bruk PowerShell:
  Get-CimInstance Win32_Process -Filter "Name=''powershell.exe''" | Select ProcessId, CommandLine

Løsning: Avslutt prosessene med while-løkken. Pass på at du ikke avslutter ditt eget PowerShell-vindu.
PowerShell: Stop-Process -Id <id>

Kontroll: CPU-bruken går ned.
Merk: En omstart fjerner også feilen. Be eleven forklare hvilken prosess det var og hvordan den ble funnet.'
FROM topics WHERE name = 'Tjenester og prosesser';

INSERT INTO tickets (topic_id, title, description, difficulty, script_name, solution)
SELECT id, 'Merkelig vindu ved innlogging',
    'Hver gang brukeren logger inn, åpner det seg et Notisblokk-vindu med en rar melding. Brukeren lukker det, men det kommer tilbake neste gang. Få det til å slutte.',
    1, 'autostart_notisblokk.ps1',
    'Feil: Verdien «UpdateHelper» i HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Run starter Notisblokk med filen C:\\Users\\Public\\Documents\\VIKTIG.txt ved hver innlogging.

Slik finner du feilen:
- Oppgavebehandling → Oppstartsapper viser «Notisblokk» / UpdateHelper.
- Innstillinger → Apper → Oppstart.
- regedit på stien over, eller Sysinternals Autoruns.

Løsning: Deaktiver oppføringen i Oppgavebehandling, eller slett verdien:
Remove-ItemProperty "HKCU:\\Software\\Microsoft\\Windows\\CurrentVersion\\Run" -Name UpdateHelper
Slett gjerne også VIKTIG.txt.

Kontroll: Logg ut og inn igjen.
Læringspoeng: Hvor programmer kan starte automatisk fra. Navnet «UpdateHelper» er laget for å se uskyldig ut.'
FROM topics WHERE name = 'Tjenester og prosesser';

-- Windows-innstillinger -------------------------------------------------

INSERT INTO tickets (topic_id, title, description, difficulty, script_name, solution)
SELECT id, 'Klokka viser feil tid',
    'Klokka på PC-en er flere timer feil. Brukeren har prøvd å synkronisere tiden, men den er fortsatt feil.',
    1, 'feil_tidssone.ps1',
    'Feil: Tidssonen er satt til Tokyo (UTC+9).

Slik finner du feilen:
- Innstillinger → Tid og språk → Dato og klokkeslett → Tidssone.
- PowerShell: Get-TimeZone

Løsning: Velg (UTC+01:00) Amsterdam, Berlin, Bern, Roma, Stockholm, Wien, eller slå på automatisk tidssone.
PowerShell: Set-TimeZone -Id "W. Europe Standard Time"

Kontroll: Klokka viser riktig tid.
Læringspoeng: Synkronisering hjelper ikke, for selve tiden (UTC) er riktig – det er bare tidssonen som er feil.'
FROM topics WHERE name = 'Windows-innstillinger';

INSERT INTO tickets (topic_id, title, description, difficulty, script_name, solution)
SELECT id, 'Musa oppfører seg rart',
    'Når brukeren venstreklikker, kommer det opp en meny. Vanlige klikk må gjøres med høyre knapp. Musa er ny og fungerer fint på andre PC-er.',
    1, 'mus_byttet_knapper.ps1',
    'Feil: Primær og sekundær museknapp er byttet om.

Slik finner du feilen:
- Innstillinger → Bluetooth og enheter → Mus → «Primær museknapp» står på Høyre.
- Kontrollpanel → Mus → «Bytt om primær- og sekundærknapp» er huket av.

Løsning: Sett primær museknapp til Venstre. Til da må eleven klikke med høyre knapp.

Kontroll: Venstreklikk velger og åpner som normalt.'
FROM topics WHERE name = 'Windows-innstillinger';

INSERT INTO tickets (topic_id, title, description, difficulty, script_name, solution)
SELECT id, 'Tastaturet skriver feil tegn',
    'Brukeren finner ikke Æ, Ø og Å på tastaturet lenger, og flere andre taster gir feil tegn. Tastaturet er det samme som før.',
    1, 'tastatur_feil_oppsett.ps1',
    'Feil: Tastaturoppsettet er byttet til amerikansk (US) for brukerens språk.

Slik finner du feilen:
- Språkindikatoren nede til høyre viser et annet tastatur (f.eks. «NOR US»).
- Innstillinger → Tid og språk → Språk og område → språket → Språkalternativer → Tastaturer viser bare «USA».

Løsning: Legg til «Norsk» under Tastaturer, og fjern «USA».
PowerShell:
  $l = Get-WinUserLanguageList
  $l[0].InputMethodTips.Clear()
  $l[0].InputMethodTips.Add(''0414:00000414'')
  Set-WinUserLanguageList $l -Force

Kontroll: Æ, Ø og Å kommer på riktige taster.
Tips: Win+Mellomrom bytter mellom tastaturoppsett.'
FROM topics WHERE name = 'Windows-innstillinger';

INSERT INTO tickets (topic_id, title, description, difficulty, script_name, solution)
SELECT id, 'Ikonene på skrivebordet er borte',
    'Alle ikonene på skrivebordet har forsvunnet. Filene ser ut til å ligge der fortsatt hvis brukeren åpner Skrivebord-mappen i Filutforsker.',
    1, 'skrivebord_ikoner_skjult.ps1',
    'Feil: Visning av skrivebordsikoner er slått av.

Slik finner du feilen:
- Filene ligger fortsatt i Skrivebord-mappen i Filutforsker.
- Høyreklikk skrivebordet → Vis → «Vis skrivebordsikoner» er ikke huket av.

Løsning: Høyreklikk skrivebordet → Vis → Vis skrivebordsikoner.

Kontroll: Ikonene er tilbake.'
FROM topics WHERE name = 'Windows-innstillinger';

-- Lagring og filer ------------------------------------------------------

INSERT INTO tickets (topic_id, title, description, difficulty, script_name, solution)
SELECT id, 'Prosjektmappen er forsvunnet',
    'Brukeren finner ikke lenger mappen Prosjekt i Dokumenter. Hun er helt sikker på at hun ikke har slettet den, og den ligger ikke i papirkurven.',
    1, 'mappe_skjult.ps1',
    'Feil: Mappen Dokumenter\\Prosjekt har attributtet Skjult, og skjulte elementer vises ikke.

Slik finner du feilen:
- Filutforsker → Vis → Vis → «Skjulte elementer» viser mappen i blek farge.
- dir /a eller Get-ChildItem -Force i Dokumenter.

Løsning: Fjern attributtet Skjult i mappens Egenskaper (ikke bare slå på visning av skjulte elementer).
Kommandolinje: attrib -h "%USERPROFILE%\\Documents\\Prosjekt"

Kontroll: Mappen vises med visning av skjulte elementer slått av.
Merk: Hvis Dokumenter er flyttet til OneDrive, ligger mappen der.'
FROM topics WHERE name = 'Lagring og filer';

INSERT INTO tickets (topic_id, title, description, difficulty, script_name, solution)
SELECT id, 'Disken er nesten full',
    'Brukeren får beskjed om at det er lite ledig plass på C:. Hun har ikke lagret noe stort selv. Finn ut hva som tar plass, og rydd opp.',
    1, 'disk_stor_fil.ps1',
    'Feil: En stor fil (opptil 8 GB) ligger i C:\\ProgramData\\UpdateCache\\cache_0001.bin.

Slik finner du feilen:
- Innstillinger → System → Lagring viser hvor plassen brukes.
- ProgramData er skjult, så skjulte elementer må vises.
- PowerShell, de 10 største filene:
  Get-ChildItem C:\\ -Recurse -File -Force -ErrorAction SilentlyContinue | Sort-Object Length -Descending | Select-Object -First 10 FullName, @{n=''GB'';e={[math]::Round($_.Length/1GB,1)}}
- Eller verktøy som WinDirStat og TreeSize.

Løsning: Slett mappen C:\\ProgramData\\UpdateCache.

Kontroll: Ledig plass har økt.
Læringspoeng: Undersøk hva en fil er før du sletter den. Gode elever skriver hvorfor de mente denne var trygg å slette.'
FROM topics WHERE name = 'Lagring og filer';

-- Sikkerhet -------------------------------------------------------------

INSERT INTO tickets (topic_id, title, description, difficulty, script_name, solution)
SELECT id, 'Brannmuren er slått av',
    'Windows Sikkerhet viser advarsler om at PC-en ikke er beskyttet. Brukeren vet ikke hva hun har gjort.',
    1, 'brannmur_av.ps1',
    'Feil: Windows-brannmuren er slått av for alle nettverksprofiler (domene, privat og offentlig).

Slik finner du feilen:
- Windows Sikkerhet → Brannmur og nettverksbeskyttelse viser «Av».
- PowerShell: Get-NetFirewallProfile | Select Name, Enabled

Løsning: Slå på brannmuren for alle tre profilene.
PowerShell: Set-NetFirewallProfile -All -Enabled True

Kontroll: Windows Sikkerhet viser grønt.
Læringspoeng: Hva de tre nettverksprofilene betyr.'
FROM topics WHERE name = 'Sikkerhet';

INSERT INTO tickets (topic_id, title, description, difficulty, script_name, solution)
SELECT id, 'Ukjent konto er aktiv',
    'En sikkerhetsgjennomgang viser at en innebygd konto som alltid skal være deaktivert, er aktiv på denne PC-en. Finn kontoen og rett feilen.',
    2, 'gjestekonto_aktiv.ps1',
    'Feil: Den innebygde gjestekontoen (Guest/Gjest) er aktivert.

Slik finner du feilen:
- lusrmgr.msc → Brukere: Gjest mangler pil ned på ikonet.
- PowerShell: Get-LocalUser | Where-Object Enabled
- Gjestekontoens SID slutter alltid på -501.

Løsning: Deaktiver kontoen.
PowerShell: Get-LocalUser | Where-Object { $_.SID.Value -like ''*-501'' } | Disable-LocalUser

Kontroll: Get-LocalUser viser Enabled = False for gjestekontoen.
Læringspoeng: Sjekk også de andre innebygde kontoene (Administrator -500, DefaultAccount), og forklar hvorfor de bør være deaktivert.'
FROM topics WHERE name = 'Sikkerhet';
