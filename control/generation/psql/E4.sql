SELECT sub.subject_code, sub.subject_name, COUNT(ss.student_subject_id) AS total_enrolled_student
FROM subject sub, student_subject ss
WHERE sub.subject_id = ss.subject_id
GROUP BY sub.subject_id, sub.subject_code, sub.subject_name
ORDER BY total_enrolled_student DESC;
