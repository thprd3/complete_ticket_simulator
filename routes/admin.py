"""
Lærersider: innleveringer, pågående tickets, progresjon og administrasjon
av tickets og temaer.

Alle adressene her starter med /admin (se app.py), og require_teacher()
under sjekker lærerinnlogging for ALLE sidene i denne filen. Nye sider
du legger til her blir derfor automatisk beskyttet.
"""
import csv
import io

from flask import (Blueprint, Response, abort, current_app, flash, redirect,
                   render_template, request, url_for)
from werkzeug.utils import secure_filename

from db import execute, query, query_one
from routes.auth import is_teacher

bp = Blueprint("admin", __name__)


@bp.before_request
def require_teacher():
    if not is_teacher():
        flash("Du må være logget inn som lærer.", "error")
        return redirect(url_for("auth.login"))


# --- Innleveringer --------------------------------------------------------

STATUS_FILTERS = {
    "pending": "sub.approved IS NULL",
    "approved": "sub.approved = 1",
    "rejected": "sub.approved = 0",
}


@bp.route("/")
def index():
    """Oversikt over alle innleveringer, med filter på status og klasse."""
    status = request.args.get("status", "pending")
    class_name = request.args.get("class", "")

    sql = """SELECT sub.id, sub.submitted_at, sub.approved,
                    s.username, s.class,
                    t.id AS ticket_id, t.title, t.difficulty,
                    p.name AS topic_name
             FROM submissions sub
             JOIN students s ON s.id = sub.student_id
             JOIN tickets t  ON t.id = sub.ticket_id
             JOIN topics p   ON p.id = t.topic_id
             WHERE 1 = 1"""
    args = []
    if status in STATUS_FILTERS:
        sql += " AND " + STATUS_FILTERS[status]
    if class_name:
        sql += " AND s.class = ?"
        args.append(class_name)
    sql += " ORDER BY sub.submitted_at DESC"

    submissions = query(sql, args)
    classes = query("SELECT DISTINCT class FROM students ORDER BY class")
    pending_count = query_one(
        "SELECT COUNT(*) AS n FROM submissions WHERE approved IS NULL")["n"]

    return render_template("admin/submissions.html", submissions=submissions,
                           classes=classes, status=status, class_name=class_name,
                           pending_count=pending_count)


@bp.route("/submissions/<int:submission_id>")
def show_submission(submission_id):
    """Vis én innlevering med hele rapporten og ticketen den gjelder."""
    submission = query_one(
        """SELECT sub.*, s.username, s.class,
                  t.title, t.description, t.difficulty, t.solution, p.name AS topic_name
           FROM submissions sub
           JOIN students s ON s.id = sub.student_id
           JOIN tickets t  ON t.id = sub.ticket_id
           JOIN topics p   ON p.id = t.topic_id
           WHERE sub.id = ?""",
        (submission_id,),
    )
    if submission is None:
        abort(404)
    return render_template("admin/submission.html", sub=submission)


@bp.route("/submissions/<int:submission_id>/approve", methods=["POST"])
def approve_submission(submission_id):
    return _review(submission_id, approved=True)


@bp.route("/submissions/<int:submission_id>/reject", methods=["POST"])
def reject_submission(submission_id):
    return _review(submission_id, approved=False)


def _review(submission_id, approved):
    feedback = request.form.get("feedback", "").strip() or None
    execute("UPDATE submissions SET approved = ?, feedback = ?, reviewed_at = NOW() "
            "WHERE id = ?", (approved, feedback, submission_id))
    flash("Innleveringen er godkjent." if approved else "Innleveringen er avvist.",
          "success")
    return redirect(url_for("admin.index"))


# --- Pågående tickets (fast tildeling) ------------------------------------

@bp.route("/assignments")
def assignments():
    """Hvilke tickets elevene jobber med akkurat nå."""
    class_name = request.args.get("class", "")

    sql = """SELECT a.id, a.drawn_at, s.username, s.class,
                    t.id AS ticket_id, t.title, t.difficulty, p.name AS topic_name
             FROM assignments a
             JOIN students s ON s.id = a.student_id
             JOIN tickets t  ON t.id = a.ticket_id
             JOIN topics p   ON p.id = t.topic_id
             WHERE a.status = 'active'"""
    args = []
    if class_name:
        sql += " AND s.class = ?"
        args.append(class_name)
    sql += " ORDER BY s.class, s.username"

    classes = query("SELECT DISTINCT class FROM students ORDER BY class")
    return render_template("admin/assignments.html", assignments=query(sql, args),
                           classes=classes, class_name=class_name)


@bp.route("/assignments/<int:assignment_id>/skip", methods=["POST"])
def skip_assignment(assignment_id):
    """Hopp over ticketen for eleven. Eleven kan da trekke en ny, og får
    aldri denne ticketen igjen."""
    execute("""UPDATE assignments SET status = 'skipped', closed_at = NOW()
               WHERE id = ? AND status = 'active'""", (assignment_id,))
    flash("Ticketen er hoppet over. Eleven kan trekke en ny.", "success")
    return redirect(url_for("admin.assignments", **{"class": request.args.get("class", "")}))


# --- Progresjon -----------------------------------------------------------

@bp.route("/progress")
def progress():
    """Elev mot tema: antall godkjente tickets per vanskelighetsgrad."""
    class_name = request.args.get("class", "")
    classes = query("SELECT DISTINCT class FROM students ORDER BY class")
    return render_template("admin/progress.html", classes=classes,
                           class_name=class_name, **_progress_data(class_name))


@bp.route("/progress.csv")
def progress_csv():
    """Samme tall som progresjonssiden, som regneark (åpnes i Excel)."""
    class_name = request.args.get("class", "")
    data = _progress_data(class_name)

    out = io.StringIO()
    writer = csv.writer(out, delimiter=";")  # norsk Excel bruker semikolon
    header = ["Elev", "Klasse"]
    for topic in data["topics"]:
        header += [f"{topic['name']} lett", f"{topic['name']} middels",
                   f"{topic['name']} vanskelig"]
    header += ["Godkjent totalt", "Poeng", "Venter på vurdering", "Hoppet over"]
    writer.writerow(header)

    for s in data["students"]:
        row = [s["username"], s["class"]]
        for topic in data["topics"]:
            cell = data["counts"].get(s["id"], {}).get(topic["id"], {})
            row += [cell.get(1, 0), cell.get(2, 0), cell.get(3, 0)]
        row += [s["approved"], s["points"], s["pending"], s["skipped"]]
        writer.writerow(row)

    filename = f"progresjon-{class_name or 'alle'}.csv"
    # utf-8-sig legger til BOM, så Excel viser æøå riktig.
    return Response(out.getvalue().encode("utf-8-sig"), mimetype="text/csv",
                    headers={"Content-Disposition": f'attachment; filename="{secure_filename(filename)}"'})


@bp.route("/students/<int:student_id>")
def show_student(student_id):
    """Alt én elev har trukket, med status på hver ticket."""
    student = query_one("SELECT * FROM students WHERE id = ?", (student_id,))
    if student is None:
        abort(404)

    rows = query(
        """SELECT a.status, a.drawn_at,
                  t.id AS ticket_id, t.title, t.difficulty, p.name AS topic_name,
                  last.id AS submission_id, last.approved, last.submitted_at
           FROM assignments a
           JOIN tickets t ON t.id = a.ticket_id
           JOIN topics p  ON p.id = t.topic_id
           LEFT JOIN submissions last ON last.id = (
               SELECT id FROM submissions
               WHERE student_id = a.student_id AND ticket_id = a.ticket_id
               ORDER BY submitted_at DESC, id DESC LIMIT 1)
           WHERE a.student_id = ?
           ORDER BY a.drawn_at DESC""",
        (student_id,),
    )
    return render_template("admin/student.html", student=student, rows=rows)


def _progress_data(class_name):
    """Henter tallene til progresjonssiden og CSV-eksporten.

    Returnerer:
      topics     alle temaer
      students   elevene, med totaler (approved, points, pending, skipped, active_title)
      counts     counts[elev_id][tema_id][vanskelighetsgrad] = antall godkjente tickets
      available  available[tema_id][vanskelighetsgrad] = antall aktive tickets
    """
    topics = query("SELECT id, name FROM topics ORDER BY name")

    sql = """SELECT s.id, s.username, s.class,
                    (SELECT COUNT(DISTINCT sub.ticket_id) FROM submissions sub
                     WHERE sub.student_id = s.id AND sub.approved = 1) AS approved,
                    (SELECT COALESCE(SUM(t.difficulty), 0) FROM tickets t
                     WHERE t.id IN (SELECT ticket_id FROM submissions
                                    WHERE student_id = s.id AND approved = 1)) AS points,
                    (SELECT COUNT(*) FROM submissions sub
                     WHERE sub.student_id = s.id AND sub.approved IS NULL) AS pending,
                    (SELECT COUNT(*) FROM assignments a
                     WHERE a.student_id = s.id AND a.status = 'skipped') AS skipped,
                    (SELECT t.title FROM assignments a JOIN tickets t ON t.id = a.ticket_id
                     WHERE a.student_id = s.id AND a.status = 'active') AS active_title
             FROM students s"""
    args = []
    if class_name:
        sql += " WHERE s.class = ?"
        args.append(class_name)
    sql += " ORDER BY s.class, s.username"
    students = query(sql, args)

    counts = {}
    for row in query(
        """SELECT sub.student_id, t.topic_id, t.difficulty,
                  COUNT(DISTINCT sub.ticket_id) AS n
           FROM submissions sub JOIN tickets t ON t.id = sub.ticket_id
           WHERE sub.approved = 1
           GROUP BY sub.student_id, t.topic_id, t.difficulty"""
    ):
        cell = counts.setdefault(row["student_id"], {}).setdefault(row["topic_id"], {})
        cell[row["difficulty"]] = row["n"]

    available = {}
    for row in query("""SELECT topic_id, difficulty, COUNT(*) AS n FROM tickets
                        WHERE active = 1 GROUP BY topic_id, difficulty"""):
        available.setdefault(row["topic_id"], {})[row["difficulty"]] = row["n"]

    return {"topics": topics, "students": students, "counts": counts,
            "available": available}


# --- Tickets og temaer ----------------------------------------------------

@bp.route("/tickets")
def tickets():
    """Ticket-biblioteket: alle tickets, temaer og hvilke scripts som finnes."""
    all_tickets = query(
        """SELECT t.id, t.title, t.difficulty, t.script_name, t.active,
                  p.name AS topic_name,
                  (SELECT COUNT(*) FROM submissions WHERE ticket_id = t.id) AS submission_count
           FROM tickets t JOIN topics p ON p.id = t.topic_id
           ORDER BY p.name, t.difficulty, t.title"""
    )
    topics = query("SELECT id, name FROM topics ORDER BY name")
    return render_template("admin/tickets.html", tickets=all_tickets, topics=topics,
                           script_files=_script_files())


@bp.route("/guide")
def guide():
    """Lærerveiledning: alle tickets med beskrivelse, script og løsning. Laget for utskrift."""
    show_inactive = request.args.get("inactive") == "1"
    sql = """SELECT t.*, p.name AS topic_name
             FROM tickets t JOIN topics p ON p.id = t.topic_id"""
    if not show_inactive:
        sql += " WHERE t.active = 1"
    sql += " ORDER BY p.name, t.difficulty, t.title"

    tickets = query(sql)
    for ticket in tickets:
        ticket["script_code"] = _read_script(ticket["script_name"])
    return render_template("admin/guide.html", tickets=tickets,
                           show_inactive=show_inactive)


@bp.route("/tickets/new", methods=["GET", "POST"])
def new_ticket():
    if request.method == "POST":
        data = _read_ticket_form()
        if data:
            execute("""INSERT INTO tickets
                         (topic_id, title, description, difficulty, script_name,
                          solution, active)
                       VALUES (?, ?, ?, ?, ?, ?, ?)""",
                    (data["topic_id"], data["title"], data["description"],
                     data["difficulty"], data["script_name"], data["solution"],
                     data["active"]))
            flash("Ticketen er lagt til.", "success")
            return redirect(url_for("admin.tickets"))
        ticket = request.form  # vis skjemaet igjen med det læreren skrev
    else:
        ticket = {"active": True}
    return _render_ticket_form(ticket, is_new=True)


@bp.route("/tickets/<int:ticket_id>/edit", methods=["GET", "POST"])
def edit_ticket(ticket_id):
    ticket = query_one("SELECT * FROM tickets WHERE id = ?", (ticket_id,))
    if ticket is None:
        abort(404)

    if request.method == "POST":
        data = _read_ticket_form()
        if data:
            execute("""UPDATE tickets
                       SET topic_id = ?, title = ?, description = ?,
                           difficulty = ?, script_name = ?, solution = ?, active = ?
                       WHERE id = ?""",
                    (data["topic_id"], data["title"], data["description"],
                     data["difficulty"], data["script_name"], data["solution"],
                     data["active"], ticket_id))
            flash("Ticketen er oppdatert.", "success")
            return redirect(url_for("admin.tickets"))
        ticket = dict(request.form, id=ticket_id)
    return _render_ticket_form(ticket, is_new=False)


@bp.route("/topics/new", methods=["POST"])
def new_topic():
    name = request.form.get("name", "").strip()
    if not name:
        flash("Temaet må ha et navn.", "error")
    elif query_one("SELECT id FROM topics WHERE name = ?", (name,)):
        flash(f"Temaet «{name}» finnes allerede.", "error")
    else:
        execute("INSERT INTO topics (name) VALUES (?)", (name,))
        flash(f"Temaet «{name}» er lagt til.", "success")
    return redirect(url_for("admin.tickets"))


# --- Hjelpefunksjoner -----------------------------------------------------

def _script_files():
    """Navnene på alle .ps1-filer i scripts-mappen."""
    folder = current_app.config["SCRIPTS_FOLDER"]
    return sorted(p.name for p in folder.glob("*.ps1"))


def _read_script(script_name):
    """Innholdet i et script som tekst, eller None hvis filen mangler."""
    if not script_name or script_name not in _script_files():
        return None
    path = current_app.config["SCRIPTS_FOLDER"] / script_name
    return path.read_text(encoding="utf-8-sig", errors="replace")


def _render_ticket_form(ticket, is_new):
    topics = query("SELECT id, name FROM topics ORDER BY name")
    return render_template("admin/ticket_form.html", ticket=ticket, is_new=is_new,
                           topics=topics, script_files=_script_files())


def _read_ticket_form():
    """Les og sjekk ticket-skjemaet. Lagrer opplastet script i scripts-mappen.

    Returnerer en dict med verdiene, eller None (og viser feilmeldinger)
    hvis noe er feil.
    """
    form = request.form
    errors = []

    title = form.get("title", "").strip()
    description = form.get("description", "").strip()
    topic_id = form.get("topic_id", type=int)
    difficulty = form.get("difficulty", type=int)
    script_name = form.get("script_name") or None

    if not title:
        errors.append("Tittel mangler.")
    if not description:
        errors.append("Beskrivelse mangler.")
    if not topic_id or not query_one("SELECT id FROM topics WHERE id = ?", (topic_id,)):
        errors.append("Velg et tema.")
    if difficulty not in (1, 2, 3):
        errors.append("Velg vanskelighetsgrad.")
    if script_name and script_name not in _script_files():
        errors.append("Valgt script finnes ikke i scripts-mappen.")

    # Et opplastet script erstatter valget i nedtrekksmenyen.
    upload = request.files.get("script_file")
    if upload and upload.filename:
        filename = secure_filename(upload.filename)
        if not filename.lower().endswith(".ps1"):
            errors.append("Scriptet må være en .ps1-fil.")
        elif not errors:
            upload.save(current_app.config["SCRIPTS_FOLDER"] / filename)
            script_name = filename

    for error in errors:
        flash(error, "error")
    if errors:
        return None

    return {"title": title, "description": description, "topic_id": topic_id,
            "difficulty": difficulty, "script_name": script_name,
            "solution": form.get("solution", "").strip() or None,
            "active": "active" in form}
