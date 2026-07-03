-- ============================================================
-- Student Personalized Timetable Management System
-- Database Schema (MySQL)
-- ============================================================

CREATE DATABASE IF NOT EXISTS timetable_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE timetable_db;

-- ============================================================
-- MODULE 1: User Authentication
-- ============================================================

CREATE TABLE roles (
  role_id     INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  role_name   ENUM('student','lecturer','admin') NOT NULL UNIQUE,
  description VARCHAR(255)
);

INSERT INTO roles (role_name, description) VALUES
  ('student',  'Enrolled student who views personalized timetables'),
  ('lecturer', 'Academic staff who deliver courses'),
  ('admin',    'Timetable administrator with full management access');

CREATE TABLE users (
  user_id        INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  role_id        INT UNSIGNED NOT NULL,
  full_name      VARCHAR(120) NOT NULL,
  email          VARCHAR(150) NOT NULL UNIQUE,
  password_hash  VARCHAR(255) NOT NULL,
  phone          VARCHAR(20),
  is_active      TINYINT(1) NOT NULL DEFAULT 1,
  created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_users_role FOREIGN KEY (role_id) REFERENCES roles(role_id)
);

CREATE INDEX idx_users_email  ON users(email);
CREATE INDEX idx_users_role   ON users(role_id);

-- ============================================================
-- MODULE 2: Academic Data Management
-- ============================================================

CREATE TABLE departments (
  dept_id    INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  dept_name  VARCHAR(120) NOT NULL UNIQUE,
  code       VARCHAR(10) NOT NULL UNIQUE
);

CREATE TABLE programs (
  program_id   INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  dept_id      INT UNSIGNED NOT NULL,
  program_name VARCHAR(150) NOT NULL,
  code         VARCHAR(20) NOT NULL UNIQUE,
  duration_yrs TINYINT UNSIGNED NOT NULL DEFAULT 3,
  CONSTRAINT fk_programs_dept FOREIGN KEY (dept_id) REFERENCES departments(dept_id)
);

CREATE TABLE courses (
  course_id    INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  dept_id      INT UNSIGNED NOT NULL,
  course_name  VARCHAR(150) NOT NULL,
  course_code  VARCHAR(20)  NOT NULL UNIQUE,
  credit_hours TINYINT UNSIGNED NOT NULL DEFAULT 3,
  semester     TINYINT UNSIGNED NOT NULL COMMENT '1=Sem1, 2=Sem2',
  year_level   TINYINT UNSIGNED NOT NULL COMMENT '1=Year1 … 4=Year4',
  CONSTRAINT fk_courses_dept FOREIGN KEY (dept_id) REFERENCES departments(dept_id)
);

CREATE TABLE student_profiles (
  student_id    INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id       INT UNSIGNED NOT NULL UNIQUE,
  program_id    INT UNSIGNED NOT NULL,
  reg_number    VARCHAR(30) NOT NULL UNIQUE,
  year_level    TINYINT UNSIGNED NOT NULL DEFAULT 1,
  semester      TINYINT UNSIGNED NOT NULL DEFAULT 1,
  enrollment_dt DATE NOT NULL,
  CONSTRAINT fk_sp_user    FOREIGN KEY (user_id)    REFERENCES users(user_id),
  CONSTRAINT fk_sp_program FOREIGN KEY (program_id) REFERENCES programs(program_id)
);

CREATE TABLE lecturer_profiles (
  lecturer_id  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id      INT UNSIGNED NOT NULL UNIQUE,
  dept_id      INT UNSIGNED NOT NULL,
  staff_number VARCHAR(30) NOT NULL UNIQUE,
  title        VARCHAR(30) DEFAULT 'Mr.',
  CONSTRAINT fk_lp_user FOREIGN KEY (user_id) REFERENCES users(user_id),
  CONSTRAINT fk_lp_dept FOREIGN KEY (dept_id) REFERENCES departments(dept_id)
);

-- Which lecturer teaches which course
CREATE TABLE course_assignments (
  assignment_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  course_id     INT UNSIGNED NOT NULL,
  lecturer_id   INT UNSIGNED NOT NULL,
  academic_year VARCHAR(9) NOT NULL COMMENT 'e.g. 2024/2025',
  semester      TINYINT UNSIGNED NOT NULL,
  UNIQUE KEY uq_ca (course_id, lecturer_id, academic_year, semester),
  CONSTRAINT fk_ca_course   FOREIGN KEY (course_id)   REFERENCES courses(course_id),
  CONSTRAINT fk_ca_lecturer FOREIGN KEY (lecturer_id) REFERENCES lecturer_profiles(lecturer_id)
);

-- Which courses a student is registered for
CREATE TABLE student_course_registrations (
  registration_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  student_id      INT UNSIGNED NOT NULL,
  course_id       INT UNSIGNED NOT NULL,
  academic_year   VARCHAR(9) NOT NULL,
  semester        TINYINT UNSIGNED NOT NULL,
  registered_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_scr (student_id, course_id, academic_year, semester),
  CONSTRAINT fk_scr_student FOREIGN KEY (student_id) REFERENCES student_profiles(student_id),
  CONSTRAINT fk_scr_course  FOREIGN KEY (course_id)  REFERENCES courses(course_id)
);

CREATE TABLE classrooms (
  room_id      INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  room_name    VARCHAR(80) NOT NULL UNIQUE,
  building     VARCHAR(80),
  capacity     SMALLINT UNSIGNED NOT NULL DEFAULT 30,
  room_type    ENUM('lecture','lab','seminar','auditorium') NOT NULL DEFAULT 'lecture',
  is_available TINYINT(1) NOT NULL DEFAULT 1
);

-- ============================================================
-- MODULE 3: Timetable Generation
-- ============================================================

CREATE TABLE time_slots (
  slot_id     INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  day_of_week ENUM('Monday','Tuesday','Wednesday','Thursday','Friday','Saturday') NOT NULL,
  start_time  TIME NOT NULL,
  end_time    TIME NOT NULL,
  slot_label  VARCHAR(30) COMMENT 'e.g. Period 1, Morning 1',
  UNIQUE KEY uq_ts (day_of_week, start_time, end_time)
);

-- Seed standard slots Mon-Fri 08:00-17:00 in 2-hr blocks
INSERT INTO time_slots (day_of_week, start_time, end_time, slot_label) VALUES
  ('Monday','08:00','10:00','Period 1'),('Monday','10:00','12:00','Period 2'),
  ('Monday','13:00','15:00','Period 3'),('Monday','15:00','17:00','Period 4'),
  ('Tuesday','08:00','10:00','Period 1'),('Tuesday','10:00','12:00','Period 2'),
  ('Tuesday','13:00','15:00','Period 3'),('Tuesday','15:00','17:00','Period 4'),
  ('Wednesday','08:00','10:00','Period 1'),('Wednesday','10:00','12:00','Period 2'),
  ('Wednesday','13:00','15:00','Period 3'),('Wednesday','15:00','17:00','Period 4'),
  ('Thursday','08:00','10:00','Period 1'),('Thursday','10:00','12:00','Period 2'),
  ('Thursday','13:00','15:00','Period 3'),('Thursday','15:00','17:00','Period 4'),
  ('Friday','08:00','10:00','Period 1'),('Friday','10:00','12:00','Period 2'),
  ('Friday','13:00','15:00','Period 3'),('Friday','15:00','17:00','Period 4');

CREATE TABLE timetable_entries (
  entry_id      INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  assignment_id INT UNSIGNED NOT NULL COMMENT 'course+lecturer pairing',
  room_id       INT UNSIGNED NOT NULL,
  slot_id       INT UNSIGNED NOT NULL,
  academic_year VARCHAR(9) NOT NULL,
  semester      TINYINT UNSIGNED NOT NULL,
  entry_type    ENUM('lecture','lab','tutorial') NOT NULL DEFAULT 'lecture',
  created_by    INT UNSIGNED NOT NULL COMMENT 'admin user_id',
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_te_assignment FOREIGN KEY (assignment_id) REFERENCES course_assignments(assignment_id),
  CONSTRAINT fk_te_room       FOREIGN KEY (room_id)       REFERENCES classrooms(room_id),
  CONSTRAINT fk_te_slot       FOREIGN KEY (slot_id)       REFERENCES time_slots(slot_id),
  CONSTRAINT fk_te_creator    FOREIGN KEY (created_by)    REFERENCES users(user_id)
);

-- ============================================================
-- MODULE 4: Conflict Detection
-- ============================================================

-- Unique constraints that enforce no double-booking at DB level
ALTER TABLE timetable_entries
  ADD UNIQUE KEY uq_room_slot_yr_sem   (room_id,       slot_id, academic_year, semester),
  ADD UNIQUE KEY uq_lecturer_slot_yr   (assignment_id, slot_id, academic_year, semester);

CREATE TABLE scheduling_conflicts (
  conflict_id     INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  conflict_type   ENUM('room_clash','lecturer_clash','student_clash') NOT NULL,
  entry_id_a      INT UNSIGNED NOT NULL,
  entry_id_b      INT UNSIGNED NOT NULL,
  detected_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  resolved        TINYINT(1) NOT NULL DEFAULT 0,
  resolved_at     DATETIME,
  resolved_by     INT UNSIGNED,
  resolution_note TEXT,
  CONSTRAINT fk_sc_entry_a   FOREIGN KEY (entry_id_a)   REFERENCES timetable_entries(entry_id),
  CONSTRAINT fk_sc_entry_b   FOREIGN KEY (entry_id_b)   REFERENCES timetable_entries(entry_id),
  CONSTRAINT fk_sc_resolver  FOREIGN KEY (resolved_by)  REFERENCES users(user_id)
);

-- View: detect student-level clashes (same student, same slot, different courses)
CREATE OR REPLACE VIEW v_student_clashes AS
SELECT
  scr1.student_id,
  te1.entry_id  AS entry_a,
  te2.entry_id  AS entry_b,
  ts.day_of_week,
  ts.start_time,
  ts.end_time
FROM student_course_registrations scr1
JOIN student_course_registrations scr2
  ON  scr1.student_id   = scr2.student_id
  AND scr1.academic_year = scr2.academic_year
  AND scr1.semester      = scr2.semester
  AND scr1.course_id    <> scr2.course_id
JOIN course_assignments ca1 ON ca1.course_id = scr1.course_id
JOIN course_assignments ca2 ON ca2.course_id = scr2.course_id
JOIN timetable_entries  te1 ON te1.assignment_id = ca1.assignment_id
JOIN timetable_entries  te2 ON te2.assignment_id = ca2.assignment_id
  AND te1.slot_id = te2.slot_id
  AND te1.entry_id < te2.entry_id   -- avoid duplicate pairs
JOIN time_slots ts ON ts.slot_id = te1.slot_id;

-- ============================================================
-- MODULE 5: Co-Curricular Recommendation
-- ============================================================

CREATE TABLE cocurricular_activities (
  activity_id   INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name          VARCHAR(120) NOT NULL,
  category      ENUM('sport','club','mentorship','arts','volunteer','other') NOT NULL,
  description   TEXT,
  venue         VARCHAR(120),
  day_of_week   ENUM('Monday','Tuesday','Wednesday','Thursday','Friday','Saturday') NOT NULL,
  start_time    TIME NOT NULL,
  end_time      TIME NOT NULL,
  max_members   SMALLINT UNSIGNED,
  is_active     TINYINT(1) NOT NULL DEFAULT 1
);

CREATE TABLE activity_enrollments (
  enrollment_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  student_id    INT UNSIGNED NOT NULL,
  activity_id   INT UNSIGNED NOT NULL,
  enrolled_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  status        ENUM('active','withdrawn') NOT NULL DEFAULT 'active',
  UNIQUE KEY uq_ae (student_id, activity_id),
  CONSTRAINT fk_ae_student  FOREIGN KEY (student_id)  REFERENCES student_profiles(student_id),
  CONSTRAINT fk_ae_activity FOREIGN KEY (activity_id) REFERENCES cocurricular_activities(activity_id)
);

-- View: free slots per student (slots with no timetable entry for their registered courses)
CREATE OR REPLACE VIEW v_student_free_slots AS
SELECT
  sp.student_id,
  sp.user_id,
  ts.slot_id,
  ts.day_of_week,
  ts.start_time,
  ts.end_time
FROM student_profiles sp
CROSS JOIN time_slots ts
WHERE NOT EXISTS (
  SELECT 1
  FROM student_course_registrations scr
  JOIN course_assignments ca  ON ca.course_id = scr.course_id
  JOIN timetable_entries  te  ON te.assignment_id = ca.assignment_id
  WHERE scr.student_id = sp.student_id
    AND te.slot_id     = ts.slot_id
);

-- View: activities that fit into a student's free slots
CREATE OR REPLACE VIEW v_activity_recommendations AS
SELECT DISTINCT
  fs.student_id,
  ca.activity_id,
  ca.name          AS activity_name,
  ca.category,
  ca.venue,
  ca.day_of_week,
  ca.start_time,
  ca.end_time
FROM v_student_free_slots fs
JOIN cocurricular_activities ca
  ON  ca.day_of_week = fs.day_of_week
  AND ca.start_time >= fs.start_time
  AND ca.end_time   <= fs.end_time
  AND ca.is_active  = 1
WHERE NOT EXISTS (
  SELECT 1 FROM activity_enrollments ae
  WHERE ae.student_id  = fs.student_id
    AND ae.activity_id = ca.activity_id
    AND ae.status      = 'active'
);

-- ============================================================
-- MODULE 6: Timetable Viewing & Reporting
-- ============================================================

-- Audit log for all admin actions
CREATE TABLE audit_log (
  log_id      BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id     INT UNSIGNED NOT NULL,
  action      VARCHAR(80) NOT NULL,
  target_type VARCHAR(50),
  target_id   INT UNSIGNED,
  detail      TEXT,
  logged_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_al_user FOREIGN KEY (user_id) REFERENCES users(user_id)
);

-- Notification / reminder queue
CREATE TABLE notifications (
  notif_id    INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id     INT UNSIGNED NOT NULL,
  title       VARCHAR(150) NOT NULL,
  message     TEXT NOT NULL,
  notif_type  ENUM('timetable_update','clash_alert','activity_suggestion','reminder','general') NOT NULL,
  is_read     TINYINT(1) NOT NULL DEFAULT 0,
  created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_notif_user FOREIGN KEY (user_id) REFERENCES users(user_id)
);

-- ============================================================
-- Convenience view: full personalized timetable per student
-- ============================================================
CREATE OR REPLACE VIEW v_student_timetable AS
SELECT
  sp.student_id,
  u.full_name           AS student_name,
  sp.reg_number,
  c.course_code,
  c.course_name,
  CONCAT(lu.full_name)  AS lecturer_name,
  cr.room_name,
  cr.building,
  ts.day_of_week,
  ts.start_time,
  ts.end_time,
  ts.slot_label,
  te.entry_type,
  te.academic_year,
  te.semester
FROM student_profiles sp
JOIN users u                          ON u.user_id     = sp.user_id
JOIN student_course_registrations scr ON scr.student_id = sp.student_id
JOIN courses c                        ON c.course_id   = scr.course_id
JOIN course_assignments ca            ON ca.course_id  = scr.course_id
                                     AND ca.academic_year = scr.academic_year
                                     AND ca.semester      = scr.semester
JOIN lecturer_profiles lp             ON lp.lecturer_id = ca.lecturer_id
JOIN users lu                         ON lu.user_id     = lp.user_id
JOIN timetable_entries te             ON te.assignment_id = ca.assignment_id
                                     AND te.academic_year = scr.academic_year
                                     AND te.semester      = scr.semester
JOIN classrooms cr                    ON cr.room_id  = te.room_id
JOIN time_slots ts                    ON ts.slot_id  = te.slot_id
ORDER BY
  sp.student_id,
  FIELD(ts.day_of_week,'Monday','Tuesday','Wednesday','Thursday','Friday','Saturday'),
  ts.start_time;
