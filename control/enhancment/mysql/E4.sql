SELECT s.subject_code,
       COUNT(DISTINCT e.student_subject_id) AS enrolments,
       COUNT(DISTINCT st.user_id)           AS staff,
       COUNT(DISTINCT c.criteria_id)        AS criteria
FROM subject s
LEFT JOIN student_subject e ON e.subject_id = s.subject_id
LEFT JOIN staff_subject st  ON st.subject_id = s.subject_id
LEFT JOIN assessment a      ON a.subject_id = s.subject_id
LEFT JOIN criteria c        ON c.assessment_id = a.assessment_id
GROUP BY s.subject_id, s.subject_code;
