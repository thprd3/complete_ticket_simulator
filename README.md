# Ticket-simulator

Feilsøkingsoppgaver for IT-undervisning. Elever trekker en ticket, kjører et
PowerShell-script som planter feilen på sin egen VM, retter feilen og leverer
en rapport. Læreren vurderer innleveringene i admin-sidene.

## Oppsett

1. Opprett database og bruker i MariaDB:
   ```sql
   CREATE DATABASE ticketsim CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
   CREATE USER 'ticketsim'@'localhost' IDENTIFIED BY 'velg-et-passord';
   GRANT ALL PRIVILEGES ON ticketsim.* TO 'ticketsim'@'localhost';
   ```
2. Installer avhengigheter: `pip install -r requirements.txt`
3. Kopier `.env.example` til `.env` og fyll inn verdiene.
4. Lag lærerpassord: `flask --app app hash-password` (lim resultatet inn i `.env`)
5. Opprett tabeller: `flask --app app init-db --seed`
6. Start: `flask --app app run --debug`

## Mappestruktur

```
app.py          oppretter appen, kobler på rutene, CLI-kommandoer
config.py       innstillinger fra .env
db.py           databasetilkobling og hjelpefunksjoner (query, query_one, execute)
schema.sql      tabeller
seed.sql        eksempeldata
routes/         sidene, én fil per del: auth.py, student.py, admin.py
templates/      Jinja2-maler
static/         CSS
scripts/        PowerShell-scripts som planter feil
```

## Sider

| Adresse | Fil | Hva |
|---|---|---|
| `/login`, `/logout` | routes/auth.py | Innlogging for elev (navn + klasse) og lærer (passord) |
| `/` | routes/student.py | Velg tema/vanskelighetsgrad, se egne innleveringer |
| `/ticket/random` | routes/student.py | Trekk tilfeldig ticket (hopper over godkjente) |
| `/ticket/<id>` | routes/student.py | Ticket, nedlasting av script, rapportskjema |
| `/ticket/<id>/script` | routes/student.py | Last ned scriptet |
| `/ticket/<id>/submit` | routes/student.py | Lever rapport |
| `/admin/` | routes/admin.py | Alle innleveringer, filter på status og klasse |
| `/admin/submissions/<id>` | routes/admin.py | Les rapport, godkjenn/avvis med tilbakemelding |
| `/admin/assignments` | routes/admin.py | Pågående tickets, «hopp over» for en elev |
| `/admin/progress` | routes/admin.py | Elev mot tema, godkjente per vanskelighetsgrad, poeng |
| `/admin/progress.csv` | routes/admin.py | Samme tall som regneark (Excel) |
| `/admin/students/<id>` | routes/admin.py | Alt én elev har trukket, med status |
| `/admin/guide` | routes/admin.py | Lærerveiledning: alle tickets, scripts og løsninger (kan skrives ut) |
| `/admin/tickets` | routes/admin.py | Ticket-bibliotek og temaer |
| `/admin/tickets/new`, `/admin/tickets/<id>/edit` | routes/admin.py | Ny / rediger ticket |

Alle sider i `routes/admin.py` krever lærerinnlogging automatisk.

## Lage nye tickets

Gå til **Tickets → Ny ticket** og last opp `.ps1`-filen der, eller legg filen
i `scripts/` og velg den i nedtrekksmenyen. Start hvert script med VM-sjekken
fra eksempelscriptene, så det ikke kan kjøres på en vanlig PC.

Fyll inn **Lærerveiledning** (feil, hvordan den finnes, løsning) når du lager
en ticket. Den vises bare for lærere: på ticket-siden, ved vurdering av
innleveringer og under **Veiledning**.

Filnavnet på serveren kan gjerne beskrive feilen – eleven får alltid filen
som `ticket-<id>.ps1`. Ikke skriv løsningen i kommentarer i scriptet, siden
eleven kan åpne filen.

Eleven har én aktiv ticket om gangen og får aldri samme ticket to ganger.
Læreren kan hoppe over en ticket for en elev under **Pågående**.

### Viktig om elevenes VM-er

- Eleven bør være logget inn på VM-en med en konto som er administrator,
  og starte PowerShell «som administrator» derfra. Flere scripts endrer
  innstillinger for den innloggede brukeren (HKCU) – kjøres de med en annen
  admin-konto, havner feilen hos feil bruker.
- Noen scripts kutter nettverket (f.eks. «Ingen nettilgang», «Ikke nett etter
  at noen fikset PC-en»). Elevene må da bruke VM-konsollen, ikke Remote Desktop.
- Be elevene ta snapshot før de kjører et script.

Tickets kan ikke slettes, bare deaktiveres – da blir gamle innleveringer
liggende urørt.
