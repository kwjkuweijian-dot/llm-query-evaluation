SELECT st.student_id, st.full_name, sub.subject_code, sub.subject_name, ss.term, ss.year 
FROM student st 
JOIN student_subject ss ON st.id = ss.student_id 
JOIN subject sub ON ss.subject_id = sub.subject_id; 
