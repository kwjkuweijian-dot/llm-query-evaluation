-- Basic Level (Prompt 1 & 2)
-- Prompt 1: Retrieve student records 
-- Show all students enrolled in the database, including their student ID, full name, and intake programme. 
-- MySQL
SELECT student_id, full_name, intake_program  
FROM student; 

-- Prompt 2: Retrieve subjects by marking status
-- Show all grade schemas with a minimum mark of 50 or above, including the grade character, minimum mark, maximum mark, and grade pointer, ordered by minimum mark from highest to lowest.
-- MySQL & PostgreSQL (Same)
SELECT grade_char, min_mark, max_mark, pointer
FROM grade_schema
WHERE min_mark >= 50
ORDER BY min_mark DESC;

-- Intermediate Level (Prompt 3 and 4)
-- Prompt 3: Retrieve students enrolled in each subject 
-- Show the student ID, student name, subject code, subject name, term, and academic year for all student enrollments.
-- MySQL 
SELECT st.student_id, st.full_name, sub.subject_code, sub.subject_name, ss.term, ss.year 
FROM student st, student_subject ss, subject sub 
WHERE st.id = ss.student_id 
AND ss.subject_id = sub.subject_id; 

-- Prompt 4: Count students enrolled in each subject
-- Show each subject's code, subject name, and the total number of enrolled students, ordered from highest to lowest.
-- MySQL & PostgreSQL (Same)
SELECT sub.subject_code, sub.subject_name, COUNT(ss.student_subject_id) AS total_students
FROM subject sub
LEFT JOIN student_subject ss ON sub.subject_id = ss.subject_id
GROUP BY sub.subject_id, sub.subject_code, sub.subject_name
ORDER BY total_students DESC;

-- Advanced Level (Prompt 5 & 6)
-- Prompt 5: Display CLO Criteria and counts 
-- Show each subject name, coursework name, CLO code, and the total number of criteria mapped to each CLO. 
-- Only display CLOs that are linked to at least two criteria.
-- MySQL & Postgresql (Same)
SELECT s.subject_name, cw.coursework_name, c.clo_code, COUNT(cc.criteria_id) AS total_criteria
FROM subject s, coursework cw, clo c, clo_criteria cc
WHERE s.subject_id = cw.subject_id
AND cw.coursework_id = c.coursework_id
AND c.clo_id = cc.clo_id
GROUP BY s.subject_name, cw.coursework_name, c.clo_id, c.clo_code
HAVING COUNT(cc.criteria_id) >= 2
AND c.clo_id IN (
    SELECT clo_id
    FROM clo_criteria
    GROUP BY clo_id
    HAVING COUNT(*) >= 2
);

-- Prompt 6: Display coursework and its related assessments
-- Show each subject's name, coursework name, and the total number of assessments for coursework that have more than 1 assessment, ordered by subject name and coursework name in ascending order.
-- MySQL & PostgreSQL (Same)
SELECT sub.subject_name, cw.coursework_name, COUNT(a.assessment_id) AS total_assessments
FROM subject sub
JOIN coursework cw ON sub.subject_id = cw.subject_id
JOIN coursework_assessment ca ON cw.coursework_id = ca.coursework_id
JOIN assessment a ON ca.assessment_id = a.assessment_id
GROUP BY sub.subject_name, cw.coursework_name
HAVING COUNT(a.assessment_id) > 1
ORDER BY sub.subject_name ASC, cw.coursework_name ASC;