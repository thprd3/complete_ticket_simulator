"""
Konfigurasjon for Ticket-simulatoren.

Alle innstillinger leses fra miljøvariabler (eller fra en .env-fil i
prosjektmappen). Hver skole kan dermed kjøre sin egen instans med egne
innstillinger uten å endre koden. Se .env.example for en mal.
"""
import os
from pathlib import Path

from dotenv import load_dotenv

BASE_DIR = Path(__file__).resolve().parent
load_dotenv(BASE_DIR / ".env")


class Config:
    # Flask bruker denne til å signere session-cookies. MÅ endres i produksjon.
    SECRET_KEY = os.environ.get("SECRET_KEY", "dev-bytt-meg")

    # Navn som vises i toppen av siden – fint når flere skoler bruker appen.
    SCHOOL_NAME = os.environ.get("SCHOOL_NAME", "Ticket-simulator")

    # Database (MariaDB)
    DB_HOST = os.environ.get("DB_HOST", "localhost")
    DB_PORT = int(os.environ.get("DB_PORT", 3306))
    DB_USER = os.environ.get("DB_USER", "ticketsim")
    DB_PASSWORD = os.environ.get("DB_PASSWORD", "")
    DB_NAME = os.environ.get("DB_NAME", "ticketsim")

    # Lærerpassordet lagres som hash, aldri i klartekst.
    # Lag en hash med:  flask --app app hash-password
    TEACHER_PASSWORD_HASH = os.environ.get("TEACHER_PASSWORD_HASH", "")

    # Mappen der PowerShell-scriptene ligger.
    SCRIPTS_FOLDER = Path(os.environ.get("SCRIPTS_FOLDER", BASE_DIR / "scripts"))

    # Nettleseren sender ikke innloggings-cookien med skjemaer fra andre
    # nettsider. Beskytter mot at noen lurer læreren til å godkjenne noe.
    SESSION_COOKIE_SAMESITE = "Lax"

    # Største tillatte opplasting (scripts), i byte.
    MAX_CONTENT_LENGTH = 1024 * 1024

    # Rapporter lengre enn dette avvises (tegn).
    MAX_REPORT_LENGTH = int(os.environ.get("MAX_REPORT_LENGTH", 20000))
