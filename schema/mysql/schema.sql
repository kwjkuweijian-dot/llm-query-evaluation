-- 1. DATABASE SETUP
SET FOREIGN_KEY_CHECKS = 0;
DROP DATABASE IF EXISTS academic_marks_db;
CREATE DATABASE IF NOT EXISTS academic_marks_db;
USE academic_marks_db;

-- 2. USER & RBAC (Staff OR System Admin)
CREATE TABLE app_user (
	user_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

	name VARCHAR(100) NOT NULL,

	email VARCHAR(150) UNIQUE NOT NULL,

	password VARCHAR(255) NOT NULL, -- Store hashed passwords here

	role ENUM('Staff', 'System Admin') DEFAULT 'Staff',
	
	reset_token varchar(64) NULL,

	reset_expire datetime NULL

) ENGINE=InnoDB;

-- 3. STUDENT RECORDS
CREATE TABLE student (
	id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

	student_id VARCHAR(10) UNIQUE NOT NULL,

	full_name VARCHAR(100) NOT NULL,

	intake_program VARCHAR(50) NOT NULL

) ENGINE=InnoDB;

-- 4. ACADEMIC STRUCTURE (Subjects & Assessments)
CREATE TABLE subject (
	subject_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

	subject_code VARCHAR(20) UNIQUE NOT NULL,

	subject_name VARCHAR(150) NOT NULL,

	marking_status TINYINT(1) DEFAULT 0

) ENGINE=InnoDB;

CREATE TABLE assessment (
	assessment_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

	assessment_name VARCHAR(100) NOT NULL,

	assessment_description TEXT,

	is_group_assessment BOOLEAN DEFAULT FALSE,

	subject_id BIGINT UNSIGNED NOT NULL,

	CONSTRAINT fk_assess_subject FOREIGN KEY (subject_id)
		REFERENCES subject(subject_id)
		ON UPDATE CASCADE ON DELETE CASCADE

) ENGINE=InnoDB;

CREATE TABLE criteria(
	criteria_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

	criteria_name VARCHAR(100) NOT NULL,

	total_marks DECIMAL(5,2) NOT NULL,

	assessment_id BIGINT UNSIGNED NOT NULL,

	CONSTRAINT fk_crit_assess FOREIGN KEY (assessment_id)
		REFERENCES assessment(assessment_id)
		ON UPDATE CASCADE ON DELETE CASCADE

) ENGINE=InnoDB;

-- 5. ENROLLMENT (Linking Students to Subjects)
	CREATE TABLE student_subject (
		student_subject_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

		student_id BIGINT UNSIGNED NOT NULL,

		subject_id BIGINT UNSIGNED NOT NULL,

		term VARCHAR(20) NOT NULL,

		year YEAR NOT NULL,

		status ENUM('Active', 'Completed', 'Dropped', 'Failed') DEFAULT 'Active',

		CONSTRAINT fk_ss_student FOREIGN KEY (student_id)
			REFERENCES student(id)
			ON UPDATE CASCADE ON DELETE RESTRICT,

		CONSTRAINT fk_ss_subject FOREIGN KEY (subject_id)
			REFERENCES subject(subject_id)
			ON UPDATE CASCADE ON DELETE RESTRICT,

		UNIQUE KEY unique_enrollment (student_id, subject_id, term, year)

	) ENGINE=InnoDB;

-- 6. STAFF ASSIGNMENT (Assigning roles to staff)
CREATE TABLE staff_subject (
	subject_id BIGINT UNSIGNED NOT NULL,

	user_id BIGINT UNSIGNED NOT NULL,

	role ENUM('Subject Committee', 'Lecturer', 'Moderator') NOT NULL,

	PRIMARY KEY (subject_id, user_id),

	CONSTRAINT fk_staff_subj FOREIGN KEY (subject_id)
		REFERENCES subject(subject_id)
		ON UPDATE CASCADE ON DELETE CASCADE,

	CONSTRAINT fk_staff_user FOREIGN KEY (user_id)
		REFERENCES app_user(user_id)
		ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- 7. GROUPING STRUCTURE
CREATE TABLE project_group (
	group_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

	assessment_id BIGINT UNSIGNED NOT NULL,

	detail TEXT NULL,

	CONSTRAINT fk_group_assess FOREIGN KEY (assessment_id)
		REFERENCES assessment(assessment_id) ON UPDATE CASCADE ON DELETE CASCADE

) ENGINE=InnoDB;

CREATE TABLE group_student (
	group_id BIGINT UNSIGNED NOT NULL,

	student_subject_id BIGINT UNSIGNED NOT NULL,

	detail TEXT NULL,

	PRIMARY KEY (group_id, student_subject_id),

	CONSTRAINT fk_gs_group FOREIGN KEY (group_id)
		REFERENCES project_group(group_id)
		ON UPDATE CASCADE ON DELETE CASCADE,

	CONSTRAINT fk_gs_ss FOREIGN KEY (student_subject_id)
		REFERENCES student_subject(student_subject_id)
		ON UPDATE CASCADE ON DELETE CASCADE

) ENGINE=InnoDB;

-- 8. ROLE ASSIGNMENT (RBAC)
CREATE TABLE supervisor_assignment (
	assignment_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

	student_subject_id BIGINT UNSIGNED NOT NULL,

	supervisor_id BIGINT UNSIGNED NOT NULL,

	assignment_type ENUM('Supervisor', 'Second Marker', 'Moderator') DEFAULT 'Supervisor',

	CONSTRAINT fk_assign_ss FOREIGN KEY (student_subject_id)
		REFERENCES student_subject(student_subject_id)
		ON UPDATE CASCADE ON DELETE CASCADE,

	CONSTRAINT fk_assign_user FOREIGN KEY (supervisor_id)
		REFERENCES app_user(user_id)
		ON UPDATE CASCADE ON DELETE RESTRICT

) ENGINE=InnoDB;

-- 9. MARKING DATA (The Grades)
CREATE TABLE student_mark (
	student_mark_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

	mark DECIMAL(5,2) NOT NULL,

	student_subject_id BIGINT UNSIGNED NOT NULL,

	criteria_id BIGINT UNSIGNED NOT NULL,

	user_id BIGINT UNSIGNED NOT NULL,

	created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

	UNIQUE KEY unique_mark (student_subject_id, criteria_id, user_id),

	CONSTRAINT fk_sm_ss FOREIGN KEY (student_subject_id)
		REFERENCES student_subject(student_subject_id)
		ON UPDATE CASCADE ON DELETE RESTRICT,

	CONSTRAINT fk_sm_crit FOREIGN KEY (criteria_id)
		REFERENCES criteria(criteria_id)
		ON UPDATE CASCADE ON DELETE RESTRICT,

	CONSTRAINT fk_sm_user FOREIGN KEY (user_id)
		REFERENCES app_user(user_id)
		ON UPDATE CASCADE ON DELETE RESTRICT

) ENGINE=InnoDB;

CREATE TABLE grade_schema (
    grade_char VARCHAR(2) PRIMARY KEY,
    min_mark DECIMAL(5,2),
    max_mark DECIMAL(5,2),
    pointer DECIMAL(3,2)
);

-- 10. CLO & COURSEWORK MAPPING
CREATE TABLE coursework (
	coursework_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

	coursework_name VARCHAR(100) NOT NULL,

	weightage DECIMAL(5,2) NOT NULL,

	subject_id BIGINT UNSIGNED NOT NULL,

	CONSTRAINT fk_cw_subject FOREIGN KEY (subject_id)
		REFERENCES subject(subject_id)
		ON UPDATE CASCADE ON DELETE CASCADE

) ENGINE=InnoDB;

CREATE TABLE coursework_assessment (
	coursework_id BIGINT UNSIGNED NOT NULL,

	assessment_id BIGINT UNSIGNED NOT NULL,

	weightage DECIMAL(5,2) NOT NULL,

	PRIMARY KEY (coursework_id, assessment_id),

	CONSTRAINT fk_cwa_cw FOREIGN KEY (coursework_id)
		REFERENCES coursework(coursework_id)
		ON UPDATE CASCADE ON DELETE CASCADE,

	CONSTRAINT fk_cwa_assess FOREIGN KEY (assessment_id)
		REFERENCES assessment(assessment_id)
		ON UPDATE CASCADE ON DELETE CASCADE

) ENGINE=InnoDB;

CREATE TABLE clo (
	clo_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

	clo_code VARCHAR(20) NOT NULL,

	clo_description TEXT,

	coursework_id BIGINT UNSIGNED NOT NULL,

	CONSTRAINT fk_clo_cw FOREIGN KEY (coursework_id)
		REFERENCES coursework(coursework_id)
		ON UPDATE CASCADE ON DELETE CASCADE

) ENGINE=InnoDB;

CREATE TABLE clo_criteria (
	clo_id BIGINT UNSIGNED NOT NULL,

	criteria_id BIGINT UNSIGNED NOT NULL,

	PRIMARY KEY (clo_id, criteria_id),

	CONSTRAINT fk_cc_clo FOREIGN KEY (clo_id)
		REFERENCES clo(clo_id)
		ON UPDATE CASCADE ON DELETE CASCADE,

	CONSTRAINT fk_cc_crit FOREIGN KEY (criteria_id)
		REFERENCES criteria(criteria_id)
		ON UPDATE CASCADE ON DELETE CASCADE

) ENGINE=InnoDB;


-- 11. Audit Log

CREATE TABLE audit_log (
	log_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
		
	user_id BIGINT UNSIGNED NULL,
		
	action_type VARCHAR(50) NOT NULL,
		
	table_name VARCHAR(50),
	
	record_id BIGINT UNSIGNED,
		
	old_value TEXT,

	new_value TEXT,

	timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
		
	ip_address VARCHAR(45),
		
	description TEXT,

	CONSTRAINT fk_audit_user FOREIGN KEY (user_id)
		REFERENCES app_user(user_id)
		ON UPDATE CASCADE ON DELETE SET NULL,

	INDEX idx_audit_time (timestamp)

) ENGINE=InnoDB;


-- 12. Create View Tables
-- readable audit log
CREATE OR REPLACE VIEW view_audit_readable AS
SELECT
    al.log_id,
    al.action_type,
    al.table_name,
    al.description,
    al.timestamp,
    al.ip_address,
    u.name as user_name,
    u.role as user_role,
    u.email
FROM audit_log al
LEFT JOIN app_user u ON al.user_id = u.user_id
ORDER BY al.timestamp DESC;

-- 13. MARK LIMITS (0 up to the criterion's total_marks)
DELIMITER //

CREATE TRIGGER trg_mark_insert BEFORE INSERT ON student_mark
FOR EACH ROW
BEGIN
	IF NEW.mark < 0 OR NEW.mark > (SELECT total_marks FROM criteria WHERE criteria_id = NEW.criteria_id) THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Mark must be between 0 and the criterion total_marks';
	END IF;
END//

CREATE TRIGGER trg_mark_update BEFORE UPDATE ON student_mark
FOR EACH ROW
BEGIN
	IF NEW.mark < 0 OR NEW.mark > (SELECT total_marks FROM criteria WHERE criteria_id = NEW.criteria_id) THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Mark must be between 0 and the criterion total_marks';
	END IF;
END//

DELIMITER ;

SET FOREIGN_KEY_CHECKS = 1;
