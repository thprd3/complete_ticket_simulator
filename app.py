"""
Ticket-simulator – startpunkt for applikasjonen.

Kjør lokalt (utvikling):
    flask --app app run --debug

Rutene (sidene) ligger i mappen routes/, én fil per del av appen:
    routes/auth.py     innlogging og utlogging (elev og lærer)
    routes/student.py  forside, trekk ticket, vis ticket, send inn rapport
    routes/admin.py    lærersider: innleveringer og ticket-bibliotek

Hver fil har sin egen "blueprint" – en samling ruter. I stedet for
@app.route skriver man @bp.route i disse filene. Under kobles de til appen.
Vil du lage en ny del av appen? Kopier en av filene og legg den til under.
"""
import click
from flask import Flask, session
from werkzeug.security import generate_password_hash

import db
from config import Config
from routes import admin, auth, student

app = Flask(__name__)
app.config.from_object(Config)

if app.config["SECRET_KEY"] == "dev-bytt-meg":
    app.logger.warning("SECRET_KEY er ikke satt – sett den i .env før produksjon!")

db.init_app(app)

app.register_blueprint(auth.bp)
app.register_blueprint(student.bp)
app.register_blueprint(admin.bp, url_prefix="/admin")  # alle adresser starter med /admin


# --- Ting som skal være tilgjengelig i alle templates ---------------------

DIFFICULTY_LABELS = {1: "Lett", 2: "Middels", 3: "Vanskelig"}


@app.context_processor
def inject_globals():
    return {
        "school_name": app.config["SCHOOL_NAME"],
        "current_user": session.get("user"),
    }


@app.template_filter("difficulty")
def difficulty_filter(value):
    """Vanskelighetsgrad som tekst: {{ ticket.difficulty | difficulty }}"""
    return DIFFICULTY_LABELS.get(value, "Ukjent")


@app.template_filter("datetime")
def datetime_filter(value):
    """Norsk datoformat: {{ sub.submitted_at | datetime }} -> 08.12.2026 14:05"""
    return value.strftime("%d.%m.%Y %H:%M") if value else ""


# --- Kommandolinje --------------------------------------------------------


@app.cli.command("hash-password")
@click.password_option(prompt="Nytt lærerpassord")
def hash_password_command(password):
    """Lag en hash av lærerpassordet til TEACHER_PASSWORD_HASH i .env."""
    click.echo("\nLegg denne linjen i .env:\n")
    # Enkle anførselstegn hindrer at $-tegnene i hashen tolkes som variabler.
    click.echo(f"TEACHER_PASSWORD_HASH='{generate_password_hash(password)}'")


if __name__ == "__main__":
    app.run(debug=True)
