-- Loads data/csv into PostgreSQL.
-- Run: docker exec -i postgres_container psql -U postgres -d academic_marks_db < schema/postgresql/schema.sql to reset db data.
\copy app_user (user_id, name, email, password, role) FROM 'data/csv/app_user.csv' CSV HEADER
\copy student (id, student_id, full_name, intake_program) FROM 'data/csv/student.csv' CSV HEADER
\copy subject (subject_id, subject_code, subject_name, marking_status) FROM 'data/csv/subject.csv' CSV HEADER
\copy assessment (assessment_id, assessment_name, is_group_assessment, subject_id) FROM 'data/csv/assessment.csv' CSV HEADER
\copy criteria (criteria_id, criteria_name, total_marks, assessment_id) FROM 'data/csv/criteria.csv' CSV HEADER
\copy staff_subject (subject_id, user_id, role) FROM 'data/csv/staff_subject.csv' CSV HEADER
\copy student_subject (student_subject_id, student_id, subject_id, term, year, status) FROM 'data/csv/student_subject.csv' CSV HEADER
\copy supervisor_assignment (assignment_id, student_subject_id, supervisor_id, assignment_type) FROM 'data/csv/supervisor_assignment.csv' CSV HEADER
\copy coursework (coursework_id, coursework_name, weightage, subject_id) FROM 'data/csv/coursework.csv' CSV HEADER
\copy coursework_assessment (coursework_id, assessment_id, weightage) FROM 'data/csv/coursework_assessment.csv' CSV HEADER
\copy clo (clo_id, clo_code, clo_description, coursework_id) FROM 'data/csv/clo.csv' CSV HEADER
\copy clo_criteria (clo_id, criteria_id) FROM 'data/csv/clo_criteria.csv' CSV HEADER
ALTER TABLE student_mark ALTER COLUMN created_at SET DEFAULT '2025-01-01 00:00:00';
\copy student_mark (student_mark_id, mark, student_subject_id, criteria_id, user_id) FROM 'data/csv/student_mark.csv' CSV HEADER
ALTER TABLE student_mark ALTER COLUMN created_at SET DEFAULT CURRENT_TIMESTAMP;
\copy grade_schema (grade_char, min_mark, max_mark, pointer) FROM 'data/csv/grade_schema.csv' CSV HEADER
\copy audit_log (log_id, user_id, action_type, table_name, record_id, timestamp) FROM 'data/csv/audit_log.csv' CSV HEADER

-- The IDs came from the files, so move each counter past the highest one. MySQL does this by itself.
SELECT setval(pg_get_serial_sequence('app_user', 'user_id'), (SELECT MAX(user_id) FROM app_user)),
       setval(pg_get_serial_sequence('student', 'id'), (SELECT MAX(id) FROM student)),
       setval(pg_get_serial_sequence('subject', 'subject_id'), (SELECT MAX(subject_id) FROM subject)),
       setval(pg_get_serial_sequence('assessment', 'assessment_id'), (SELECT MAX(assessment_id) FROM assessment)),
       setval(pg_get_serial_sequence('criteria', 'criteria_id'), (SELECT MAX(criteria_id) FROM criteria)),
       setval(pg_get_serial_sequence('student_subject', 'student_subject_id'), (SELECT MAX(student_subject_id) FROM student_subject)),
       setval(pg_get_serial_sequence('supervisor_assignment', 'assignment_id'), (SELECT MAX(assignment_id) FROM supervisor_assignment)),
       setval(pg_get_serial_sequence('coursework', 'coursework_id'), (SELECT MAX(coursework_id) FROM coursework)),
       setval(pg_get_serial_sequence('clo', 'clo_id'), (SELECT MAX(clo_id) FROM clo)),
       setval(pg_get_serial_sequence('student_mark', 'student_mark_id'), (SELECT MAX(student_mark_id) FROM student_mark)),
       setval(pg_get_serial_sequence('audit_log', 'log_id'), (SELECT MAX(log_id) FROM audit_log)) \g /dev/null

VACUUM ANALYZE;

-- These must match the other two databases
SELECT (SELECT COUNT(*) FROM student) AS students,
       (SELECT COUNT(*) FROM student_subject) AS enrolments,
       (SELECT COUNT(*) FROM student_mark) AS marks,
       (SELECT SUM(mark) FROM student_mark) AS marks_total,
       (SELECT COUNT(*) FROM supervisor_assignment) AS supervisors,
       (SELECT COUNT(*) FROM coursework) AS coursework,
       (SELECT COUNT(*) FROM audit_log) AS audit_rows;
