SELECT ss.student_subject_id, ss.student_id, ss.subject_id
FROM student_subject ss
LEFT JOIN student_mark sm ON sm.student_subject_id = ss.student_subject_id
GROUP BY ss.student_subject_id, ss.student_id, ss.subject_id
HAVING COUNT(sm.student_mark_id) = 0;
