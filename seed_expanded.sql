-- seed_expanded.sql  ─ ERP project metrics seed data

CREATE TABLE IF NOT EXISTS projects (
    id              INTEGER PRIMARY KEY,
    name            TEXT NOT NULL,
    team_size       INTEGER,
    deadline        DATE,
    created_at      DATE DEFAULT CURRENT_DATE
);

CREATE TABLE IF NOT EXISTS milestones (
    id              INTEGER PRIMARY KEY,
    project_id      INTEGER REFERENCES projects(id),
    title           TEXT,
    completion_pct  REAL DEFAULT 0,   -- 0-100
    due_date        DATE
);

CREATE TABLE IF NOT EXISTS task_velocity (
    id              INTEGER PRIMARY KEY,
    project_id      INTEGER REFERENCES projects(id),
    week_ending     DATE,
    tasks_completed INTEGER,
    tasks_planned   INTEGER
);

CREATE TABLE IF NOT EXISTS eod_logs (
    id              INTEGER PRIMARY KEY,
    project_id      INTEGER REFERENCES projects(id),
    log_date        DATE,
    submitted       INTEGER DEFAULT 0  -- 1 = submitted, 0 = missed
);

-- ── Projects ──────────────────────────────────────────────────────────────────
INSERT INTO projects VALUES (1, 'Data Migration',        6, '2026-05-04', '2026-01-10');
INSERT INTO projects VALUES (2, 'API Refactoring',       4, '2026-06-15', '2026-02-01');
INSERT INTO projects VALUES (3, 'Auth Service Overhaul', 3, '2026-07-30', '2026-02-15');
INSERT INTO projects VALUES (4, 'Internal Dashboard',    5, '2026-08-01', '2026-03-01');
INSERT INTO projects VALUES (5, 'Design System',         7, '2026-05-07', '2026-01-20');
INSERT INTO projects VALUES (6, 'Mobile App v2',         8, '2026-09-01', '2026-03-10');

-- ── Milestones ────────────────────────────────────────────────────────────────
-- Data Migration
INSERT INTO milestones VALUES (1,  1, 'Schema mapping',        100, '2026-02-01');
INSERT INTO milestones VALUES (2,  1, 'ETL pipeline',           85, '2026-03-15');
INSERT INTO milestones VALUES (3,  1, 'Data validation',        90, '2026-04-01');
INSERT INTO milestones VALUES (4,  1, 'Cutover dry run',        70, '2026-04-25');
-- API Refactoring
INSERT INTO milestones VALUES (5,  2, 'Audit existing APIs',   100, '2026-03-01');
INSERT INTO milestones VALUES (6,  2, 'Design new contracts',   20, '2026-04-01');
INSERT INTO milestones VALUES (7,  2, 'Implementation',          5, '2026-05-15');
INSERT INTO milestones VALUES (8,  2, 'Testing & rollout',       0, '2026-06-10');
-- Auth Service Overhaul
INSERT INTO milestones VALUES (9,  3, 'Requirements',          100, '2026-03-01');
INSERT INTO milestones VALUES (10, 3, 'OAuth integration',      60, '2026-05-01');
INSERT INTO milestones VALUES (11, 3, 'MFA implementation',     30, '2026-06-15');
INSERT INTO milestones VALUES (12, 3, 'Security audit',          0, '2026-07-20');
-- Internal Dashboard
INSERT INTO milestones VALUES (13, 4, 'Wireframes',            100, '2026-03-15');
INSERT INTO milestones VALUES (14, 4, 'Backend API',            40, '2026-05-01');
INSERT INTO milestones VALUES (15, 4, 'Frontend build',         15, '2026-06-15');
INSERT INTO milestones VALUES (16, 4, 'UAT',                     0, '2026-07-20');
-- Design System
INSERT INTO milestones VALUES (17, 5, 'Token definitions',     100, '2026-02-15');
INSERT INTO milestones VALUES (18, 5, 'Component library',      55, '2026-04-01');
INSERT INTO milestones VALUES (19, 5, 'Docs site',              20, '2026-05-01');
INSERT INTO milestones VALUES (20, 5, 'Adoption rollout',        0, '2026-05-05');
-- Mobile App v2
INSERT INTO milestones VALUES (21, 6, 'UX Research',           100, '2026-03-20');
INSERT INTO milestones VALUES (22, 6, 'Design mockups',         80, '2026-04-15');
INSERT INTO milestones VALUES (23, 6, 'Core features',          45, '2026-06-30');
INSERT INTO milestones VALUES (24, 6, 'Beta release',            5, '2026-08-15');

-- ── Task Velocity (last 4 weeks) ──────────────────────────────────────────────
INSERT INTO task_velocity VALUES (NULL, 1, '2026-04-11', 18, 20);
INSERT INTO task_velocity VALUES (NULL, 1, '2026-04-18', 22, 22);
INSERT INTO task_velocity VALUES (NULL, 1, '2026-04-25', 20, 21);
INSERT INTO task_velocity VALUES (NULL, 1, '2026-05-02', 19, 20);

INSERT INTO task_velocity VALUES (NULL, 2, '2026-04-11',  5, 12);
INSERT INTO task_velocity VALUES (NULL, 2, '2026-04-18',  6, 12);
INSERT INTO task_velocity VALUES (NULL, 2, '2026-04-25',  4, 12);
INSERT INTO task_velocity VALUES (NULL, 2, '2026-05-02',  7, 12);

INSERT INTO task_velocity VALUES (NULL, 3, '2026-04-11',  3,  8);
INSERT INTO task_velocity VALUES (NULL, 3, '2026-04-18',  3,  8);
INSERT INTO task_velocity VALUES (NULL, 3, '2026-04-25',  4,  8);
INSERT INTO task_velocity VALUES (NULL, 3, '2026-05-02',  3,  8);

INSERT INTO task_velocity VALUES (NULL, 4, '2026-04-11',  5, 10);
INSERT INTO task_velocity VALUES (NULL, 4, '2026-04-18',  4, 10);
INSERT INTO task_velocity VALUES (NULL, 4, '2026-04-25',  6, 10);
INSERT INTO task_velocity VALUES (NULL, 4, '2026-05-02',  5, 10);

INSERT INTO task_velocity VALUES (NULL, 5, '2026-04-11',  8, 14);
INSERT INTO task_velocity VALUES (NULL, 5, '2026-04-18',  7, 14);
INSERT INTO task_velocity VALUES (NULL, 5, '2026-04-25',  9, 14);
INSERT INTO task_velocity VALUES (NULL, 5, '2026-05-02',  6, 14);

INSERT INTO task_velocity VALUES (NULL, 6, '2026-04-11', 12, 15);
INSERT INTO task_velocity VALUES (NULL, 6, '2026-04-18', 14, 15);
INSERT INTO task_velocity VALUES (NULL, 6, '2026-04-25', 13, 15);
INSERT INTO task_velocity VALUES (NULL, 6, '2026-05-02', 15, 15);

-- ── EOD Logs (last 20 working days) ──────────────────────────────────────────
-- project 1: very consistent
INSERT INTO eod_logs VALUES (NULL, 1, '2026-04-07', 1);
INSERT INTO eod_logs VALUES (NULL, 1, '2026-04-08', 1);
INSERT INTO eod_logs VALUES (NULL, 1, '2026-04-09', 1);
INSERT INTO eod_logs VALUES (NULL, 1, '2026-04-10', 1);
INSERT INTO eod_logs VALUES (NULL, 1, '2026-04-11', 1);
INSERT INTO eod_logs VALUES (NULL, 1, '2026-04-14', 1);
INSERT INTO eod_logs VALUES (NULL, 1, '2026-04-15', 0);
INSERT INTO eod_logs VALUES (NULL, 1, '2026-04-16', 1);
INSERT INTO eod_logs VALUES (NULL, 1, '2026-04-17', 1);
INSERT INTO eod_logs VALUES (NULL, 1, '2026-04-18', 1);
INSERT INTO eod_logs VALUES (NULL, 1, '2026-04-21', 1);
INSERT INTO eod_logs VALUES (NULL, 1, '2026-04-22', 1);
INSERT INTO eod_logs VALUES (NULL, 1, '2026-04-23', 1);
INSERT INTO eod_logs VALUES (NULL, 1, '2026-04-24', 1);
INSERT INTO eod_logs VALUES (NULL, 1, '2026-04-25', 1);
INSERT INTO eod_logs VALUES (NULL, 1, '2026-04-28', 1);
INSERT INTO eod_logs VALUES (NULL, 1, '2026-04-29', 1);
INSERT INTO eod_logs VALUES (NULL, 1, '2026-04-30', 0);
INSERT INTO eod_logs VALUES (NULL, 1, '2026-05-01', 1);
INSERT INTO eod_logs VALUES (NULL, 1, '2026-05-02', 1);

-- project 2: inconsistent
INSERT INTO eod_logs VALUES (NULL, 2, '2026-04-07', 1);
INSERT INTO eod_logs VALUES (NULL, 2, '2026-04-08', 0);
INSERT INTO eod_logs VALUES (NULL, 2, '2026-04-09', 0);
INSERT INTO eod_logs VALUES (NULL, 2, '2026-04-10', 1);
INSERT INTO eod_logs VALUES (NULL, 2, '2026-04-11', 0);
INSERT INTO eod_logs VALUES (NULL, 2, '2026-04-14', 1);
INSERT INTO eod_logs VALUES (NULL, 2, '2026-04-15', 0);
INSERT INTO eod_logs VALUES (NULL, 2, '2026-04-16', 0);
INSERT INTO eod_logs VALUES (NULL, 2, '2026-04-17', 1);
INSERT INTO eod_logs VALUES (NULL, 2, '2026-04-18', 0);
INSERT INTO eod_logs VALUES (NULL, 2, '2026-04-21', 0);
INSERT INTO eod_logs VALUES (NULL, 2, '2026-04-22', 1);
INSERT INTO eod_logs VALUES (NULL, 2, '2026-04-23', 0);
INSERT INTO eod_logs VALUES (NULL, 2, '2026-04-24', 0);
INSERT INTO eod_logs VALUES (NULL, 2, '2026-04-25', 1);
INSERT INTO eod_logs VALUES (NULL, 2, '2026-04-28', 0);
INSERT INTO eod_logs VALUES (NULL, 2, '2026-04-29', 1);
INSERT INTO eod_logs VALUES (NULL, 2, '2026-04-30', 0);
INSERT INTO eod_logs VALUES (NULL, 2, '2026-05-01', 0);
INSERT INTO eod_logs VALUES (NULL, 2, '2026-05-02', 1);

-- project 3: moderate
INSERT INTO eod_logs VALUES (NULL, 3, '2026-04-07', 1);
INSERT INTO eod_logs VALUES (NULL, 3, '2026-04-08', 1);
INSERT INTO eod_logs VALUES (NULL, 3, '2026-04-09', 0);
INSERT INTO eod_logs VALUES (NULL, 3, '2026-04-10', 1);
INSERT INTO eod_logs VALUES (NULL, 3, '2026-04-11', 1);
INSERT INTO eod_logs VALUES (NULL, 3, '2026-04-14', 0);
INSERT INTO eod_logs VALUES (NULL, 3, '2026-04-15', 1);
INSERT INTO eod_logs VALUES (NULL, 3, '2026-04-16', 1);
INSERT INTO eod_logs VALUES (NULL, 3, '2026-04-17', 0);
INSERT INTO eod_logs VALUES (NULL, 3, '2026-04-18', 1);
INSERT INTO eod_logs VALUES (NULL, 3, '2026-04-21', 1);
INSERT INTO eod_logs VALUES (NULL, 3, '2026-04-22', 0);
INSERT INTO eod_logs VALUES (NULL, 3, '2026-04-23', 1);
INSERT INTO eod_logs VALUES (NULL, 3, '2026-04-24', 1);
INSERT INTO eod_logs VALUES (NULL, 3, '2026-04-25', 1);
INSERT INTO eod_logs VALUES (NULL, 3, '2026-04-28', 0);
INSERT INTO eod_logs VALUES (NULL, 3, '2026-04-29', 1);
INSERT INTO eod_logs VALUES (NULL, 3, '2026-04-30', 1);
INSERT INTO eod_logs VALUES (NULL, 3, '2026-05-01', 0);
INSERT INTO eod_logs VALUES (NULL, 3, '2026-05-02', 1);

-- project 4: below average
INSERT INTO eod_logs VALUES (NULL, 4, '2026-04-07', 0);
INSERT INTO eod_logs VALUES (NULL, 4, '2026-04-08', 1);
INSERT INTO eod_logs VALUES (NULL, 4, '2026-04-09', 0);
INSERT INTO eod_logs VALUES (NULL, 4, '2026-04-10', 0);
INSERT INTO eod_logs VALUES (NULL, 4, '2026-04-11', 1);
INSERT INTO eod_logs VALUES (NULL, 4, '2026-04-14', 0);
INSERT INTO eod_logs VALUES (NULL, 4, '2026-04-15', 0);
INSERT INTO eod_logs VALUES (NULL, 4, '2026-04-16', 1);
INSERT INTO eod_logs VALUES (NULL, 4, '2026-04-17', 0);
INSERT INTO eod_logs VALUES (NULL, 4, '2026-04-18', 1);
INSERT INTO eod_logs VALUES (NULL, 4, '2026-04-21', 0);
INSERT INTO eod_logs VALUES (NULL, 4, '2026-04-22', 0);
INSERT INTO eod_logs VALUES (NULL, 4, '2026-04-23', 1);
INSERT INTO eod_logs VALUES (NULL, 4, '2026-04-24', 0);
INSERT INTO eod_logs VALUES (NULL, 4, '2026-04-25', 1);
INSERT INTO eod_logs VALUES (NULL, 4, '2026-04-28', 1);
INSERT INTO eod_logs VALUES (NULL, 4, '2026-04-29', 0);
INSERT INTO eod_logs VALUES (NULL, 4, '2026-04-30', 0);
INSERT INTO eod_logs VALUES (NULL, 4, '2026-05-01', 1);
INSERT INTO eod_logs VALUES (NULL, 4, '2026-05-02', 0);

-- project 5: moderate
INSERT INTO eod_logs VALUES (NULL, 5, '2026-04-07', 1);
INSERT INTO eod_logs VALUES (NULL, 5, '2026-04-08', 1);
INSERT INTO eod_logs VALUES (NULL, 5, '2026-04-09', 0);
INSERT INTO eod_logs VALUES (NULL, 5, '2026-04-10', 1);
INSERT INTO eod_logs VALUES (NULL, 5, '2026-04-11', 1);
INSERT INTO eod_logs VALUES (NULL, 5, '2026-04-14', 1);
INSERT INTO eod_logs VALUES (NULL, 5, '2026-04-15', 0);
INSERT INTO eod_logs VALUES (NULL, 5, '2026-04-16', 1);
INSERT INTO eod_logs VALUES (NULL, 5, '2026-04-17', 1);
INSERT INTO eod_logs VALUES (NULL, 5, '2026-04-18', 0);
INSERT INTO eod_logs VALUES (NULL, 5, '2026-04-21', 1);
INSERT INTO eod_logs VALUES (NULL, 5, '2026-04-22', 1);
INSERT INTO eod_logs VALUES (NULL, 5, '2026-04-23', 0);
INSERT INTO eod_logs VALUES (NULL, 5, '2026-04-24', 1);
INSERT INTO eod_logs VALUES (NULL, 5, '2026-04-25', 1);
INSERT INTO eod_logs VALUES (NULL, 5, '2026-04-28', 0);
INSERT INTO eod_logs VALUES (NULL, 5, '2026-04-29', 1);
INSERT INTO eod_logs VALUES (NULL, 5, '2026-04-30', 1);
INSERT INTO eod_logs VALUES (NULL, 5, '2026-05-01', 0);
INSERT INTO eod_logs VALUES (NULL, 5, '2026-05-02', 1);

-- project 6: very consistent
INSERT INTO eod_logs VALUES (NULL, 6, '2026-04-07', 1);
INSERT INTO eod_logs VALUES (NULL, 6, '2026-04-08', 1);
INSERT INTO eod_logs VALUES (NULL, 6, '2026-04-09', 1);
INSERT INTO eod_logs VALUES (NULL, 6, '2026-04-10', 1);
INSERT INTO eod_logs VALUES (NULL, 6, '2026-04-11', 1);
INSERT INTO eod_logs VALUES (NULL, 6, '2026-04-14', 1);
INSERT INTO eod_logs VALUES (NULL, 6, '2026-04-15', 1);
INSERT INTO eod_logs VALUES (NULL, 6, '2026-04-16', 1);
INSERT INTO eod_logs VALUES (NULL, 6, '2026-04-17', 0);
INSERT INTO eod_logs VALUES (NULL, 6, '2026-04-18', 1);
INSERT INTO eod_logs VALUES (NULL, 6, '2026-04-21', 1);
INSERT INTO eod_logs VALUES (NULL, 6, '2026-04-22', 1);
INSERT INTO eod_logs VALUES (NULL, 6, '2026-04-23', 1);
INSERT INTO eod_logs VALUES (NULL, 6, '2026-04-24', 1);
INSERT INTO eod_logs VALUES (NULL, 6, '2026-04-25', 1);
INSERT INTO eod_logs VALUES (NULL, 6, '2026-04-28', 1);
INSERT INTO eod_logs VALUES (NULL, 6, '2026-04-29', 1);
INSERT INTO eod_logs VALUES (NULL, 6, '2026-04-30', 1);
INSERT INTO eod_logs VALUES (NULL, 6, '2026-05-01', 1);
INSERT INTO eod_logs VALUES (NULL, 6, '2026-05-02', 1);
