-- ============================================================
-- ERP DATABASE v3
-- Real workflow:
--   - Person submits EOD every working day (per person, per day)
--   - Task is assigned once, stays "in_progress" until leader marks done
--   - Task appears in daily logs until completed
--   - Leader then assigns next task
-- ============================================================

-- ── 1. PROJECTS ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS projects (
    id          INTEGER PRIMARY KEY,
    name        TEXT NOT NULL,
    deadline    DATE,
    created_at  DATE
);

-- ── 2. MEMBERS ──────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS members (
    id          INTEGER PRIMARY KEY,
    project_id  INTEGER REFERENCES projects(id),
    name        TEXT NOT NULL,
    role        TEXT DEFAULT 'member'   -- 'leader' | 'member'
);

-- ── 3. TASKS ────────────────────────────────────────────────
-- One row per task. Assigned once by leader.
-- status: 'in_progress' until leader marks 'done'
-- Leader assigns next task only after marking previous done.
CREATE TABLE IF NOT EXISTS tasks (
    id              INTEGER PRIMARY KEY,
    project_id      INTEGER REFERENCES projects(id),
    assigned_to     INTEGER REFERENCES members(id),
    title           TEXT NOT NULL,
    status          TEXT DEFAULT 'in_progress',  -- 'in_progress' | 'done'
    assigned_date   DATE,       -- when leader gave this task
    completed_date  DATE        -- when leader marked it done (NULL until then)
);

-- ── 4. EOD LOGS ─────────────────────────────────────────────
-- Person submits EOD every working day.
-- Each EOD references which task they worked on that day
-- and what progress they made (their note).
CREATE TABLE IF NOT EXISTS eod_logs (
    id          INTEGER PRIMARY KEY,
    project_id  INTEGER REFERENCES projects(id),
    member_id   INTEGER REFERENCES members(id),
    task_id     INTEGER REFERENCES tasks(id),   -- which task they worked on
    log_date    DATE,
    submitted   INTEGER DEFAULT 0,              -- 1=submitted, 0=missed
    note        TEXT                            -- "completed X, blocked on Y"
);

-- ============================================================
-- SEED DATA
-- ============================================================

-- ── Projects ─────────────────────────────────────────────────
INSERT INTO projects VALUES (1, 'Data Migration',        '2026-05-30', '2026-01-10');
INSERT INTO projects VALUES (2, 'API Refactoring',       '2026-06-15', '2026-02-01');
INSERT INTO projects VALUES (3, 'Auth Service Overhaul', '2026-07-30', '2026-02-15');

-- ── Members ──────────────────────────────────────────────────
-- Project 1: Data Migration
INSERT INTO members VALUES (1,  1, 'Ravi',    'leader');
INSERT INTO members VALUES (2,  1, 'Alice',   'member');
INSERT INTO members VALUES (3,  1, 'Bob',     'member');
INSERT INTO members VALUES (4,  1, 'Carol',   'member');

-- Project 2: API Refactoring
INSERT INTO members VALUES (5,  2, 'Priya',   'leader');
INSERT INTO members VALUES (6,  2, 'David',   'member');
INSERT INTO members VALUES (7,  2, 'Eva',     'member');

-- Project 3: Auth Service Overhaul
INSERT INTO members VALUES (8,  3, 'Arjun',   'leader');
INSERT INTO members VALUES (9,  3, 'Frank',   'member');
INSERT INTO members VALUES (10, 3, 'Grace',   'member');

-- ============================================================
-- PROJECT 1: Data Migration
-- Ravi is leader. Alice, Bob, Carol are members.
-- Each member gets a task, works on it 2-4 days, leader marks done, gives next.
-- ============================================================

-- Alice: Task 1 → assigned Apr 7, done Apr 9. Task 2 → assigned Apr 10, done Apr 14. Task 3 → assigned Apr 15, still in_progress
INSERT INTO tasks VALUES (1,  1,2, 'Map source schema tables',      'done',        '2026-04-07','2026-04-09');
INSERT INTO tasks VALUES (2,  1,2, 'Write schema mapping doc',       'done',        '2026-04-10','2026-04-14');
INSERT INTO tasks VALUES (3,  1,2, 'Validate column data types',     'in_progress', '2026-04-15', NULL);

-- Bob: Task 1 → assigned Apr 7, done Apr 11. Task 2 → assigned Apr 14, done Apr 17. Task 3 → assigned Apr 18, still in_progress
INSERT INTO tasks VALUES (4,  1,3, 'Extract source DB dump',         'done',        '2026-04-07','2026-04-11');
INSERT INTO tasks VALUES (5,  1,3, 'Clean null and duplicate rows',  'done',        '2026-04-14','2026-04-17');
INSERT INTO tasks VALUES (6,  1,3, 'Build ETL pipeline step 1',      'in_progress', '2026-04-18', NULL);

-- Carol: Task 1 → assigned Apr 7, done Apr 10. Task 2 → assigned Apr 11, done Apr 16. Task 3 → assigned Apr 17, still in_progress
INSERT INTO tasks VALUES (7,  1,4, 'Set up staging environment',     'done',        '2026-04-07','2026-04-10');
INSERT INTO tasks VALUES (8,  1,4, 'Load sample data to staging',    'done',        '2026-04-11','2026-04-16');
INSERT INTO tasks VALUES (9,  1,4, 'Run data integrity checks',      'in_progress', '2026-04-17', NULL);

-- ── EOD Logs: Project 1 ──────────────────────────────────────
-- Alice EODs (task_id changes when new task assigned)
-- Task 1 (id=1): Apr 7-9
INSERT INTO eod_logs VALUES (NULL,1,2,1,'2026-04-07',1,'Mapped 12 source tables, identified 3 with no PK');
INSERT INTO eod_logs VALUES (NULL,1,2,1,'2026-04-08',1,'Mapped remaining 8 tables, flagged 2 type mismatches');
INSERT INTO eod_logs VALUES (NULL,1,2,1,'2026-04-09',1,'Completed mapping doc draft, sent to Ravi for review');
-- Task 2 (id=2): Apr 10-14
INSERT INTO eod_logs VALUES (NULL,1,2,2,'2026-04-10',1,'Started schema mapping doc, completed sections 1-3');
INSERT INTO eod_logs VALUES (NULL,1,2,2,'2026-04-11',1,'Completed sections 4-6, added transformation rules');
INSERT INTO eod_logs VALUES (NULL,1,2,2,'2026-04-14',1,'Finalised doc, added edge cases and submitted');
-- Task 3 (id=3): Apr 15 onwards (in_progress)
INSERT INTO eod_logs VALUES (NULL,1,2,3,'2026-04-15',1,'Began column type validation, 30% done');
INSERT INTO eod_logs VALUES (NULL,1,2,3,'2026-04-16',1,'Validated 60% columns, found varchar overflow in orders table');
INSERT INTO eod_logs VALUES (NULL,1,2,3,'2026-04-17',1,'Fixed overflow issue, validation at 80%');
INSERT INTO eod_logs VALUES (NULL,1,2,3,'2026-04-18',1,'Validation 95%, writing summary report');
INSERT INTO eod_logs VALUES (NULL,1,2,3,'2026-04-21',0, NULL);  -- missed
INSERT INTO eod_logs VALUES (NULL,1,2,3,'2026-04-22',1,'Back, completed summary report');
INSERT INTO eod_logs VALUES (NULL,1,2,3,'2026-04-23',1,'Addressed Ravis review comments');
INSERT INTO eod_logs VALUES (NULL,1,2,3,'2026-04-24',1,'Pending final sign-off from Ravi');
INSERT INTO eod_logs VALUES (NULL,1,2,3,'2026-04-25',1,'Still awaiting sign-off, started prep for next task');
INSERT INTO eod_logs VALUES (NULL,1,2,3,'2026-04-28',1,'Validation task still open, followed up with Ravi');
INSERT INTO eod_logs VALUES (NULL,1,2,3,'2026-04-29',1,'Got partial feedback, incorporated changes');
INSERT INTO eod_logs VALUES (NULL,1,2,3,'2026-04-30',1,'Waiting for final approval');
INSERT INTO eod_logs VALUES (NULL,1,2,3,'2026-05-01',1,'Ravi to review today');
INSERT INTO eod_logs VALUES (NULL,1,2,3,'2026-05-02',1,'Task still in review, no update yet');

-- Bob EODs
-- Task 4 (id=4): Apr 7-11
INSERT INTO eod_logs VALUES (NULL,1,3,4,'2026-04-07',1,'Set up DB connection, started extraction script');
INSERT INTO eod_logs VALUES (NULL,1,3,4,'2026-04-08',1,'Extraction script 60% done, handling large tables');
INSERT INTO eod_logs VALUES (NULL,1,3,4,'2026-04-09',1,'Script complete, ran first full dump - 2GB file');
INSERT INTO eod_logs VALUES (NULL,1,3,4,'2026-04-10',1,'Verified dump integrity, fixed encoding issue');
INSERT INTO eod_logs VALUES (NULL,1,3,4,'2026-04-11',1,'Dump validated and handed to Ravi, task done');
-- Task 5 (id=5): Apr 14-17
INSERT INTO eod_logs VALUES (NULL,1,3,5,'2026-04-14',1,'Cleaned nulls in customers table - 340 rows fixed');
INSERT INTO eod_logs VALUES (NULL,1,3,5,'2026-04-15',1,'Cleaned orders table, removed 120 duplicate rows');
INSERT INTO eod_logs VALUES (NULL,1,3,5,'2026-04-16',1,'Cleaned products table, fixed category codes');
INSERT INTO eod_logs VALUES (NULL,1,3,5,'2026-04-17',1,'Final cleaning pass done, summary shared');
-- Task 6 (id=6): Apr 18 onwards (in_progress)
INSERT INTO eod_logs VALUES (NULL,1,3,6,'2026-04-18',1,'Started ETL pipeline design, setting up Airflow DAG');
INSERT INTO eod_logs VALUES (NULL,1,3,6,'2026-04-21',1,'DAG skeleton ready, writing extract operators');
INSERT INTO eod_logs VALUES (NULL,1,3,6,'2026-04-22',1,'Extract operators done, started transform logic');
INSERT INTO eod_logs VALUES (NULL,1,3,6,'2026-04-23',1,'Transform 50% complete');
INSERT INTO eod_logs VALUES (NULL,1,3,6,'2026-04-24',0, NULL);  -- missed
INSERT INTO eod_logs VALUES (NULL,1,3,6,'2026-04-25',1,'Transform logic complete, testing locally');
INSERT INTO eod_logs VALUES (NULL,1,3,6,'2026-04-28',1,'Local tests passing, deploying to staging');
INSERT INTO eod_logs VALUES (NULL,1,3,6,'2026-04-29',1,'Staging run failed - connection timeout, debugging');
INSERT INTO eod_logs VALUES (NULL,1,3,6,'2026-04-30',1,'Fixed timeout, staging run 50% complete');
INSERT INTO eod_logs VALUES (NULL,1,3,6,'2026-05-01',1,'Staging run complete, reviewing output');
INSERT INTO eod_logs VALUES (NULL,1,3,6,'2026-05-02',1,'Found 2 transform bugs, fixing');

-- Carol EODs
-- Task 7 (id=7): Apr 7-10
INSERT INTO eod_logs VALUES (NULL,1,4,7,'2026-04-07',1,'Provisioned staging server, installed Postgres 15');
INSERT INTO eod_logs VALUES (NULL,1,4,7,'2026-04-08',1,'Configured DB params, set up user roles');
INSERT INTO eod_logs VALUES (NULL,1,4,7,'2026-04-09',1,'Firewall rules done, ran connectivity tests');
INSERT INTO eod_logs VALUES (NULL,1,4,7,'2026-04-10',1,'Staging env ready, shared access creds with team');
-- Task 8 (id=8): Apr 11-16
INSERT INTO eod_logs VALUES (NULL,1,4,8,'2026-04-11',1,'Loaded 10% sample data, checking table structure');
INSERT INTO eod_logs VALUES (NULL,1,4,8,'2026-04-14',1,'Loaded 40% data, minor schema mismatch fixed');
INSERT INTO eod_logs VALUES (NULL,1,4,8,'2026-04-15',1,'Loaded 70% data successfully');
INSERT INTO eod_logs VALUES (NULL,1,4,8,'2026-04-16',1,'Full load complete, all 20 tables loaded');
-- Task 9 (id=9): Apr 17 onwards (in_progress)
INSERT INTO eod_logs VALUES (NULL,1,4,9,'2026-04-17',1,'Started integrity checks - row count comparison');
INSERT INTO eod_logs VALUES (NULL,1,4,9,'2026-04-18',1,'Row counts match for 15/20 tables');
INSERT INTO eod_logs VALUES (NULL,1,4,9,'2026-04-21',1,'Investigating 5 tables with count mismatch');
INSERT INTO eod_logs VALUES (NULL,1,4,9,'2026-04-22',1,'Found missing foreign key cascades causing mismatch');
INSERT INTO eod_logs VALUES (NULL,1,4,9,'2026-04-23',1,'Fixing FK cascade issues');
INSERT INTO eod_logs VALUES (NULL,1,4,9,'2026-04-24',1,'Fixes applied, re-running checks');
INSERT INTO eod_logs VALUES (NULL,1,4,9,'2026-04-25',0, NULL);  -- missed
INSERT INTO eod_logs VALUES (NULL,1,4,9,'2026-04-28',1,'All row counts now match, starting checksum validation');
INSERT INTO eod_logs VALUES (NULL,1,4,9,'2026-04-29',1,'Checksum 70% done');
INSERT INTO eod_logs VALUES (NULL,1,4,9,'2026-04-30',1,'Checksum complete, 2 tables have data drift');
INSERT INTO eod_logs VALUES (NULL,1,4,9,'2026-05-01',1,'Investigating data drift in orders and logs tables');
INSERT INTO eod_logs VALUES (NULL,1,4,9,'2026-05-02',1,'Draft report written, sharing with Ravi tomorrow');

-- ============================================================
-- PROJECT 2: API Refactoring
-- Priya is leader. David, Eva are members.
-- Inconsistent EOD team
-- ============================================================

-- David: Task 1 → Apr 7, done Apr 11. Task 2 → Apr 14, still in_progress (slow)
INSERT INTO tasks VALUES (10, 2,6, 'Audit all existing API endpoints',   'done',        '2026-04-07','2026-04-11');
INSERT INTO tasks VALUES (11, 2,6, 'Document request/response schemas',  'in_progress', '2026-04-14', NULL);

-- Eva: Task 1 → Apr 7, done Apr 13. Task 2 → Apr 14, still in_progress
INSERT INTO tasks VALUES (12, 2,7, 'Identify deprecated endpoints',      'done',        '2026-04-07','2026-04-13');
INSERT INTO tasks VALUES (13, 2,7, 'Design new contract for auth API',   'in_progress', '2026-04-14', NULL);

-- David EODs (inconsistent)
INSERT INTO eod_logs VALUES (NULL,2,6,10,'2026-04-07',1,'Listed all 47 endpoints from codebase');
INSERT INTO eod_logs VALUES (NULL,2,6,10,'2026-04-08',0, NULL);
INSERT INTO eod_logs VALUES (NULL,2,6,10,'2026-04-09',1,'Audited 20 endpoints for auth patterns');
INSERT INTO eod_logs VALUES (NULL,2,6,10,'2026-04-10',0, NULL);
INSERT INTO eod_logs VALUES (NULL,2,6,10,'2026-04-11',1,'Audit complete, categorised all endpoints');
INSERT INTO eod_logs VALUES (NULL,2,6,11,'2026-04-14',1,'Started schema documentation');
INSERT INTO eod_logs VALUES (NULL,2,6,11,'2026-04-15',0, NULL);
INSERT INTO eod_logs VALUES (NULL,2,6,11,'2026-04-16',0, NULL);
INSERT INTO eod_logs VALUES (NULL,2,6,11,'2026-04-17',1,'Documented 10 schemas');
INSERT INTO eod_logs VALUES (NULL,2,6,11,'2026-04-18',0, NULL);
INSERT INTO eod_logs VALUES (NULL,2,6,11,'2026-04-21',1,'Documented 5 more schemas');
INSERT INTO eod_logs VALUES (NULL,2,6,11,'2026-04-22',0, NULL);
INSERT INTO eod_logs VALUES (NULL,2,6,11,'2026-04-23',0, NULL);
INSERT INTO eod_logs VALUES (NULL,2,6,11,'2026-04-24',1,'Slow progress - 18/47 schemas done');
INSERT INTO eod_logs VALUES (NULL,2,6,11,'2026-04-25',0, NULL);
INSERT INTO eod_logs VALUES (NULL,2,6,11,'2026-04-28',1,'Resumed, 25/47 done');
INSERT INTO eod_logs VALUES (NULL,2,6,11,'2026-04-29',0, NULL);
INSERT INTO eod_logs VALUES (NULL,2,6,11,'2026-04-30',1,'28/47 schemas documented');
INSERT INTO eod_logs VALUES (NULL,2,6,11,'2026-05-01',0, NULL);
INSERT INTO eod_logs VALUES (NULL,2,6,11,'2026-05-02',1,'30/47 done, still in_progress');

-- Eva EODs (inconsistent)
INSERT INTO eod_logs VALUES (NULL,2,7,12,'2026-04-07',1,'Scanned codebase, found 47 endpoints');
INSERT INTO eod_logs VALUES (NULL,2,7,12,'2026-04-08',1,'Tagged 12 endpoints as deprecated');
INSERT INTO eod_logs VALUES (NULL,2,7,12,'2026-04-09',0, NULL);
INSERT INTO eod_logs VALUES (NULL,2,7,12,'2026-04-10',1,'Tagged 8 more, checking usage logs');
INSERT INTO eod_logs VALUES (NULL,2,7,12,'2026-04-11',0, NULL);
INSERT INTO eod_logs VALUES (NULL,2,7,12,'2026-04-12',0, NULL);
INSERT INTO eod_logs VALUES (NULL,2,7,12,'2026-04-13',1,'Finalised deprecated list - 23 endpoints');
INSERT INTO eod_logs VALUES (NULL,2,7,13,'2026-04-14',1,'Started auth API contract design');
INSERT INTO eod_logs VALUES (NULL,2,7,13,'2026-04-15',0, NULL);
INSERT INTO eod_logs VALUES (NULL,2,7,13,'2026-04-16',1,'Drafted login and token endpoints');
INSERT INTO eod_logs VALUES (NULL,2,7,13,'2026-04-17',0, NULL);
INSERT INTO eod_logs VALUES (NULL,2,7,13,'2026-04-18',1,'Drafted refresh and logout endpoints');
INSERT INTO eod_logs VALUES (NULL,2,7,13,'2026-04-21',0, NULL);
INSERT INTO eod_logs VALUES (NULL,2,7,13,'2026-04-22',1,'Review feedback from Priya incorporated');
INSERT INTO eod_logs VALUES (NULL,2,7,13,'2026-04-23',0, NULL);
INSERT INTO eod_logs VALUES (NULL,2,7,13,'2026-04-24',0, NULL);
INSERT INTO eod_logs VALUES (NULL,2,7,13,'2026-04-25',1,'Contract 70% complete');
INSERT INTO eod_logs VALUES (NULL,2,7,13,'2026-04-28',0, NULL);
INSERT INTO eod_logs VALUES (NULL,2,7,13,'2026-04-29',1,'Added error response schemas');
INSERT INTO eod_logs VALUES (NULL,2,7,13,'2026-04-30',0, NULL);
INSERT INTO eod_logs VALUES (NULL,2,7,13,'2026-05-01',1,'Contract 85% done');
INSERT INTO eod_logs VALUES (NULL,2,7,13,'2026-05-02',0, NULL);

-- ============================================================
-- PROJECT 3: Auth Service Overhaul
-- Arjun is leader. Frank, Grace are members.
-- Moderate consistency
-- ============================================================

-- Frank: Task 1 → Apr 7, done Apr 10. Task 2 → Apr 11, done Apr 17. Task 3 → Apr 18, in_progress
INSERT INTO tasks VALUES (14, 3,9,  'Gather auth requirements doc',      'done',        '2026-04-07','2026-04-10');
INSERT INTO tasks VALUES (15, 3,9,  'Set up OAuth2 provider (Keycloak)', 'done',        '2026-04-11','2026-04-17');
INSERT INTO tasks VALUES (16, 3,9,  'Integrate OAuth2 with backend',     'in_progress', '2026-04-18', NULL);

-- Grace: Task 1 → Apr 7, done Apr 13. Task 2 → Apr 14, done Apr 21. Task 3 → Apr 22, in_progress
INSERT INTO tasks VALUES (17, 3,10, 'Map current session logic',         'done',        '2026-04-07','2026-04-13');
INSERT INTO tasks VALUES (18, 3,10, 'Design MFA flow wireframes',        'done',        '2026-04-14','2026-04-21');
INSERT INTO tasks VALUES (19, 3,10, 'Implement MFA - TOTP setup',        'in_progress', '2026-04-22', NULL);

-- Frank EODs
INSERT INTO eod_logs VALUES (NULL,3,9,14,'2026-04-07',1,'Interviewed stakeholders, drafted req outline');
INSERT INTO eod_logs VALUES (NULL,3,9,14,'2026-04-08',1,'Completed requirements doc v1');
INSERT INTO eod_logs VALUES (NULL,3,9,14,'2026-04-09',0, NULL);
INSERT INTO eod_logs VALUES (NULL,3,9,14,'2026-04-10',1,'Incorporated Arjun feedback, doc finalised');
INSERT INTO eod_logs VALUES (NULL,3,9,15,'2026-04-11',1,'Set up Keycloak instance on dev server');
INSERT INTO eod_logs VALUES (NULL,3,9,15,'2026-04-13',1,'Configured realm and client settings');
INSERT INTO eod_logs VALUES (NULL,3,9,15,'2026-04-14',1,'Tested login flow with test user');
INSERT INTO eod_logs VALUES (NULL,3,9,15,'2026-04-15',0, NULL);
INSERT INTO eod_logs VALUES (NULL,3,9,15,'2026-04-16',1,'Fixed redirect URI issues');
INSERT INTO eod_logs VALUES (NULL,3,9,15,'2026-04-17',1,'Keycloak fully configured, handover to Arjun');
INSERT INTO eod_logs VALUES (NULL,3,9,16,'2026-04-18',1,'Started backend OAuth2 integration');
INSERT INTO eod_logs VALUES (NULL,3,9,16,'2026-04-21',1,'Login endpoint integrated with Keycloak');
INSERT INTO eod_logs VALUES (NULL,3,9,16,'2026-04-22',0, NULL);
INSERT INTO eod_logs VALUES (NULL,3,9,16,'2026-04-23',1,'Token validation middleware written');
INSERT INTO eod_logs VALUES (NULL,3,9,16,'2026-04-24',1,'Refresh token flow done');
INSERT INTO eod_logs VALUES (NULL,3,9,16,'2026-04-25',1,'Integration tests written - 8/12 passing');
INSERT INTO eod_logs VALUES (NULL,3,9,16,'2026-04-28',0, NULL);
INSERT INTO eod_logs VALUES (NULL,3,9,16,'2026-04-29',1,'10/12 tests passing, fixing last 2');
INSERT INTO eod_logs VALUES (NULL,3,9,16,'2026-04-30',1,'All tests passing, awaiting Arjun review');
INSERT INTO eod_logs VALUES (NULL,3,9,16,'2026-05-01',1,'Arjun review in progress');
INSERT INTO eod_logs VALUES (NULL,3,9,16,'2026-05-02',1,'Addressed review comments, pending final check');

-- Grace EODs
INSERT INTO eod_logs VALUES (NULL,3,10,17,'2026-04-07',1,'Documented all current session creation flows');
INSERT INTO eod_logs VALUES (NULL,3,10,17,'2026-04-08',1,'Mapped session invalidation and timeout logic');
INSERT INTO eod_logs VALUES (NULL,3,10,17,'2026-04-09',1,'Identified 4 gaps in current session handling');
INSERT INTO eod_logs VALUES (NULL,3,10,17,'2026-04-10',0, NULL);
INSERT INTO eod_logs VALUES (NULL,3,10,17,'2026-04-11',1,'Wrote gap analysis document');
INSERT INTO eod_logs VALUES (NULL,3,10,17,'2026-04-13',1,'Session mapping finalised, shared with Arjun');
INSERT INTO eod_logs VALUES (NULL,3,10,18,'2026-04-14',1,'Started MFA flow wireframes in Figma');
INSERT INTO eod_logs VALUES (NULL,3,10,18,'2026-04-15',1,'Completed setup screen wireframes');
INSERT INTO eod_logs VALUES (NULL,3,10,18,'2026-04-16',0, NULL);
INSERT INTO eod_logs VALUES (NULL,3,10,18,'2026-04-17',1,'Completed verification screen wireframes');
INSERT INTO eod_logs VALUES (NULL,3,10,18,'2026-04-18',1,'Completed recovery flow wireframes');
INSERT INTO eod_logs VALUES (NULL,3,10,18,'2026-04-21',1,'Arjun review done, wireframes finalised');
INSERT INTO eod_logs VALUES (NULL,3,10,19,'2026-04-22',1,'Set up speakeasy TOTP library');
INSERT INTO eod_logs VALUES (NULL,3,10,19,'2026-04-23',1,'QR code generation for TOTP setup working');
INSERT INTO eod_logs VALUES (NULL,3,10,19,'2026-04-24',0, NULL);
INSERT INTO eod_logs VALUES (NULL,3,10,19,'2026-04-25',1,'TOTP verification endpoint done');
INSERT INTO eod_logs VALUES (NULL,3,10,19,'2026-04-28',1,'Backup code generation implemented');
INSERT INTO eod_logs VALUES (NULL,3,10,19,'2026-04-29',0, NULL);
INSERT INTO eod_logs VALUES (NULL,3,10,19,'2026-04-30',1,'Testing TOTP with authenticator app');
INSERT INTO eod_logs VALUES (NULL,3,10,19,'2026-05-01',1,'Found edge case on clock skew, fixing');
INSERT INTO eod_logs VALUES (NULL,3,10,19,'2026-05-02',1,'Clock skew handled, 90% done');