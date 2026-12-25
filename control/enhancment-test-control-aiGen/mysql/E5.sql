SELECT ss.subject_id, ss.student_subject_id, SUM(sm.mark) AS total,
       RANK() OVER (PARTITION BY ss.subject_id ORDER BY SUM(sm.mark) DESC) AS position
FROM student_subject ss JOIN student_mark sm ON sm.student_subject_id = ss.student_subject_id
GROUP BY ss.subject_id, ss.student_subject_id;
