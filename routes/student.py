"""
Elevsider: forside, trekk ticket, vis ticket, last ned script og send inn rapport.

Fast tildeling: Eleven har maks én aktiv ticket om gangen (tabellen assignments).
Ny ticket kan trekkes når rapporten er levert, eller når læreren har hoppet
over ticketen. En elev får aldri samme ticket to ganger.
"""
import io

from flask import (Blueprint, abort, current_app, flash, redirect,
                   render_template, request, send_file, url_for)
from werkzeug.security import safe_join

from db import execute, query, query_one
from routes.auth import (current_user, is_teacher, login_required,
                         student_required)

bp = Blueprint("student", __name__)


@bp.route("/")
@login_required
def index():
    """Forside: aktiv ticket eller trekk ny, og egne innleveringer."""
    if is_teacher():
        return redirect(url_for("admin.index"))

    student_id = current_user()["id"]
    topics = query("SELECT id, name FROM topics ORDER BY name")
    submissions = query(
        """SELECT sub.id, sub.ticket_id, sub.submitted_at, sub.approved, sub.feedback,
                  t.title
           FROM submissions sub
           JOIN tickets t ON t.id = sub.ticket_id
           WHERE sub.student_id = ?
           ORDER BY sub.submitted_at DESC""",
        (student_id,),
    )
    return render_template("index.html", topics=topics, submissions=submissions,
                           active=_active_assignment(student_id))


@bp.route("/ticket/random")
@student_required
def random_ticket():
    """Trekk en tilfeldig aktiv ticket eleven ikke har hatt før."""
    student_id = current_user()["id"]

    active = _active_assignment(student_id)
    if active:
        flash("Du har allerede en ticket du jobber med. Lever rapport på den først, "
              "eller spør læreren om å hoppe over den.", "info")
        return redirect(url_for("student.show_ticket", ticket_id=active["ticket_id"]))

    topic_id = request.args.get("topic", type=int)
    difficulty = request.args.get("difficulty", type=int)

    sql = """SELECT id FROM tickets
             WHERE active = 1
               AND id NOT IN (SELECT ticket_id FROM assignments WHERE student_id = ?)"""
    args = [student_id]
    if topic_id:
        sql += " AND topic_id = ?"
        args.append(topic_id)
    if difficulty:
        sql += " AND difficulty = ?"
        args.append(difficulty)
    sql += " ORDER BY RAND() LIMIT 1"

    ticket = query_one(sql, args)
    if ticket is None:
        flash("Fant ingen flere tickets med dette valget. Prøv et annet tema "
              "eller en annen vanskelighetsgrad.", "info")
        return redirect(url_for("student.index"))

    execute("INSERT INTO assignments (student_id, ticket_id) VALUES (?, ?)",
            (student_id, ticket["id"]))
    return redirect(url_for("student.show_ticket", ticket_id=ticket["id"]))


@bp.route("/ticket/<int:ticket_id>")
@login_required
def show_ticket(ticket_id):
    ticket = _get_ticket_or_404(ticket_id)
    if is_teacher():
        return render_template("ticket.html", ticket=ticket, assignment=None,
                               previous=[], can_submit=False,
                               script_filename=script_download_name(ticket_id))

    assignment, previous, can_submit = _student_state(ticket_id)
    return render_template("ticket.html", ticket=ticket, assignment=assignment,
                           previous=previous, can_submit=can_submit,
                           script_filename=script_download_name(ticket_id))


@bp.route("/ticket/<int:ticket_id>/script")
@login_required
def download_script(ticket_id):
    """Last ned PowerShell-scriptet som hører til ticketen."""
    ticket = _get_ticket_or_404(ticket_id)
    if not is_teacher():
        _student_state(ticket_id)  # 404 hvis eleven ikke har trukket ticketen
    if not ticket["script_name"]:
        abort(404)

    # safe_join hindrer at et filnavn som "../app.py" henter filer utenfor mappen.
    path = safe_join(str(current_app.config["SCRIPTS_FOLDER"]), ticket["script_name"])
    try:
        with open(path, "rb") as f:
            data = f.read()
    except (TypeError, OSError):
        abort(404)

    # Eleven får et nøytralt filnavn, så navnet ikke avslører feilen.
    return send_file(io.BytesIO(_with_utf8_bom(data)), as_attachment=True,
                     download_name=script_download_name(ticket_id),
                     mimetype="application/octet-stream")


@bp.route("/ticket/<int:ticket_id>/submit", methods=["POST"])
@student_required
def submit_report(ticket_id):
    _get_ticket_or_404(ticket_id)
    _, _, can_submit = _student_state(ticket_id)
    if not can_submit:
        flash("Du kan ikke levere rapport på denne ticketen nå.", "error")
        return redirect(url_for("student.show_ticket", ticket_id=ticket_id))

    report = request.form.get("report", "").strip()
    if not report:
        flash("Rapporten kan ikke være tom.", "error")
        return redirect(url_for("student.show_ticket", ticket_id=ticket_id))
    if len(report) > current_app.config["MAX_REPORT_LENGTH"]:
        flash("Rapporten er for lang.", "error")
        return redirect(url_for("student.show_ticket", ticket_id=ticket_id))

    student_id = current_user()["id"]
    execute("INSERT INTO submissions (student_id, ticket_id, report) VALUES (?, ?, ?)",
            (student_id, ticket_id, report))
    execute("""UPDATE assignments SET status = 'submitted', closed_at = NOW()
               WHERE student_id = ? AND ticket_id = ? AND status = 'active'""",
            (student_id, ticket_id))
    flash("Rapporten er levert! Læreren vurderer den så snart som mulig.", "success")
    return redirect(url_for("student.index"))


# --- Hjelpefunksjoner -----------------------------------------------------

def script_download_name(ticket_id):
    return f"ticket-{ticket_id}.ps1"


def _active_assignment(student_id):
    """Ticketen eleven jobber med nå, eller None."""
    return query_one(
        """SELECT a.ticket_id, a.drawn_at, t.title
           FROM assignments a JOIN tickets t ON t.id = a.ticket_id
           WHERE a.student_id = ? AND a.status = 'active'""",
        (student_id,),
    )


def _student_state(ticket_id):
    """Elevens forhold til en ticket: (tildeling, tidligere innleveringer, kan levere?).

    Eleven får bare se tickets hen har trukket. Rapport kan leveres når
    ticketen er aktiv, eller på nytt når forrige rapport ble avvist.
    """
    student_id = current_user()["id"]
    assignment = query_one(
        "SELECT status FROM assignments WHERE student_id = ? AND ticket_id = ?",
        (student_id, ticket_id),
    )
    if assignment is None:
        abort(404)

    previous = query(
        """SELECT submitted_at, approved, feedback FROM submissions
           WHERE student_id = ? AND ticket_id = ?
           ORDER BY submitted_at DESC""",
        (student_id, ticket_id),
    )
    last_rejected = bool(previous) and previous[0]["approved"] == 0
    can_submit = assignment["status"] == "active" or (
        assignment["status"] == "submitted" and last_rejected)
    return assignment, previous, can_submit


def _get_ticket_or_404(ticket_id):
    """Hent ticket med temanavn."""
    ticket = query_one(
        """SELECT t.*, p.name AS topic_name
           FROM tickets t JOIN topics p ON p.id = t.topic_id
           WHERE t.id = ?""",
        (ticket_id,),
    )
    if ticket is None:
        abort(404)
    return ticket


def _with_utf8_bom(data):
    """Windows PowerShell 5.1 leser UTF-8 uten BOM feil (æøå blir rot).
    Legg til BOM hvis filen er UTF-8 og mangler den."""
    bom = b"\xef\xbb\xbf"
    if data.startswith(bom):
        return data
    try:
        data.decode("utf-8")
    except UnicodeDecodeError:
        return data  # ikke UTF-8 (f.eks. ANSI eller UTF-16) – la filen være
    return bom + data
