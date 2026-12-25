SELECT s.subject_code,
       COALESCE(e.n, 0) AS enrolments,
       COALESCE(st.n, 0) AS staff,
       COALESCE(c.n, 0) AS criteria
FROM subject s
LEFT JOIN (SELECT subject_id, COUNT(*) AS n FROM student_subject GROUP BY subject_id) e ON e.subject_id = s.subject_id
LEFT JOIN (SELECT subject_id, COUNT(*) AS n FROM staff_subject GROUP BY subject_id) st ON st.subject_id = s.subject_id
LEFT JOIN (SELECT a.subject_id, COUNT(*) AS n FROM assessment a JOIN criteria c ON c.assessment_id = a.assessment_id GROUP BY a.subject_id) c ON c.subject_id = s.subject_id;
