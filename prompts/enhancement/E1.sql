SELECT sm.student_mark_id, sm.student_subject_id, sm.criteria_id, sm.mark
FROM student_mark sm
WHERE sm.mark > (SELECT AVG(x.mark) FROM student_mark x WHERE x.criteria_id = sm.criteria_id);
