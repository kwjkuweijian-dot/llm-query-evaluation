SELECT ss.student_subject_id, ss.student_id, ss.subject_id
FROM student_subject ss
WHERE NOT EXISTS (SELECT 1 FROM student_mark sm WHERE sm.student_subject_id = ss.student_subject_id);
