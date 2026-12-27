SELECT st.student_id, st.full_name, sub.subject_code, sub.subject_name, ss.term, ss.year
FROM student st, student_subject ss, subject sub
WHERE st.id = ss.student_id
AND ss.subject_id = sub.subject_id;
