"""
Databaselaget.

Vi bruker rå SQL via det offisielle mariadb-biblioteket (MariaDB Connector/Python)
i stedet for en ORM. Det gjør koden lett å lese for alle som kan litt SQL, og
spørringene kan kopieres rett inn i en MariaDB-klient for testing.

Bruk i rutene:
    from db import query, query_one, execute

    tickets = query("SELECT * FROM tickets WHERE topic_id = ?", (topic_id,))
    ticket  = query_one("SELECT * FROM tickets WHERE id = ?", (ticket_id,))
    new_id  = execute("INSERT INTO topics (name) VALUES (?)", ("DNS",))

Radene kommer tilbake som dict, så du skriver ticket["title"] i Python og
{{ ticket.title }} i templates.

VIKTIG: Bruk alltid ?-plassholdere for verdier – aldri f-strenger eller + i
SQL. Da beskytter biblioteket mot SQL-injeksjon.
"""
import re
from pathlib import Path

import click
import mariadb
from flask import current_app, g

BASE_DIR = Path(__file__).resolve().parent


def _connect():
    cfg = current_app.config
    return mariadb.connect(
        host=cfg["DB_HOST"],
        port=cfg["DB_PORT"],
        user=cfg["DB_USER"],
        password=cfg["DB_PASSWORD"],
        database=cfg["DB_NAME"],
    )


def get_db():
    """Én databasetilkobling per forespørsel, lagret i flask.g."""
    if "db" not in g:
        g.db = _connect()
    return g.db


def close_db(exception=None):
    """Lukkes automatisk av Flask når forespørselen er ferdig."""
    db = g.pop("db", None)
    if db is not None:
        db.close()


def query(sql, args=()):
    """Kjør en SELECT og returner alle rader som en liste med dicts."""
    cur = get_db().cursor(dictionary=True)
    cur.execute(sql, args)
    rows = cur.fetchall()
    cur.close()
    return rows


def query_one(sql, args=()):
    """Kjør en SELECT og returner første rad (dict), eller None."""
    cur = get_db().cursor(dictionary=True)
    cur.execute(sql, args)
    row = cur.fetchone()
    cur.close()
    return row


def execute(sql, args=()):
    """Kjør INSERT/UPDATE/DELETE, lagre (commit) og returner ny rad-id."""
    db = get_db()
    cur = db.cursor()
    cur.execute(sql, args)
    db.commit()
    new_id = cur.lastrowid
    cur.close()
    return new_id


def _run_sql_file(filename):
    """Kjør alle SQL-setningene i en fil.

    mariadb-biblioteket kjører én setning om gangen, så vi deler filen opp.
    Regel for .sql-filene: hver setning slutter med ; på slutten av en linje,
    og kommentarer står på egne linjer som starter med --.
    """
    text = (BASE_DIR / filename).read_text(encoding="utf-8")
    lines = [line for line in text.splitlines() if not line.strip().startswith("--")]
    statements = re.split(r";\s*$", "\n".join(lines), flags=re.MULTILINE)

    db = _connect()
    cur = db.cursor()
    for statement in statements:
        if statement.strip():
            cur.execute(statement)
    db.commit()
    db.close()


# --- Kommandolinje -------------------------------------------------------
#   flask --app app init-db          oppretter tabellene (sletter gamle!)
#   flask --app app init-db --seed   ... og legger inn eksempeldata


@click.command("init-db")
@click.option("--seed", is_flag=True, help="Legg inn eksempeltemaer og -tickets.")
@click.confirmation_option(prompt="Dette SLETTER alle eksisterende data. Fortsette?")
def init_db_command(seed):
    """Opprett databasetabellene på nytt."""
    _run_sql_file("schema.sql")
    click.echo("Tabellene er opprettet.")
    if seed:
        _run_sql_file("seed.sql")
        click.echo("Eksempeldata er lagt inn.")


def init_app(app):
    app.teardown_appcontext(close_db)
    app.cli.add_command(init_db_command)
