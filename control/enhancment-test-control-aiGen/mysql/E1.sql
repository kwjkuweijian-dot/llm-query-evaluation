SELECT sm.student_mark_id, sm.student_subject_id, sm.criteria_id, sm.mark
FROM student_mark sm
JOIN (SELECT criteria_id, AVG(mark) AS avg_mark FROM student_mark GROUP BY criteria_id) a
  ON a.criteria_id = sm.criteria_id
WHERE sm.mark > a.avg_mark;
