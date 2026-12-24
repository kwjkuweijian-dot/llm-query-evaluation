-- Loads data/csv into MySQL.
-- Run: docker exec -i mysql_container mysql -u root -p academic_marks_db < schema/mysql/schema.sql to reset db data.
SET GLOBAL local_infile = 1;
USE academic_marks_db;

LOAD DATA LOCAL INFILE 'data/csv/app_user.csv' INTO TABLE app_user
	FIELDS TERMINATED BY ',' IGNORE 1 LINES (user_id, name, email, password, role);
LOAD DATA LOCAL INFILE 'data/csv/student.csv' INTO TABLE student
	FIELDS TERMINATED BY ',' IGNORE 1 LINES (id, student_id, full_name, intake_program);
LOAD DATA LOCAL INFILE 'data/csv/subject.csv' INTO TABLE subject
	FIELDS TERMINATED BY ',' IGNORE 1 LINES (subject_id, subject_code, subject_name, marking_status);
LOAD DATA LOCAL INFILE 'data/csv/assessment.csv' INTO TABLE assessment
	FIELDS TERMINATED BY ',' IGNORE 1 LINES (assessment_id, assessment_name, is_group_assessment, subject_id);
LOAD DATA LOCAL INFILE 'data/csv/criteria.csv' INTO TABLE criteria
	FIELDS TERMINATED BY ',' IGNORE 1 LINES (criteria_id, criteria_name, total_marks, assessment_id);
LOAD DATA LOCAL INFILE 'data/csv/staff_subject.csv' INTO TABLE staff_subject
	FIELDS TERMINATED BY ',' IGNORE 1 LINES (subject_id, user_id, role);
LOAD DATA LOCAL INFILE 'data/csv/student_subject.csv' INTO TABLE student_subject
	FIELDS TERMINATED BY ',' IGNORE 1 LINES (student_subject_id, student_id, subject_id, term, year, status);
LOAD DATA LOCAL INFILE 'data/csv/supervisor_assignment.csv' INTO TABLE supervisor_assignment
	FIELDS TERMINATED BY ',' IGNORE 1 LINES (assignment_id, student_subject_id, supervisor_id, assignment_type);
LOAD DATA LOCAL INFILE 'data/csv/coursework.csv' INTO TABLE coursework
	FIELDS TERMINATED BY ',' IGNORE 1 LINES (coursework_id, coursework_name, weightage, subject_id);
LOAD DATA LOCAL INFILE 'data/csv/coursework_assessment.csv' INTO TABLE coursework_assessment
	FIELDS TERMINATED BY ',' IGNORE 1 LINES (coursework_id, assessment_id, weightage);
LOAD DATA LOCAL INFILE 'data/csv/clo.csv' INTO TABLE clo
	FIELDS TERMINATED BY ',' IGNORE 1 LINES (clo_id, clo_code, clo_description, coursework_id);
LOAD DATA LOCAL INFILE 'data/csv/clo_criteria.csv' INTO TABLE clo_criteria
	FIELDS TERMINATED BY ',' IGNORE 1 LINES (clo_id, criteria_id);
LOAD DATA LOCAL INFILE 'data/csv/student_mark.csv' INTO TABLE student_mark
	FIELDS TERMINATED BY ',' IGNORE 1 LINES (student_mark_id, mark, student_subject_id, criteria_id, user_id)
	SET created_at = '2025-01-01 00:00:00';
LOAD DATA LOCAL INFILE 'data/csv/grade_schema.csv' INTO TABLE grade_schema
	FIELDS TERMINATED BY ',' IGNORE 1 LINES (grade_char, min_mark, max_mark, pointer);
LOAD DATA LOCAL INFILE 'data/csv/audit_log.csv' INTO TABLE audit_log
	FIELDS TERMINATED BY ',' IGNORE 1 LINES (log_id, user_id, action_type, table_name, record_id, timestamp);

ANALYZE TABLE app_user, student, subject, assessment, criteria, staff_subject, student_subject, supervisor_assignment, coursework, coursework_assessment, clo, clo_criteria, student_mark, grade_schema, audit_log;

-- These must match the other two databases
SELECT (SELECT COUNT(*) FROM student) AS students,
       (SELECT COUNT(*) FROM student_subject) AS enrolments,
       (SELECT COUNT(*) FROM student_mark) AS marks,
       (SELECT SUM(mark) FROM student_mark) AS marks_total,
       (SELECT COUNT(*) FROM supervisor_assignment) AS supervisors,
       (SELECT COUNT(*) FROM coursework) AS coursework,
       (SELECT COUNT(*) FROM audit_log) AS audit_rows;
