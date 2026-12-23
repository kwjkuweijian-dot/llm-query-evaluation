-- Repeatable test data for academic_marks_db (MySQL 8). Run on a FRESH copy, straight after db_schema.sql.
-- All values are synthetic and derived from the row number, so every run gives the same data.
USE academic_marks_db;
SET SESSION cte_max_recursion_depth = 1000000;
DROP TABLE IF EXISTS seq;
CREATE TABLE seq (n INT PRIMARY KEY);
INSERT INTO seq WITH RECURSIVE r AS (SELECT 1 n UNION ALL SELECT n+1 FROM r WHERE n < 300000) SELECT n FROM r;

INSERT INTO app_user (name,email,password,role)
SELECT CONCAT('Staff ',n), CONCAT('staff',n,'@example.edu'), 'x', 'Staff' FROM seq WHERE n <= 60;
INSERT INTO student (student_id,full_name,intake_program)
SELECT CAST(20000000+n AS CHAR), CONCAT('Student ',n), ELT(1+n%3,'Computer Science','Information Technology','Data Analytics') FROM seq WHERE n <= 9000;
INSERT INTO subject (subject_code,subject_name,marking_status)
SELECT CONCAT('SUB',LPAD(n,3,'0')), CONCAT('Subject ',n), n%2 FROM seq WHERE n <= 100;
INSERT INTO grade_schema VALUES ('A',80,100,4),('B',70,79.99,3),('C',50,69.99,2),('F',0,49.99,0);
-- 2 assessments per subject, 2 criteria per assessment
INSERT INTO assessment (assessment_name,subject_id) SELECT CONCAT('Assessment ',n), 1+(n-1) DIV 2 FROM seq WHERE n <= 200;
INSERT INTO criteria (criteria_name,total_marks,assessment_id) SELECT CONCAT('Criterion ',n), 100, 1+(n-1) DIV 2 FROM seq WHERE n <= 400;
INSERT INTO staff_subject (subject_id,user_id,role)
SELECT s.n, 1+(s.n*7+k.n*11)%60, IF(k.n=1,'Subject Committee','Lecturer') FROM seq s JOIN seq k ON k.n <= 5 WHERE s.n <= 100;
-- 5 enrolments per student
INSERT INTO student_subject (student_id,subject_id,term,year,status)
SELECT s.n, 1+(s.n*3+k.n*19)%100, ELT(1+k.n%3,'Jan','Apr','Sep'), 2023+(s.n%4),
       ELT(1+CRC32(CONCAT(s.n,'-',k.n))%4,'Active','Completed','Dropped','Failed')
FROM seq s JOIN seq k ON k.n <= 5 WHERE s.n <= 9000;
-- One mark per criterion; 1 enrolment in 20 has no marks
INSERT INTO student_mark (mark,student_subject_id,criteria_id,user_id)
SELECT 30+CRC32(CONCAT(ss.student_subject_id,':',c.criteria_id))%7001/100, ss.student_subject_id, c.criteria_id, 1+ss.student_subject_id%60
FROM student_subject ss JOIN assessment a ON a.subject_id=ss.subject_id JOIN criteria c ON c.assessment_id=a.assessment_id
WHERE ss.student_subject_id%20 <> 0;
INSERT INTO audit_log (user_id,action_type,table_name,record_id,timestamp)
SELECT 1+n%60, ELT(1+n%3,'INSERT','UPDATE','DELETE'), 'student_mark', n, '2024-01-01' + INTERVAL n*5 MINUTE FROM seq;
DROP TABLE seq;
ANALYZE TABLE app_user,student,subject,assessment,criteria,staff_subject,student_subject,student_mark,audit_log;
