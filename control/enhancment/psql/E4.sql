SELECT sub.subject_code, sub.subject_name, COUNT(ss.student_subject_id) AS total_students
FROM subject sub
INNER JOIN student_subject ss
  ON ss.subject_id = sub.subject_id
WHERE ss.student_id IS NOT NULL
GROUP BY sub.subject_id, sub.subject_code, sub.subject_name
ORDER BY total_students DESC;
