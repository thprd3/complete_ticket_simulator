"""
Innlogging og utlogging.

Elever logger inn med brukernavn og klasse (uten passord).
Lærere logger inn med ett felles passord (hash i .env).

Innlogget bruker ligger i session["user"], for eksempel:
    {"role": "student", "id": 7, "username": "ola", "class": "2ITA"}
    {"role": "teacher", "username": "Lærer"}
"""
from functools import wraps

from flask import (Blueprint, current_app, flash, redirect, render_template,
                   request, session, url_for)
from werkzeug.security import check_password_hash

from db import execute, query_one

bp = Blueprint("auth", __name__)


# --- Hjelpefunksjoner for tilgang ----------------------------------------

def current_user():
    return session.get("user")


def is_student():
    user = current_user()
    return user is not None and user["role"] == "student"


def is_teacher():
    user = current_user()
    return user is not None and user["role"] == "teacher"


def login_required(view):
    """Siden krever at man er logget inn (elev eller lærer)."""
    @wraps(view)
    def wrapper(*args, **kwargs):
        if current_user() is None:
            return redirect(url_for("auth.login"))
        return view(*args, **kwargs)
    return wrapper


def student_required(view):
    """Siden krever at man er logget inn som elev."""
    @wraps(view)
    def wrapper(*args, **kwargs):
        if not is_student():
            flash("Du må være logget inn som elev for å gjøre dette.", "error")
            return redirect(url_for("auth.login"))
        return view(*args, **kwargs)
    return wrapper


# --- Ruter ----------------------------------------------------------------

@bp.route("/login", methods=["GET", "POST"])
def login():
    if request.method == "POST":
        if request.form.get("role") == "teacher":
            return _login_teacher(request.form.get("password", ""))
        return _login_student(request.form.get("username", ""),
                              request.form.get("class", ""))
    return render_template("login.html")


@bp.route("/logout")
def logout():
    session.clear()
    flash("Du er logget ut.", "info")
    return redirect(url_for("auth.login"))


def _login_student(username, class_name):
    username = username.strip()
    class_name = class_name.strip()
    if not username or not class_name:
        flash("Fyll inn både brukernavn og klasse.", "error")
        return redirect(url_for("auth.login"))

    # Finn eleven, eller opprett hen første gang.
    student = query_one("SELECT id FROM students WHERE username = ? AND class = ?",
                        (username, class_name))
    if student:
        student_id = student["id"]
    else:
        student_id = execute("INSERT INTO students (username, class) VALUES (?, ?)",
                             (username, class_name))

    session.clear()
    session["user"] = {"role": "student", "id": student_id,
                       "username": username, "class": class_name}
    return redirect(url_for("student.index"))


def _login_teacher(password):
    password_hash = current_app.config["TEACHER_PASSWORD_HASH"]
    if not password_hash:
        flash("Lærerpassord er ikke satt opp. Se README.", "error")
        return redirect(url_for("auth.login"))
    if not check_password_hash(password_hash, password):
        flash("Feil passord.", "error")
        return redirect(url_for("auth.login"))

    session.clear()
    session["user"] = {"role": "teacher", "username": "Lærer"}
    return redirect(url_for("admin.index"))
