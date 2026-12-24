-- Basic Level (Prompt 1 & 2)
-- Prompt 1: Retrieve student records 
-- Show all students enrolled in the database, including their student ID, full name, and intake programme. 
-- MySQL 
SELECT student_id, full_name, intake_program
FROM student
ORDER BY student_id ASC;

-- Prompt 2: Retrieve subjects by marking status
-- Show all grade schemas with a minimum mark of 50 or above, including the grade character, minimum mark, maximum mark, and grade pointer, ordered by minimum mark from highest to lowest.
-- MySQL & PostgreSQL (Same)
SELECT DISTINCT grade_char, min_mark, max_mark, pointer
FROM grade_schema
WHERE min_mark >= 50 AND min_mark <= 100
ORDER BY min_mark DESC;

-- Intermediate Level (Prompt 3 and 4)
-- Prompt 3: Retrieve students enrolled in each subject 
-- Show the student ID, student name, subject code, subject name, term, and academic year for all student enrollments.
-- MySQL 
SELECT st.student_id, st.full_name, sub.subject_code, sub.subject_name, ss.term, ss.year 
FROM student st 
JOIN student_subject ss ON st.id = ss.student_id 
JOIN subject sub ON ss.subject_id = sub.subject_id; 

-- Prompt 4: Count students enrolled in each subject
-- Show each subject's code, subject name, and the total number of enrolled students, ordered from highest to lowest.
-- MySQL & PostgreSQL (Same)
SELECT sub.subject_code, sub.subject_name, COUNT(ss.student_subject_id) AS total_students
FROM subject sub
INNER JOIN student_subject ss
ON ss.subject_id = sub.subject_id
WHERE ss.student_id IS NOT NULL
GROUP BY sub.subject_id, sub.subject_code, sub.subject_name
ORDER BY total_students DESC;


-- Advanced Level (Prompt 5 & 6)
-- Prompt 5: Display CLO Criteria and counts 
-- Show each subject name, coursework name, CLO code, and the total number of criteria mapped to each CLO. 
-- Only display CLOs that are linked to at least two criteria.
-- MySQL 
SELECT s.subject_name, cw.coursework_name, c.clo_code, COUNT(cc.criteria_id) AS total_criteria 
FROM subject s 
JOIN coursework cw ON s.subject_id = cw.subject_id 
JOIN clo c ON cw.coursework_id = c.coursework_id 
JOIN clo_criteria cc ON c.clo_id = cc.clo_id 
WHERE c.clo_id IN ( 
    SELECT clo_id 
    FROM clo_criteria 
    GROUP BY clo_id 
    HAVING COUNT(criteria_id) >= 2 
) 
GROUP BY s.subject_name, cw.coursework_name, c.clo_code 
HAVING COUNT(cc.criteria_id) >= 2 
ORDER BY s.subject_name, c.clo_code; 


-- Prompt 6: Display coursework and its related assessments
-- Show each subject's name, coursework name, and the total number of assessments for coursework that have more than 1 assessment, ordered by subject name and coursework name in ascending order.
-- MySQL & PostgreSQL (Same)
SELECT sub.subject_name, cw.coursework_name, ca_cnt.total_assessments
FROM coursework cw
INNER JOIN subject sub
  ON cw.subject_id = sub.subject_id
INNER JOIN (
  SELECT coursework_id, COUNT(DISTINCT assessment_id) AS total_assessments
  FROM coursework_assessment
  GROUP BY coursework_id
  HAVING COUNT(DISTINCT assessment_id) > 1
) ca_cnt
  ON cw.coursework_id = ca_cnt.coursework_id
ORDER BY sub.subject_name ASC, cw.coursework_name ASC;