-- Databaseskjema for Ticket-simulatoren (MariaDB 10.5+)
--
-- Kjøres med:  flask --app app init-db
-- ADVARSEL: Sletter eksisterende tabeller og data!
--
-- Endringer fra originalskjemaet:
--   * Eksplisitte FOREIGN KEY-er (MariaDB ignorerer i mange versjoner
--     REFERENCES skrevet direkte på kolonnen).
--   * utf8mb4 slik at æ, ø, å og alt annet lagres riktig.
--   * students: UNIQUE(username, class) – samme elev får samme rad hver gang.
--   * tickets.active: skjul en ticket uten å slette gamle innleveringer.
--   * tickets.solution: lærerveiledning med feil og løsning.
--   * submissions.feedback og reviewed_at: læreren kan begrunne en avvisning.
--   * assignments: hvilke tickets hver elev har trukket (fast tildeling).

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS submissions;
DROP TABLE IF EXISTS assignments;
DROP TABLE IF EXISTS students;
DROP TABLE IF EXISTS tickets;
DROP TABLE IF EXISTS topics;
SET FOREIGN_KEY_CHECKS = 1;

CREATE TABLE topics (
    id   INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE tickets (
    id          INT AUTO_INCREMENT PRIMARY KEY,
    topic_id    INT NOT NULL,
    title       VARCHAR(200) NOT NULL,
    description TEXT NOT NULL,
    difficulty  TINYINT NOT NULL,          -- 1=lett, 2=middels, 3=vanskelig
    script_name VARCHAR(100),              -- filnavn i scripts-mappen
    solution    TEXT,                      -- lærerveiledning: feil og løsning (vises bare for lærere)
    active      BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT chk_difficulty CHECK (difficulty BETWEEN 1 AND 3),
    CONSTRAINT fk_ticket_topic FOREIGN KEY (topic_id) REFERENCES topics(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE students (
    id       INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(100) NOT NULL,
    class    VARCHAR(50) NOT NULL DEFAULT '',
    UNIQUE KEY uq_student (username, class)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- En tildeling = en elev har trukket en ticket.
-- Eleven har maks én 'active' om gangen og kan ikke trekke ny før rapporten
-- er levert ('submitted') eller læreren hopper over den ('skipped').
-- UNIQUE gjør at en elev aldri får samme ticket to ganger.
CREATE TABLE assignments (
    id         INT AUTO_INCREMENT PRIMARY KEY,
    student_id INT NOT NULL,
    ticket_id  INT NOT NULL,
    drawn_at   DATETIME NOT NULL DEFAULT NOW(),
    status     ENUM('active', 'submitted', 'skipped') NOT NULL DEFAULT 'active',
    closed_at  DATETIME DEFAULT NULL,
    UNIQUE KEY uq_assignment (student_id, ticket_id),
    CONSTRAINT fk_asg_student FOREIGN KEY (student_id) REFERENCES students(id),
    CONSTRAINT fk_asg_ticket  FOREIGN KEY (ticket_id)  REFERENCES tickets(id),
    INDEX idx_asg_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE submissions (
    id           INT AUTO_INCREMENT PRIMARY KEY,
    student_id   INT NOT NULL,
    ticket_id    INT NOT NULL,
    report       TEXT,
    submitted_at DATETIME NOT NULL DEFAULT NOW(),
    approved     BOOLEAN DEFAULT NULL,     -- NULL=ikke vurdert, 1=godkjent, 0=avvist
    feedback     TEXT,                     -- lærerens kommentar
    reviewed_at  DATETIME DEFAULT NULL,
    CONSTRAINT fk_sub_student FOREIGN KEY (student_id) REFERENCES students(id),
    CONSTRAINT fk_sub_ticket  FOREIGN KEY (ticket_id)  REFERENCES tickets(id),
    INDEX idx_sub_approved (approved),
    INDEX idx_sub_submitted (submitted_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
